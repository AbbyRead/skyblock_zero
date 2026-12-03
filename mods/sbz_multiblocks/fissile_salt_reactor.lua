local S = core.get_translator("sbz_multiblocks")

local SALT = "sbz_chem:lithium_thorium_tetrafluoride_fluid_source"
local SALT_FLOWING = "sbz_chem:lithium_thorium_tetrafluoride_fluid_flowing"

local SMELTER_CONTROLLER = "sbz_multiblocks:fissile_salt_smelter_controller"
local SMELTER_CASING = "sbz_multiblocks:fissile_salt_smelter_casing"
local SMELTER_POWER_PORT = "sbz_multiblocks:fissile_salt_smelter_power_port"
local SMELTER_ITEM_INPUT = "sbz_multiblocks:fissile_salt_smelter_item_input"
local SMELTER_FLUID_OUTPUT = "sbz_multiblocks:fissile_salt_smelter_fluid_output"

local REACTOR_CONTROLLER = "sbz_multiblocks:fissile_salt_reactor_controller"
local REACTOR_CASING = "sbz_multiblocks:fissile_salt_reactor_casing"
local REACTOR_CORE = "sbz_multiblocks:fissile_salt_reactor_core"
local REACTOR_CORE_ACTIVE = REACTOR_CORE .. "_active"
local REACTOR_POWER_PORT = "sbz_multiblocks:fissile_salt_reactor_power_port"
local REACTOR_FLUID_INPUT = "sbz_multiblocks:fissile_salt_reactor_fluid_input"

local SMELTER_POWER_PER_OPERATION = 60
local SMELTER_OUTPUT_STORAGE = 100

local SMELTER_RECIPE_INPUTS = {
    "sbz_chem:lithium_block",
    "sbz_chem:thorium_block",
    "sbz_chem:fluorite_salt_crystal",
}
local SMELTER_RECIPE_OUTPUT_COUNT = 9

local REACTOR_POWER_OUTPUT = 2000
local REACTOR_ACTION_INTERVAL = 1 -- 1L fuel/s consumed
local REACTOR_INPUT_STORAGE = 100

local SMELTER_INPUT_NAMES = {}
for _, name in ipairs(SMELTER_RECIPE_INPUTS) do
    SMELTER_INPUT_NAMES[name] = true
end

local h = core.hash_node_position
local uh = core.get_position_from_hash
local vn = vector.new

local salt_color = "#caa0ff"

sbz_api.recipe.register_craft_type({
    type = "fissile_salt_smelting",
    description = S("Fissile Salt Smelting"),
    icon = "melter_front_on.png",
    width = 2,
    height = 1,
    uses_crafting_grid = false,
    single = false,
})

sbz_api.recipe.register_craft({
    type = "fissile_salt_smelting",
    output = SALT .. " " .. SMELTER_RECIPE_OUTPUT_COUNT,
    items = {
        SMELTER_RECIPE_INPUTS[1],
        SMELTER_RECIPE_INPUTS[2],
    },
})

local function find_port(controller_pos, schem, node_name)
    for hpos in pairs(schem.data) do
        local port_pos = vector.add(controller_pos, uh(hpos))
        local node = core.get_node(port_pos)
        if node.name == node_name then return port_pos end
    end
end

local REACTOR_CORE_OFFSET = vn(1, 1, 1)

local function set_reactor_core_active(controller_pos, active)
    if not controller_pos then return end
    local core_pos = vector.add(controller_pos, REACTOR_CORE_OFFSET)
    local node = core.get_node(core_pos)
    if node.name ~= REACTOR_CORE and node.name ~= REACTOR_CORE_ACTIVE then return end

    local target = active and REACTOR_CORE_ACTIVE or REACTOR_CORE
    if node.name ~= target then
        core.swap_node(core_pos, {
            name = target,
            param1 = node.param1,
            param2 = node.param2,
        })
    end
end

local function get_smelter_controller_formspec(pos)
    local meta = core.get_meta(pos)
    if not sbz_api.multiblocks.get_link(pos, meta, "power_port") then
        local fs = [[
formspec_version[7]
size[8,6]
button[0.5,0.5;3,1;form_multiblock;Form Multiblock]
button[4.5,0.5;3,1;show_ghosts;Show Build Plan]
label[0.5,2;Build a 2x2x3 fissile salt smelter.]
label[0.5,2.5;It needs 1 power port, 1 item input and 1 fluid output.]
]]
        local errmsg = meta:get_string("errmsg")
        if errmsg ~= "" then
            fs = fs
                .. string.format(
                    "textarea[0.5,3.5;7,2;;Error message when trying to form multiblock:;%s]",
                    core.formspec_escape(errmsg)
                )
        end
        return fs
    end

    return [[
formspec_version[7]
size[8,8]
label[0.5,0.3;Fissile Salt Smelter]
list[context;input;0.5,1;3,1;]
label[0.5,2.2;Input: 1 Lithium Block + 1 Thorium Block + 1 Fluorite Salt Crystal]
label[0.5,2.7;Output: 9 Lithium-Thorium Tetrafluoride (LiThF₄)]
label[0.5,3.2;Pump the molten salt out of the fluid output port.]
list[current_player;main;0.2,5;8,4;]
listring[current_player;main]listring[context;input]listring[current_player;main]
]]
end

local function get_reactor_controller_formspec(pos)
    local meta = core.get_meta(pos)
    if not sbz_api.multiblocks.get_link(pos, meta, "power_port") then
        local fs = [[
formspec_version[7]
size[8,6]
button[0.5,0.5;3,1;form_multiblock;Form Multiblock]
button[4.5,0.5;3,1;show_ghosts;Show Build Plan]
label[0.5,2;Build a 3x3x3 fissile salt reactor.]
label[0.5,2.5;It needs 1 power port, 1 fluid input and a core in the center.]
]]
        local errmsg = meta:get_string("errmsg")
        if errmsg ~= "" then
            fs = fs
                .. string.format(
                    "textarea[0.5,3.5;7,2;;Error message when trying to form multiblock:;%s]",
                    core.formspec_escape(errmsg)
                )
        end
        return fs
    end

    local salt_count = 0
    local fluid_input = sbz_api.multiblocks.get_link(pos, meta, "fluid_input")
    if fluid_input then
        local lqinv = core.deserialize(core.get_meta(fluid_input):get_string("liquid_inv"))
        if lqinv and lqinv[1] then salt_count = lqinv[1].count or 0 end
    end

    return "formspec_version[7]size[8,6]"
        .. sbz_api.bar(
            salt_count,
            REACTOR_INPUT_STORAGE,
            0.2,
            0.2,
            S("salt"),
            S("Fissile Salt Buffer"),
            S("Pump Lithium-Thorium Tetrafluoride (LiThF₄) into the fluid input port.")
        )
        .. [[
label[5.4,0.5;Fissile Salt Reactor]
label[5.4,1.2;Generating power]
label[5.4,1.8;2000 Cj per tick]
label[5.4,2.8;The reactor consumes 1 salt]
label[5.4,3.3;every second while running.]
label[5.4,4.3;Connect the power port to your grid.]
]]
end

local function refresh_reactor_formspec(controller_pos)
    local node = core.get_node(controller_pos)
    if node.name ~= REACTOR_CONTROLLER then return end
    core.get_meta(controller_pos):set_string("formspec", get_reactor_controller_formspec(controller_pos))
end

local cached_smelter_schem
local function make_smelter_schem()
    if cached_smelter_schem then return cached_smelter_schem end

    local data = {}
    local schem = {
        data = data,
        categories = {
            machine_casing = {
                [SMELTER_CASING] = true,
                [SMELTER_POWER_PORT] = true,
                [SMELTER_ITEM_INPUT] = true,
                [SMELTER_FLUID_OUTPUT] = true,
                default = SMELTER_CASING,
            },
        },
        limits = {
            [SMELTER_POWER_PORT] = { min = 1, max = 1 },
            [SMELTER_ITEM_INPUT] = { min = 1, max = 1 },
            [SMELTER_FLUID_OUTPUT] = { min = 1, max = 1 },
        },
        item_input = SMELTER_ITEM_INPUT,
        power_port = SMELTER_POWER_PORT,
    }

    -- 2x2 base, 3 nodes tall.
    for x = 0, 1 do
        for z = 0, 1 do
            for y = 0, 2 do
                if x == 0 and y == 0 and z == 0 then
                    data[h(vn(x, y, z))] = SMELTER_CONTROLLER
                else
                    data[h(vn(x, y, z))] = "machine_casing"
                end
            end
        end
    end

    cached_smelter_schem = sbz_api.make_immutable(schem)
    return cached_smelter_schem
end

local cached_reactor_schem
local function make_reactor_schem()
    if cached_reactor_schem then return cached_reactor_schem end

    local data = {}
    local schem = {
        data = data,
        categories = {
            machine_casing = {
                [REACTOR_CASING] = true,
                [REACTOR_POWER_PORT] = true,
                [REACTOR_FLUID_INPUT] = true,
                default = REACTOR_CASING,
            },
        },
        limits = {
            [REACTOR_POWER_PORT] = { min = 1, max = 1 },
            [REACTOR_FLUID_INPUT] = { min = 1, max = 1 },
        },
        power_port = REACTOR_POWER_PORT,
    }

    for x = 0, 2 do
        for y = 0, 2 do
            for z = 0, 2 do
                local p = vn(x, y, z)
                if x == 0 and y == 0 and z == 0 then
                    data[h(p)] = REACTOR_CONTROLLER
                elseif x == 1 and y == 1 and z == 1 then
                    data[h(p)] = REACTOR_CORE
                else
                    data[h(p)] = "machine_casing"
                end
            end
        end
    end

    cached_reactor_schem = sbz_api.make_immutable(schem)
    return cached_reactor_schem
end

local ud = unifieddyes.def

core.register_node(
    SMELTER_CONTROLLER,
    ud({
        description = S("Fissile Salt Smelter Controller"),
        sounds = sbz_audio.machine(),
        groups = {
            matter = 1,
            multiblock_controller = 1,
        },
        paramtype2 = "color",
        tiles = {
            "safe_body.png",
            "safe_body.png",
            "safe_front.png^controller_overlay.png",
            "safe_body.png",
            "vents_side_angular.png",
            "vents_side_angular.png",
        },
        light_source = 7,
        on_construct = function(pos)
            local meta = core.get_meta(pos)
            local inv = meta:get_inventory()
            inv:set_size("input", 3)
            meta:set_string("formspec", get_smelter_controller_formspec(pos))
        end,
        allow_metadata_inventory_put = function(pos, listname, index, stack, player)
            if listname ~= "input" then return 0 end
            if not SMELTER_INPUT_NAMES[stack:get_name()] then return 0 end
            return stack:get_count()
        end,
        on_receive_fields = function(pos, _, fields, sender)
            local meta = core.get_meta(pos)
            if sbz_api.multiblocks.get_link(pos, meta, "power_port") then return end

            if fields.show_ghosts then
                local default_expiration = 8
                local last_used = meta:get_int("last_used_build_helper")
                if os.difftime(os.time(), last_used) >= default_expiration then
                    sbz_api.multiblocks.draw_schematic(pos, make_smelter_schem())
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
                local schem = make_smelter_schem()
                local result = sbz_api.multiblocks.form_multiblock(pos, schem)
                if result.success == false then
                    meta:set_string("errmsg", result.errmsg)
                else
                    local fluid_output = find_port(pos, schem, SMELTER_FLUID_OUTPUT)
                    if not fluid_output then
                        meta:set_string("errmsg", S("No fluid output port found."))
                        sbz_api.multiblocks.break_multiblock(pos, schem)
                    else
                        meta:set_string("errmsg", "")
                        sbz_api.multiblocks.set_link(pos, meta, "power_port", result.power_port)
                        sbz_api.multiblocks.set_link(pos, meta, "fluid_output", fluid_output)
                        meta:set_string("infotext", S("Fissile salt smelter ready."))
                    end
                end
            end

            meta:set_string("formspec", get_smelter_controller_formspec(pos))
        end,
        power_port_action = function(pos, meta)
            local fluid_output = sbz_api.multiblocks.get_link(pos, meta, "fluid_output")
            if not fluid_output then
                meta:set_string("infotext", S("Not linked to a fluid output port."))
                return false
            end

            local output_node = core.get_node(fluid_output)
            local output_def = core.registered_nodes[output_node.name]
            if not output_def or not output_def.on_liquid_inv_update then
                meta:set_string("infotext", S("The fluid output port is missing."))
                return false
            end

            local output_meta = core.get_meta(fluid_output)
            local lqinv = core.deserialize(output_meta:get_string("liquid_inv")) --[[@as sbz.LiquidInv]]
            if not lqinv or not lqinv[1] then
                meta:set_string("infotext", S("The fluid output port has no liquid inventory."))
                return false
            end

            local slot = lqinv[1]
            if slot.name ~= "any" and slot.name ~= SALT then
                meta:set_string("infotext", S("The fluid output port contains a different liquid."))
                return false
            end

            local inventory = meta:get_inventory()
            local input_list = inventory:get_list("input")

            for _, needed_name in ipairs(SMELTER_RECIPE_INPUTS) do
                local found = false
                for _, stack in ipairs(input_list) do
                    if stack:get_name() == needed_name and stack:get_count() >= 1 then
                        found = true
                        break
                    end
                end
                if not found then
                    meta:set_string("infotext", S("No valid recipe. Insert lithium and thorium blocks."))
                    return false
                end
            end

            local room = lqinv.max_count_in_each_stack - slot.count
            if room < SMELTER_RECIPE_OUTPUT_COUNT then
                meta:set_string("infotext", S("The fluid output port is full."))
                return false
            end

            for _, needed_name in ipairs(SMELTER_RECIPE_INPUTS) do
                inventory:remove_item("input", ItemStack(needed_name))
            end

            slot.name = SALT
            slot.count = slot.count + SMELTER_RECIPE_OUTPUT_COUNT
            output_meta:set_string("liquid_inv", core.serialize(lqinv))
            output_def.on_liquid_inv_update(fluid_output, lqinv)

            meta:set_string("infotext", S("Smelting Lithium-Thorium Tetrafluoride (LiThF₄)."))
            return true
        end,
        on_multiblock_break = function(pos, meta)
            sbz_api.multiblocks.set_link(pos, meta, "power_port", nil)
            sbz_api.multiblocks.set_link(pos, meta, "fluid_output", nil)
            meta:set_string("formspec", get_smelter_controller_formspec(pos))
        end,
        get_schematic = make_smelter_schem,
        after_dig_node = sbz_api.multiblocks.after_dig_controller(SMELTER_CONTROLLER),
        before_movenode = sbz_api.multiblocks.before_movenode,
    })
)

core.register_node(
    SMELTER_CASING,
    ud({
        description = S("Fissile Salt Smelter Casing"),
        sounds = sbz_audio.machine(),
        groups = {
            matter = 1,
            wallsharing = 1,
        },
        info_extra = S("Heat-resistant housing for a fissile salt smelter."),
        paramtype = "light",
        paramtype2 = "color",
        tiles = {
            "safe_body.png",
            "safe_body.png",
            "safe_front.png",
            "safe_body.png",
            "vents_side_angular.png",
            "vents_side_angular.png",
        },
        light_source = 3,
        after_dig_node = sbz_api.multiblocks.after_dig,
        before_movenode = sbz_api.multiblocks.before_movenode,
    })
)

sbz_api.register_machine(
    SMELTER_POWER_PORT,
    ud({
        description = S("Fissile Salt Smelter Power Port"),
        sounds = sbz_audio.machine(),
        info_power_needed = SMELTER_POWER_PER_OPERATION,
        groups = {
            matter = 1,
            multiblock_power_port = 1,
        },
        connect_sides = { "front" },
        paramtype = "light",
        paramtype2 = "colorfacedir",
        tiles = {
            "safe_body.png",
            "safe_body.png",
            "safe_body.png",
            "safe_body.png",
            "safe_body.png",
            "safe_front.png^power_port_overlay.png",
        },
        light_source = 7,
        action = function(pos, node, meta, supply, demand)
            local controller_pos = sbz_api.multiblocks.get_controller(pos, meta)
            local controller_node
            if controller_pos then controller_node = sbz_api.get_node_force(controller_pos) end
            if controller_pos and controller_node and (controller_node or {}).name == SMELTER_CONTROLLER then
                if supply < demand + SMELTER_POWER_PER_OPERATION then
                    meta:set_string("infotext", S("Not enough power, needs: @1Cj", SMELTER_POWER_PER_OPERATION))
                    return 0
                end

                local worked = core.registered_nodes[controller_node.name].power_port_action(
                    controller_pos,
                    core.get_meta(controller_pos)
                )
                if worked == false then
                    meta:set_string("infotext", S("Fissile salt smelter is idle."))
                    return 0
                end

                meta:set_string("infotext", S("Smelting, consuming @1Cj", SMELTER_POWER_PER_OPERATION))
                return SMELTER_POWER_PER_OPERATION
            end

            meta:set_string("infotext", S("Not linked"))
            return 0
        end,
        after_dig_node = sbz_api.multiblocks.after_dig,
        before_movenode = sbz_api.multiblocks.before_movenode,
    })
)

core.register_node(
    SMELTER_ITEM_INPUT,
    ud({
        description = S("Fissile Salt Smelter Item Input"),
        sounds = sbz_audio.machine(),
        info_extra = S("Items sent here go into the smelter's input slots."),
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
            "fissile_reactor_top.png",
            "fissile_reactor_bottom.png",
            "fissile_reactor_casing.png",
            "fissile_reactor_casing.png",
            "fissile_reactor_casing.png",
            "fissile_reactor_casing.png^item_input_overlay.png",
        },
        light_source = 3,
        tube = {
            connect_sides = { front = 1 },
            can_insert = function(pos, node, stack, direction)
                if not SMELTER_INPUT_NAMES[stack:get_name()] then return false end
                local meta = core.get_meta(pos)
                local controller_pos = sbz_api.multiblocks.get_controller(pos, meta)
                if not controller_pos then return false end
                local inv = core.get_meta(controller_pos):get_inventory()
                for i = 1, 3 do
                    local input_stack = inv:get_stack("input", i)
                    if input_stack:is_empty() or input_stack:get_name() == stack:get_name() then
                        return input_stack:get_count() < input_stack:get_stack_max()
                    end
                end
                return false
            end,
            insert_object = function(pos, node, stack, direction)
                if not SMELTER_INPUT_NAMES[stack:get_name()] then return stack end
                local meta = core.get_meta(pos)
                local controller_pos = sbz_api.multiblocks.get_controller(pos, meta)
                if not controller_pos then return stack end
                local inv = core.get_meta(controller_pos):get_inventory()
                for i = 1, 3 do
                    local input_stack = inv:get_stack("input", i)
                    if input_stack:is_empty() or input_stack:get_name() == stack:get_name() then
                        local leftover = input_stack:add_item(stack)
                        inv:set_stack("input", i, input_stack)
                        return leftover
                    end
                end
                return stack
            end,
        },
        after_dig_node = sbz_api.multiblocks.after_dig,
        before_movenode = sbz_api.multiblocks.before_movenode,
    })
)

core.register_node(
    SMELTER_FLUID_OUTPUT,
    ud({
        description = S("Fissile Salt Smelter Fluid Output"),
        sounds = sbz_audio.machine(),
        info_extra = S("Stores the molten salt. Connect a pump to move it to the reactor."),
        groups = {
            matter = 1,
            fluid_pipe_connects = 1,
            fluid_pipe_stores = 1,
            ui_fluid = 1,
        },
        connect_sides = { "front" },
        paramtype = "light",
        paramtype2 = "colorfacedir",
        tiles = {
            "safe_body.png",
            "safe_body.png",
            "safe_body.png^fluid_tank_side_overlay.png",
            "safe_body.png^fluid_tank_side_overlay.png",
            "safe_body.png^fluid_tank_side_overlay.png",
            "safe_body.png^pump_output_overlay.png",
        },
        light_source = 3,
        on_construct = function(pos)
            local meta = core.get_meta(pos)
            meta:set_string(
                "liquid_inv",
                core.serialize({
                    max_count_in_each_stack = SMELTER_OUTPUT_STORAGE,
                    [1] = {
                        name = "any",
                        count = 0,
                        can_change_name = true,
                    },
                })
            )
            meta:set_string("infotext", S("Empty"))
            meta:set_string("formspec", sbz_api.liquid_storage_fs(0, SMELTER_OUTPUT_STORAGE))
        end,
        ---@param lqinv sbz.LiquidInv
        on_liquid_inv_update = function(pos, lqinv)
            local meta = core.get_meta(pos)
            local slot = lqinv[1]
            if slot.name == "any" or slot.count <= 0 then
                meta:set_string("infotext", S("Empty"))
            else
                local def = core.registered_nodes[slot.name]
                local desc = sbz_api.human_readable_liquid(def, slot.name)
                meta:set_string(
                    "infotext",
                    ("Storing %s: %s/%s"):format(desc, slot.count, lqinv.max_count_in_each_stack)
                )
            end
            meta:set_string("formspec", sbz_api.liquid_storage_fs(slot.count, lqinv.max_count_in_each_stack))
        end,
        after_dig_node = sbz_api.multiblocks.after_dig,
        before_movenode = sbz_api.multiblocks.before_movenode,
    })
)

core.register_node(
    REACTOR_CONTROLLER,
    ud({
        description = S("Fissile Salt Reactor Controller"),
        sounds = sbz_audio.machine(),
        groups = {
            matter = 1,
            multiblock_controller = 1,
        },
        paramtype2 = "color",
        tiles = {
            "fissile_reactor_top.png",
            "fissile_reactor_bottom.png",
            "fissile_reactor_controller.png",
        },
        light_source = 7,
        on_construct = function(pos)
            core.get_meta(pos):set_string("formspec", get_reactor_controller_formspec(pos))
        end,
        on_receive_fields = function(pos, _, fields, sender)
            local meta = core.get_meta(pos)
            if sbz_api.multiblocks.get_link(pos, meta, "power_port") then return end

            if fields.show_ghosts then
                local default_expiration = 8
                local last_used = meta:get_int("last_used_build_helper")
                if os.difftime(os.time(), last_used) >= default_expiration then
                    sbz_api.multiblocks.draw_schematic(pos, make_reactor_schem())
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
                local schem = make_reactor_schem()
                local result = sbz_api.multiblocks.form_multiblock(pos, schem)
                if result.success == false then
                    meta:set_string("errmsg", result.errmsg)
                else
                    local fluid_input = find_port(pos, schem, REACTOR_FLUID_INPUT)
                    if not fluid_input then
                        meta:set_string("errmsg", S("No fluid input port found."))
                        sbz_api.multiblocks.break_multiblock(pos, schem)
                    else
                        meta:set_string("errmsg", "")
                        sbz_api.multiblocks.set_link(pos, meta, "power_port", result.power_port)
                        sbz_api.multiblocks.set_link(pos, meta, "fluid_input", fluid_input)
                        meta:set_string("infotext", S("Fissile salt reactor ready."))
                    end
                end
            end

            meta:set_string("formspec", get_reactor_controller_formspec(pos))
        end,
        generate_power = function(pos, meta)
            local fluid_input = sbz_api.multiblocks.get_link(pos, meta, "fluid_input")
            if not fluid_input then
                set_reactor_core_active(pos, false)
                meta:set_string("infotext", S("Not linked to a fluid input port."))
                return 0, true
            end

            local input_node = core.get_node(fluid_input)
            local input_def = core.registered_nodes[input_node.name]
            if not input_def or not input_def.on_liquid_inv_update then
                set_reactor_core_active(pos, false)
                meta:set_string("infotext", S("The fluid input port is missing."))
                return 0, true
            end

            local input_meta = core.get_meta(fluid_input)
            local lqinv = core.deserialize(input_meta:get_string("liquid_inv")) --[[@as sbz.LiquidInv]]
            if not lqinv or not lqinv[1] then
                set_reactor_core_active(pos, false)
                meta:set_string("infotext", S("The fluid input port has no liquid inventory."))
                return 0, true
            end

            local slot = lqinv[1]
            if slot.name ~= SALT or slot.count <= 0 then
                set_reactor_core_active(pos, false)
                meta:set_string("infotext", S("Waiting for Lithium-Thorium Tetrafluoride (LiThF₄)."))
                return 0, true
            end

            slot.count = slot.count - 1
            input_meta:set_string("liquid_inv", core.serialize(lqinv))
            input_def.on_liquid_inv_update(fluid_input, lqinv)

            set_reactor_core_active(pos, true)
            meta:set_int("last_active", os.time())
            meta:set_string("infotext", S("Running, generating @1Cj per tick.", REACTOR_POWER_OUTPUT))
            refresh_reactor_formspec(pos)
            return REACTOR_POWER_OUTPUT
        end,
        on_multiblock_break = function(pos, meta)
            set_reactor_core_active(pos, false)
            sbz_api.multiblocks.set_link(pos, meta, "power_port", nil)
            sbz_api.multiblocks.set_link(pos, meta, "fluid_input", nil)
            meta:set_string("formspec", get_reactor_controller_formspec(pos))
        end,
        get_schematic = make_reactor_schem,
        after_dig_node = sbz_api.multiblocks.after_dig_controller(REACTOR_CONTROLLER),
        before_movenode = sbz_api.multiblocks.before_movenode,
    })
)

core.register_node(
    REACTOR_CASING,
    ud({
        description = S("Fissile Salt Reactor Casing"),
        sounds = sbz_audio.machine(),
        groups = {
            matter = 1,
            wallsharing = 1,
        },
        info_extra = S("Radiation-shielded casing for a fissile salt reactor."),
        paramtype = "light",
        paramtype2 = "color",
        tiles = {
            "fissile_reactor_top.png",
            "fissile_reactor_bottom.png",
            "fissile_reactor_casing.png",
        },
        light_source = 3,
        after_dig_node = sbz_api.multiblocks.after_dig,
        before_movenode = sbz_api.multiblocks.before_movenode,
    })
)

core.register_node(
    REACTOR_CORE,
    ud({
        description = S("Fissile Salt Reactor Core"),
        sounds = sbz_audio.machine(),
        info_extra = S("Only emits radiation while the reactor is generating power."),
        groups = {
            matter = 1,
            explody = 2,
        },
        tiles = {
            "fissile_reactor_core.png",
        },
        light_source = 14,
        after_dig_node = sbz_api.multiblocks.after_dig,
        before_movenode = sbz_api.multiblocks.before_movenode,
    })
)

local reactor_core_active_def = ud({
    description = S("Fissile Salt Reactor Core"),
    sounds = sbz_audio.machine(),
    info_extra = S("Only emits radiation while the reactor is generating power."),
    groups = {
        matter = 1,
        radioactive = 10,
        explody = 2,
        not_in_creative_inventory = 1,
    },
    drop = REACTOR_CORE,
    tiles = {
        "fissile_reactor_core.png",
    },
    light_source = 14,
    after_dig_node = sbz_api.multiblocks.after_dig,
    before_movenode = sbz_api.multiblocks.before_movenode,
})
reactor_core_active_def.on_dig = nil
core.register_node(REACTOR_CORE_ACTIVE, reactor_core_active_def)

core.register_abm({
    label = "Fissile salt reactor core cooldown",
    nodenames = { REACTOR_CORE_ACTIVE },
    interval = 1,
    chance = 1,
    action = function(pos, node)
        local meta = core.get_meta(pos)
        local controller_pos = sbz_api.multiblocks.get_controller(pos, meta)
        local is_running = false
        if controller_pos and core.get_node(controller_pos).name == REACTOR_CONTROLLER then
            local controller_meta = core.get_meta(controller_pos)
            local power_port = sbz_api.multiblocks.get_link(controller_pos, controller_meta, "power_port")
            local forced_off = power_port and core.get_meta(power_port):get_int("force_off") == 1
            local last_active = controller_meta:get_int("last_active")
            is_running = not forced_off and last_active > 0 and (os.time() - last_active) <= 15
        end
        if not is_running then
            core.swap_node(pos, {
                name = REACTOR_CORE,
                param1 = node.param1,
                param2 = node.param2,
            })
        end
    end,
})

core.register_node(
    REACTOR_FLUID_INPUT,
    ud({
        description = S("Fissile Salt Reactor Fluid Input"),
        sounds = sbz_audio.machine(),
        info_extra = S("Pump Lithium-Thorium Tetrafluoride (LiThF₄) into this port to fuel the reactor."),
        groups = {
            matter = 1,
            fluid_pipe_connects = 1,
            fluid_pipe_stores = 1,
            ui_fluid = 1,
        },
        connect_sides = { "front" },
        paramtype = "light",
        paramtype2 = "colorfacedir",
        tiles = {
            "fissile_reactor_top.png",
            "fissile_reactor_bottom.png",
            "fissile_reactor_casing.png",
            "fissile_reactor_casing.png",
            "fissile_reactor_casing.png",
            "fissile_reactor_casing.png^reactor_coolantport_overlay.png",
        },
        light_source = 3,
        on_construct = function(pos)
            local meta = core.get_meta(pos)
            meta:set_string(
                "liquid_inv",
                core.serialize({
                    max_count_in_each_stack = REACTOR_INPUT_STORAGE,
                    [1] = {
                        name = SALT,
                        count = 0,
                        can_change_name = false,
                    },
                })
            )
            meta:set_string("infotext", S("Waiting for Lithium-Thorium Tetrafluoride (LiThF₄)."))
            meta:set_string("formspec", sbz_api.liquid_storage_fs(0, REACTOR_INPUT_STORAGE))
        end,
        ---@param lqinv sbz.LiquidInv
        on_liquid_inv_update = function(pos, lqinv)
            local meta = core.get_meta(pos)
            local slot = lqinv[1]
            if slot.count <= 0 then
                meta:set_string("infotext", S("Waiting for Lithium-Thorium Tetrafluoride (LiThF₄)."))
            else
                meta:set_string("infotext", ("Fissile salt: %s/%s"):format(slot.count, lqinv.max_count_in_each_stack))
            end
            meta:set_string("formspec", sbz_api.liquid_storage_fs(slot.count, lqinv.max_count_in_each_stack))

            local controller_pos = sbz_api.multiblocks.get_controller(pos, meta)
            if controller_pos then refresh_reactor_formspec(controller_pos) end
        end,
        after_dig_node = sbz_api.multiblocks.after_dig,
        before_movenode = sbz_api.multiblocks.before_movenode,
    })
)

sbz_api.register_generator(
    REACTOR_POWER_PORT,
    ud({
        description = S("Fissile Salt Reactor Power Port"),
        sounds = sbz_audio.machine(),
        info_generated = REACTOR_POWER_OUTPUT,
        groups = {
            matter = 1,
            multiblock_power_port = 1,
        },
        connect_sides = { "front" },
        paramtype = "light",
        paramtype2 = "colorfacedir",
        tiles = {
            "fissile_reactor_casing.png",
            "fissile_reactor_casing.png",
            "fissile_reactor_casing.png",
            "fissile_reactor_casing.png",
            "fissile_reactor_casing.png",
            "fissile_reactor_casing.png^reactor_powerport_overlay.png",
        },
        light_source = 7,
        action_interval = REACTOR_ACTION_INTERVAL,
        on_construct = function(pos)
            local meta = core.get_meta(pos)
            meta:set_int("count", 0)
            meta:set_int("power_generated", 0)
        end,
        action = function(pos, node, meta, supply, demand)
            local controller_pos = sbz_api.multiblocks.get_controller(pos, meta)
            local controller_node
            if controller_pos then controller_node = sbz_api.get_node_force(controller_pos) end
            if controller_pos and controller_node and (controller_node or {}).name == REACTOR_CONTROLLER then
                local power, no_retry = core.registered_nodes[controller_node.name].generate_power(
                    controller_pos,
                    core.get_meta(controller_pos)
                )
                if power > 0 then
                    meta:set_string("infotext", S("Generating @1Cj per tick, using fissile salt.", power))
                else
                    meta:set_string("infotext", S("Waiting for fissile salt."))
                end
                return power, no_retry
            end

            meta:set_string("infotext", S("Not linked"))
            return 0, true
        end,
        after_dig_node = sbz_api.multiblocks.after_dig,
        before_movenode = sbz_api.multiblocks.before_movenode,
    })
)

wrench.blacklist_item(SMELTER_CONTROLLER)
wrench.blacklist_item(SMELTER_CASING)
wrench.blacklist_item(SMELTER_POWER_PORT)
wrench.blacklist_item(SMELTER_ITEM_INPUT)
wrench.blacklist_item(SMELTER_FLUID_OUTPUT)

wrench.blacklist_item(REACTOR_CONTROLLER)
wrench.blacklist_item(REACTOR_CASING)
wrench.blacklist_item(REACTOR_CORE)
wrench.blacklist_item(REACTOR_CORE_ACTIVE)
wrench.blacklist_item(REACTOR_POWER_PORT)
wrench.blacklist_item(REACTOR_FLUID_INPUT)

do -- Fissile Salt Smelter Casing
    local amount = 9
    local TB = "sbz_chem:titanium_block"
    local HE = "sbz_resources:heating_element"
    core.register_craft({
        output = SMELTER_CASING .. " " .. tostring(amount),
        recipe = {
            { TB, TB, TB },
            { TB, HE, TB },
            { TB, TB, TB },
        },
    })
end

do -- Fissile Salt Smelter Controller
    local CC = SMELTER_CASING
    local SP = "sbz_resources:simple_processor"
    core.register_craft({
        output = SMELTER_CONTROLLER,
        recipe = {
            { CC, CC, CC },
            { CC, SP, CC },
            { CC, CC, CC },
        },
    })
end

do -- Fissile Salt Smelter Power Port
    local CC = SMELTER_CASING
    local PP = "sbz_power:power_pipe"
    core.register_craft({
        output = SMELTER_POWER_PORT,
        recipe = {
            { CC, CC, CC },
            { CC, PP, CC },
            { CC, CC, CC },
        },
    })
end

do -- Fissile Salt Smelter Item Input
    local CC = SMELTER_CASING
    local SR = "sbz_resources:storinator_bronze"
    core.register_craft({
        output = SMELTER_ITEM_INPUT,
        recipe = {
            { CC, CC, CC },
            { CC, SR, CC },
            { CC, CC, CC },
        },
    })
end

do -- Fissile Salt Smelter Fluid Output
    local CC = SMELTER_CASING
    local FT = "sbz_power:fluid_tank"
    core.register_craft({
        output = SMELTER_FLUID_OUTPUT,
        recipe = {
            { CC, CC, CC },
            { CC, FT, CC },
            { CC, CC, CC },
        },
    })
end

do -- Fissile Salt Reactor Casing
    local amount = 9
    local TB = "sbz_chem:titanium_block"
    local LB = "sbz_chem:lead_block"
    core.register_craft({
        output = REACTOR_CASING .. " " .. tostring(amount),
        recipe = {
            { TB, TB, TB },
            { TB, LB, TB },
            { TB, TB, TB },
        },
    })
end

do -- Fissile Salt Reactor Core
    local CC = REACTOR_CASING
    local TC = "sbz_chem:thorium_crystal"
    core.register_craft({
        output = REACTOR_CORE,
        recipe = {
            { CC, CC, CC },
            { CC, TC, CC },
            { CC, CC, CC },
        },
    })
end

do -- Fissile Salt Reactor Controller
    local CC = REACTOR_CASING
    local SP = "sbz_resources:simple_processor"
    core.register_craft({
        output = REACTOR_CONTROLLER,
        recipe = {
            { CC, CC, CC },
            { CC, SP, CC },
            { CC, CC, CC },
        },
    })
end

do -- Fissile Salt Reactor Fluid Input
    local CC = REACTOR_CASING
    local FT = "sbz_power:fluid_tank"
    core.register_craft({
        output = REACTOR_FLUID_INPUT,
        recipe = {
            { CC, CC, CC },
            { CC, FT, CC },
            { CC, CC, CC },
        },
    })
end

do -- Fissile Salt Reactor Power Port
    local CC = REACTOR_CASING
    local PP = "sbz_power:power_pipe"
    core.register_craft({
        output = REACTOR_POWER_PORT,
        recipe = {
            { CC, CC, CC },
            { CC, PP, CC },
            { CC, CC, CC },
        },
    })
end
