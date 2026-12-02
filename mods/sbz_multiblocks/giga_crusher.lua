local S = core.get_translator("sbz_multiblocks")

-- controller, machine casing, crusher motors
-- item I/O, power input

local ud = unifieddyes.def
local h = core.hash_node_position
local cached_schems = {}

local function get_crusher_controller_formspec(pos)
    local meta = core.get_meta(pos)
    local is_multiblock = sbz_api.multiblocks.get_link(pos, meta, "power_port")
    if not is_multiblock then
        local fs = string.format(
            [[
formspec_version[7]
size[8,6]
button[0.5,0.5;3,1;form_multiblock;Form Multiblock]
button[4.5,0.5;3,1;show_ghosts;Show Build Plan]
label[0.5,2;Number of motor layers:]
scrollbaroptions[min=1;max=8;smallstep=1;largestep=8;arrows=default]
scrollbar[0.5,2.5;7,0.5;horizontal;num_of_motor_rows;%s]

label[0.9,3.3;1]
label[1.75,3.3;2]
label[2.6,3.3;3]
label[3.45,3.3;4]
label[4.3,3.3;5]
label[5.15,3.3;6]
label[6.0,3.3;7]
label[6.85,3.3;8]
    ]],
            math.max(1, meta:get_int("num_of_motor_rows"))
        )
        if #meta:get_string("errmsg") ~= 0 then
            fs = fs
                .. string.format(
                    "textarea[0.5,4;8,2;;Error message when trying to form multiblock:;%s]",
                    meta:get_string("errmsg")
                )
        end
        return fs
    else
        return [[
formspec_version[7]
size[8.2,9]
style_type[list;spacing=.2;size=.8]
list[context;input;1,2;1,1;]
list[context;output;3.5,0.5;4,4;]
list[current_player;main;0.2,5;8,4;]
listring[current_player;main]listring[context;input]listring[current_player;main]listring[context;output]listring[current_player;main]
]]
    end
end

-- THE META ARGUMENT IS IMPORTANT HERE
-- **It gets called on after_dig_node**, with the oldmeta being supplied
-- so core.get_meta and meta (arg) would be different in that case!!... actually it would be a different TYPE
local function make_schem(pos, meta)
    meta = meta or core.get_meta(pos)
    local motor_rows
    if type(meta) == "table" then
        motor_rows = math.max(1, meta.fields.num_of_motor_rows or 1)
    else
        motor_rows = math.max(1, meta:get_int("num_of_motor_rows"))
    end
    if cached_schems[motor_rows] then return cached_schems[motor_rows] end
    meta = nil
    pos = nil

    -- should be only f(motor_rows) => schem, nothing else, no pos, no meta.
    local schemdata = {}
    local schem = {
        data = schemdata,
        categories = {
            machine_casing = {
                ["sbz_multiblocks:crusher_casing"] = true,
                ["sbz_multiblocks:crusher_power_port"] = true,
                ["sbz_multiblocks:crusher_item_input"] = true,
                ["sbz_multiblocks:crusher_item_output"] = true,
                default = "sbz_multiblocks:crusher_casing",
            },
        },
        limits = {
            ["sbz_multiblocks:crusher_power_port"] = { max = 1, min = 1 },
            ["sbz_multiblocks:crusher_item_input"] = { min = 0, max = 1 },
            ["sbz_multiblocks:crusher_item_output"] = { min = 0, max = 1 },
        },
        item_input = "sbz_multiblocks:crusher_item_input",
        item_output = "sbz_multiblocks:crusher_item_output",
        power_port = "sbz_multiblocks:crusher_power_port",
    }

    -- Front face (x = 0): controller at (0,0,0), rest machine casing
    for y = 0, 1 do
        for z = 0, 3 do
            if y == 0 and z == 0 then
                schemdata[h(vector.new(0, y, z))] = "sbz_multiblocks:crusher_controller"
            else
                schemdata[h(vector.new(0, y, z))] = "machine_casing"
            end
        end
    end

    -- Motor layers (x = 1 to motor_rows)
    for x = 1, motor_rows do
        for y = 0, 1 do
            for z = 0, 3 do
                schemdata[h(vector.new(x, y, z))] = "sbz_multiblocks:crusher_motor"
            end
        end
    end

    -- Back face (x = motor_rows + 1): machine casing
    for y = 0, 1 do
        for z = 0, 3 do
            schemdata[h(vector.new(motor_rows + 1, y, z))] = "machine_casing"
        end
    end

    cached_schems[motor_rows] = sbz_api.make_immutable(schem)
    return schem
end

-- contains storage
core.register_node(
    "sbz_multiblocks:crusher_controller",
    ud({
        description = S("Crusher Controller"),
        sounds = sbz_audio.machine(),
        groups = {
            matter = 1,
            multiblock_controller = 1,
        },
        paramtype2 = "color",
        tiles = {
            "crusher_top_bottom.png",
            "crusher_top_bottom.png",
            "crusher_controller.png",
        },
        light_source = 3,
        on_construct = function(pos)
            local meta = core.get_meta(pos)
            meta:set_int("num_of_motor_rows", 1) -- default
            meta:set_string("formspec", get_crusher_controller_formspec(pos))
            local inv = meta:get_inventory()
            inv:set_size("input", 1)
            inv:set_size("output", 16)
        end,
        on_receive_fields = function(pos, _, fields, sender)
            local meta = core.get_meta(pos)
            local is_multiblock = sbz_api.multiblocks.get_link(pos, meta, "power_port") ~= nil
            if not is_multiblock then
                if fields.num_of_motor_rows then
                    local scrollbar_event = core.explode_scrollbar_event(fields.num_of_motor_rows)
                    if scrollbar_event.type == "CHG" and scrollbar_event.value <= 8 and scrollbar_event.value >= 1 then
                        meta:set_int("num_of_motor_rows", scrollbar_event.value)
                    end
                end
                if fields.show_ghosts then
                    local default_expiration = 8
                    local last_used = meta:get_int("last_used_build_helper")
                    if os.difftime(os.time(), last_used) >= default_expiration then
                        local schem = make_schem(pos)
                        sbz_api.multiblocks.draw_schematic(pos, schem)
                        meta:set_int("last_used_build_helper", os.time())
                    else
                        core.chat_send_player(
                            sender:get_player_name(),
                            "You need to wait "
                                .. (default_expiration - os.difftime(os.time(), last_used))
                                .. " seconds before showing build plan again."
                        )
                    end
                end
                if fields.form_multiblock then
                    if meta:get_int("num_of_motor_rows") == 0 then meta:set_int("num_of_motor_rows", 1) end
                    local schem = make_schem(pos)
                    local result = sbz_api.multiblocks.form_multiblock(pos, schem)
                    if result.success == false then
                        meta:set_string("errmsg", result.errmsg)
                    else
                        meta:set_string("errmsg", "")
                        sbz_api.multiblocks.set_link(pos, meta, "power_port", result.power_port)
                        if result.item_output then
                            sbz_api.multiblocks.set_link(pos, meta, "item_output", result.item_output)
                        end
                    end
                end
            end
            meta:set_string("formspec", get_crusher_controller_formspec(pos))
        end,
        -- handle crushing and output port :D
        power_port_action = function(pos, meta)
            local num_motor_rows = meta:get_int("num_of_motor_rows")
            local efficiency = num_motor_rows * 8
            local inventory = meta:get_inventory()

            local input_stack = inventory:get_stack("input", 1)
            if input_stack:is_empty() then return false end

            local out, count, decremented = sbz_api.recipe.resolve_single_craft(input_stack, "crushing", false)
            if not out then return false end
            if not inventory:room_for_item("output", out) then return false end

            for _ = 1, efficiency do
                input_stack = inventory:get_stack("input", 1)
                if input_stack:is_empty() then break end

                out, count, decremented = sbz_api.recipe.resolve_single_craft(input_stack, "crushing", false)
                if not out then break end
                if not inventory:room_for_item("output", out) then break end

                local new_input = ItemStack(input_stack)
                new_input:set_count(input_stack:get_count() - decremented)
                inventory:set_stack("input", 1, new_input)
                inventory:add_item("output", out)

                -- Pebble --> water cell bonus (same as single-block crusher)
                if input_stack:get_name() == "sbz_resources:pebbles" then
                    if inventory:contains_item("output", "sbz_chem:empty_fluid_cell") then
                        inventory:remove_item("output", "sbz_chem:empty_fluid_cell")
                        if inventory:room_for_item("output", "sbz_chem:water_fluid_cell") then
                            inventory:add_item("output", "sbz_chem:water_fluid_cell")
                        else
                            core.add_item(pos, "sbz_chem:water_fluid_cell")
                        end
                    end
                end
            end

            -- dump to item output
            local item_output = sbz_api.multiblocks.get_link(pos, meta, "item_output")
            if item_output then
                local node = sbz_api.get_node_force(item_output)
                if node and core.get_item_group(node.name, "multiblock_item_output") > 0 then
                    local list = inventory:get_list("output")
                    for _, stack in pairs(list) do
                        local dir = -core.facedir_to_dir(node.param2)
                        local vel = { x = dir.x, y = dir.y, z = dir.z, speed = 1 }
                        pipeworks.tube_inject_item(vector.add(item_output, dir), item_output, vel, stack)
                    end
                    local empty = {}
                    for i = 1, 16 do
                        empty[i] = ItemStack()
                    end
                    inventory:set_list("output", empty)
                end
            end
        end,
        allow_metadata_inventory_put = function(pos, listname, index, stack, player)
            if listname == "output" then return 0 end -- dont allow inserting to output
            return stack:get_count()
        end,
        on_multiblock_break = function(pos, meta)
            sbz_api.multiblocks.set_link(pos, meta, "power_port", nil) -- this makes it aware that it should be off
            sbz_api.multiblocks.set_link(pos, meta, "item_output", nil)
            meta:set_string("formspec", get_crusher_controller_formspec(pos))
        end,
        get_schematic = make_schem,
        after_dig_node = sbz_api.multiblocks.after_dig_controller("sbz_multiblocks:crusher_controller"),
        before_movenode = sbz_api.multiblocks.before_movenode,
    })
)

-- Casing
core.register_node(
    "sbz_multiblocks:crusher_casing",
    ud({
        description = S("Crusher Casing"),
        sounds = sbz_audio.machine(),
        groups = {
            matter = 1,
            wallsharing = 1,
        },
        info_extra = S("Sturdy housing for a crusher."),
        drawtype = "glasslike_framed",
        paramtype = "light",
        paramtype2 = "color",
        tiles = {
            "blast_furnace_casing_frame.png",
            "crusher_casing_inner.png",
        },
        light_source = 3,
        after_dig_node = sbz_api.multiblocks.after_dig,
        before_movenode = sbz_api.multiblocks.before_movenode,
    })
)

-- Crusher motor
core.register_node(
    "sbz_multiblocks:crusher_motor",
    ud({
        ui_category = "machines",
        description = S("Crusher Motor"),
        sounds = sbz_audio.machine(),
        groups = {
            matter = 1,
        },
        drawtype = "glasslike_framed",
        paramtype = "light",
        paramtype2 = "color",
        tiles = {
            "blast_furnace_casing_frame.png",
            "crusher_motor_inner.png",
        },
        use_texture_alpha = "clip",
        light_source = 3,
        after_dig_node = sbz_api.multiblocks.after_dig,
        before_movenode = sbz_api.multiblocks.before_movenode,
    })
)

-- Power port
local crusher_power_consume = 5

sbz_api.register_machine(
    "sbz_multiblocks:crusher_power_port",
    ud({
        description = S("Crusher Power Port"),
        sounds = sbz_audio.machine(),
        groups = {
            matter = 1,
            multiblock_power_port = 1,
        },
        connect_sides = { "front" },
        paramtype = "light",
        paramtype2 = "colorfacedir",
        tiles = {
            "crusher_top_bottom.png",
            "crusher_top_bottom.png",
            "crusher_casing_inner.png",
            "crusher_casing_inner.png",
            "crusher_casing_inner.png",
            "crusher_power_port_front.png",
        },
        light_source = 3,
        action = function(pos, node, meta, supply, demand, dir)
            local controller_pos = sbz_api.multiblocks.get_controller(pos, meta)
            local controller_node
            if controller_pos then controller_node = sbz_api.get_node_force(controller_pos) end
            if
                controller_pos
                and controller_node
                and (controller_node or {}).name == "sbz_multiblocks:crusher_controller"
            then
                local num_motor_rows = core.get_meta(controller_pos):get_int("num_of_motor_rows")
                local motors = num_motor_rows * 8
                local motor_consume = motors * crusher_power_consume
                if supply >= demand + motor_consume then
                    meta:set_int("active", 1)
                    meta:set_string(
                        "infotext",
                        S(
                            "Powering @1 motors, consuming @2Cj, @3Cj per motor",
                            motors,
                            motor_consume,
                            crusher_power_consume
                        )
                    )
                    if
                        core.registered_nodes[controller_node.name].power_port_action(
                            controller_pos,
                            core.get_meta(controller_pos)
                        ) == false
                    then
                        meta:set_string("infotext", S("Crusher is idle."))
                        return 0
                    else
                        return motor_consume
                    end
                else
                    meta:set_int("active", 0)
                    meta:set_string("infotext", "Not enough power, needs: " .. motor_consume .. "Cj")
                    return 0
                end
            else
                meta:set_int("active", 0)
                meta:set_string("infotext", S("Not linked"))
                return 0
            end
        end,
        after_dig_node = sbz_api.multiblocks.after_dig,
        before_movenode = sbz_api.multiblocks.before_movenode,
    })
)

-- Item input
core.register_node(
    "sbz_multiblocks:crusher_item_input",
    ud({
        description = S("Crusher Item Input"),
        sounds = sbz_audio.machine(),
        info_extra = S("Items sent here go straight into the crusher's input slot."),
        groups = {
            matter = 1,
            tubedevice = 1,
            tubedevice_receiver = 1,
            multiblock_item_input = 1,
        },
        connect_sides = { "front" },
        paramtype = "light",
        paramtype2 = "colorfacedir",
        tiles = {
            "crusher_top_bottom.png",
            "crusher_top_bottom.png",
            "crusher_casing_inner.png",
            "crusher_casing_inner.png",
            "crusher_casing_inner.png",
            "crusher_item_input.png",
        },
        light_source = 3,
        tube = {
            connect_sides = { front = 1 },
            can_insert = function(pos, node, stack, direction)
                local meta = core.get_meta(pos)
                local controller_pos = sbz_api.multiblocks.get_controller(pos, meta)
                if not controller_pos then
                    return false
                else
                    meta = core.get_meta(controller_pos)
                    local inv = meta:get_inventory()
                    local input_stack = inv:get_stack("input", 1)
                    if input_stack:is_empty() or input_stack:get_name() == stack:get_name() then
                        if input_stack:get_stack_max() == input_stack:get_count() then return false end
                        return true
                    end
                    return false
                end
            end,
            insert_object = function(pos, node, stack, direction)
                -- returns leftover
                local meta = core.get_meta(pos)
                local controller_pos = sbz_api.multiblocks.get_controller(pos, meta)
                if not controller_pos then
                    return stack
                else
                    meta = core.get_meta(controller_pos)
                    local inv = meta:get_inventory()
                    local input_stack = inv:get_stack("input", 1)
                    if input_stack:is_empty() or input_stack:get_name() == stack:get_name() then
                        if input_stack:get_stack_max() == input_stack:get_count() then return stack end
                        -- can actually insert
                        local leftover = input_stack:add_item(stack)
                        inv:set_stack("input", 1, input_stack)
                        return leftover
                    end
                    return stack
                end
            end,
        },
        after_dig_node = sbz_api.multiblocks.after_dig,
        before_movenode = sbz_api.multiblocks.before_movenode,
    })
)

-- Item output
core.register_node(
    "sbz_multiblocks:crusher_item_output",
    ud({
        description = S("Crusher Item Output"),
        sounds = sbz_audio.machine(),
        groups = {
            matter = 1,
            tubedevice = 1,
            tubedevice_receiver = 1,
            multiblock_item_output = 1,
        },
        connect_sides = { "front" },
        paramtype = "light",
        paramtype2 = "colorfacedir",
        tiles = {
            "crusher_top_bottom.png",
            "crusher_top_bottom.png",
            "crusher_casing_inner.png",
            "crusher_casing_inner.png",
            "crusher_casing_inner.png",
            "crusher_item_output.png",
        },
        light_source = 3,
        disallow_pipeworks = true,
        tube = {
            connect_sides = { front = 1 },
            can_insert = function(pos, node, stack, direction)
                return false
            end,
            insert_object = function(pos, node, stack, direction)
                return stack
            end,
            priority = -1,
        },
        after_dig_node = sbz_api.multiblocks.after_dig,
        before_movenode = sbz_api.multiblocks.before_movenode,
    })
)

-- Wrench blacklist
wrench.blacklist_item("sbz_multiblocks:crusher_controller")
wrench.blacklist_item("sbz_multiblocks:crusher_casing")
wrench.blacklist_item("sbz_multiblocks:crusher_motor")
wrench.blacklist_item("sbz_multiblocks:crusher_item_input")
wrench.blacklist_item("sbz_multiblocks:crusher_item_output")

do -- Crusher Casing recipe scope
    local Crusher_Casing = "sbz_multiblocks:crusher_casing"
    local amount = 9
    local IB = "sbz_chem:iron_block"
    local TB = "sbz_chem:titanium_block"
    core.register_craft({
        output = Crusher_Casing .. " " .. tostring(amount),
        recipe = {
            { IB, IB, IB },
            { IB, TB, IB },
            { IB, IB, IB },
        },
    })
end

do -- Crusher Controller recipe scope
    local Crusher_Controller = "sbz_multiblocks:crusher_controller"
    local CC = "sbz_multiblocks:crusher_casing"
    local SP = "sbz_resources:simple_processor"
    core.register_craft({
        output = Crusher_Controller,
        recipe = {
            { CC, CC, CC },
            { CC, SP, CC },
            { CC, CC, CC },
        },
    })
end

do -- Crusher Motor recipe scope
    local Crusher_Motor = "sbz_multiblocks:crusher_motor"
    local amount = 2
    local CC = "sbz_multiblocks:crusher_casing"
    local CR = "sbz_chem:crusher"
    local DR = "sbz_resources:drill"
    core.register_craft({
        output = Crusher_Motor .. " " .. tostring(amount),
        recipe = {
            { CC, CR, CC },
            { CC, DR, CC },
            { CC, CR, CC },
        },
    })
end

do -- Crusher Power Port recipe scope
    local Crusher_Power_Port = "sbz_multiblocks:crusher_power_port"
    local CC = "sbz_multiblocks:crusher_casing"
    local PP = "sbz_power:power_pipe"
    core.register_craft({
        output = Crusher_Power_Port,
        recipe = {
            { CC, CC, CC },
            { CC, PP, CC },
            { CC, CC, CC },
        },
    })
end

do -- Crusher Item Input recipe scope
    local Crusher_Item_Input = "sbz_multiblocks:crusher_item_input"
    local CC = "sbz_multiblocks:crusher_casing"
    local SR = "sbz_resources:storinator_bronze"
    core.register_craft({
        output = Crusher_Item_Input,
        recipe = {
            { CC, CC, CC },
            { CC, SR, CC },
            { CC, CC, CC },
        },
    })
end

do -- Crusher Item Output recipe scope
    local Crusher_Item_Output = "sbz_multiblocks:crusher_item_output"
    local CC = "sbz_multiblocks:crusher_casing"
    local AF = "pipeworks:automatic_filter_injector"
    core.register_craft({
        output = Crusher_Item_Output,
        recipe = {
            { CC, CC, CC },
            { CC, AF, CC },
            { CC, CC, CC },
        },
    })
end
