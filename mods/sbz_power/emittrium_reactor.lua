local S = core.get_translator("sbz_power")

-- This code is garbage, avoid it if you can
-- Rewrite if you must

local POWER_GEN = 1200
local offset = vector.new(3, 3, 3)

local function try_linking(pos, meta)
    local nodes = core.find_nodes_in_area(
        vector.subtract(pos, offset),
        vector.add(pos, offset),
        { "sbz_power:reactor_core_off", "sbz_power:reactor_core_on" },
        true
    )
    local first_pos
    if nodes["sbz_power:reactor_core_off"] ~= nil then
        first_pos = nodes["sbz_power:reactor_core_off"][1]
    elseif nodes["sbz_power:reactor_core_on"] ~= nil then
        first_pos = nodes["sbz_power:reactor_core_on"][1]
    else
        meta:set_string("infotext", S("No reactor core nearby"))
        meta:set_int("linked", 0)
        return false
    end
    meta:set_string("linked_pos", vector.to_string(first_pos))
    meta:set_int("linked", 1)
    return true
end

core.register_node("sbz_power:reactor_shell", {
    description = S("Reactor Shell"),
    sounds = sbz_audio.machine(),
    info_extra = S("Used for the emittrium reactor"),
    tiles = {
        "reactor_shell.png",
        "blank.png^[invert:rgba^[multiply:#639bFF",
    },
    drawtype = "glasslike_framed",
    paramtype = "light",
    groups = { matter = 1, reactor_shell = 1, explody = 1, charged = 1 },
})

do -- Reactor Shell recipe scope
    local Reactor_Shell = "sbz_power:reactor_shell"
    local CC = "sbz_resources:compressed_core_dust"
    local RE = "sbz_resources:raw_emittrium"
    core.register_craft({
        output = Reactor_Shell,
        recipe = {
            { CC, RE, CC },
            { RE, CC, RE },
            { CC, RE, CC },
        },
    })
end

core.register_node("sbz_power:reactor_glass", {
    description = S("Reactor Glass"),
    info_extra = S("Decorative; acts like a shell"),
    tiles = {
        "reactor_shell.png",
        "blank.png",
    },
    sounds = sbz_audio.glass(),
    drawtype = "glasslike_framed",
    paramtype = "light",
    groups = { matter = 1, reactor_shell = 1, explody = 1, charged = 1 },
})

do -- Reactor Glass recipe scope
    local Reactor_Glass = "sbz_power:reactor_glass"
    local Ch = "sbz_power:simple_charged_field"
    local EG = "sbz_resources:emittrium_glass"
    local RS = "sbz_power:reactor_shell"
    core.register_craft({
        output = Reactor_Glass,
        recipe = {
            { Ch, EG, Ch },
            { EG, RS, EG },
            { Ch, EG, Ch },
        },
    })
end

local reactor_shell = "blank.png^[invert:rgba^[multiply:#639bFF^reactor_shell.png"

core.register_node("sbz_power:reactor_item_input", {
    description = S("Reactor Emittrium Input"),
    sounds = sbz_audio.machine(),
    info_extra = S("ONLY ONE can be used in an emittrium reactor, supplies emittrium to the reactor core"),
    groups = { matter = 1, reactor_shell = 1, tubedevice = 1, tubedevice_receiver = 1, explody = 1, charged = 1 },

    tiles = {
        reactor_shell,
        reactor_shell,

        reactor_shell,
        reactor_shell,

        reactor_shell,
        "reactor_item_input.png",
    },
    paramtype2 = "4dir",
    after_place_node = pipeworks.after_place,
    after_dig_node = pipeworks.after_dig,
    on_construct = function(pos)
        local inv = core.get_meta(pos):get_inventory()
        inv:set_size("main", 1)
    end,
    tube = {
        insert_object = function(pos, node, stack, direction, owner)
            if stack:get_name() ~= "sbz_resources:raw_emittrium" then return stack end
            local inv = core.get_meta(pos):get_inventory()
            return inv:add_item("main", stack)
        end,
        can_insert = function(pos, node, stack, direction, owner)
            if stack:get_name() ~= "sbz_resources:raw_emittrium" then return false end
            local inv = core.get_meta(pos):get_inventory()
            local taken = stack:peek_item(1)
            return inv:room_for_item("main", taken)
        end,
        connect_sides = { left = 1, right = 1, top = 1, bottom = 1, back = 1, front = 1 },
    },
})

do -- Reactor Emittrium Input recipe scope
    local Reactor_Emittrium_Input = "sbz_power:reactor_item_input" -- Only takes emittrium
    local BT = "pipeworks:tube_1" -- ("Basic Tube" in-game)
    local RC = "sbz_resources:retaining_circuit"
    local RS = "sbz_power:reactor_shell"
    core.register_craft({
        output = Reactor_Emittrium_Input,
        recipe = {
            { BT, RC, RS },
        },
    })
end

sbz_api.register_stateful("sbz_power:reactor_core", {
    description = S("Reactor Core"),
    sounds = sbz_audio.machine(),
    info_extra = S("Don't let it explode!"),
    tiles = {
        "reactor_core.png",
    },
    groups = { matter = 1, reactor_shell = 1, explody = 1, charged = 1 },
    after_place_node = function(pos, placer, itemstack, pointed_thing)
        core.get_meta(pos):set_string("owner", placer:get_player_name())
    end,
    on_turn_on = function(pos)
        core.get_meta(pos):set_int("tickcount", 0)
    end,
    on_turn_off = function(pos)
        core.get_meta(pos):set_int("tickcount", 0)
    end,
}, {
    light_source = 14,
})

do -- Reactor Core recipe scope
    local Reactor_Core = "sbz_power:reactor_core"
    local RS = "sbz_power:reactor_shell"
    local Ne = "sbz_meteorites:neutronium"
    core.register_craft({
        output = Reactor_Core,
        recipe = {
            { RS, RS, RS },
            { RS, Ne, RS },
            { RS, RS, RS },
        },
    })
end

local function make_infoscreen_on_formspec(meta)
    local function barchart_this_number(x, max)
        return (x / max) * 9
    end

    return string.format(
        [[
formspec_version[7]
size[12,12]

label[0.2,2.5;Coolant]
box[2.2,2;9,1;grey]
box[2.2,2;%s,1;blue]

label[0.2,3.6;Emittrium]
box[2.2,3.2;9,1;grey]
box[2.2,3.2;%s,1;cyan]
button[0.2,10.8;5,1;turn_off;Turn off the reactor]
button[6.8,10.8;5,1;relink;Re-Link]
tooltip[relink;Use if 2 infoscreens are linked to the same reactor core]
]],
        barchart_this_number(meta:get_int("water_level"), 100),
        barchart_this_number(meta:get_int("emittrium_level"), 256)
    )
end

local function make_infoscreen_off_formspec(meta)
    local err = meta:get_string("err")
    if err ~= "" then err = "label[0.2,2.5;Error: " .. err .. "]" end
    local size = 3
    if err == "" then size = 2 end
    return string.format(
        [[
    formspec_version[7]
    size[6,%s]
    button[0,0;6,2;turn_on;Turn on the reactor]
    %s
]],
        size,
        err
    )
end

core.register_node("sbz_power:reactor_infoscreen", {
    description = S("Reactor Infoscreen"),
    sounds = sbz_audio.machine(),
    paramtype2 = "4dir",
    tiles = {
        reactor_shell,
        reactor_shell,

        reactor_shell,
        reactor_shell,

        reactor_shell,
        "reactor_infoscreen.png",
    },
    groups = { matter = 1, reactor_shell = 1, explody = 1, charged = 1 },
    on_rightclick = function(pos)
        local meta = core.get_meta(pos)
        if meta:get_int("linked") == 0 then
            if not try_linking(pos, meta) then
                meta:set_string("formspec", "")
                return
            end
        end

        local linked_pos = vector.from_string(meta:get_string("linked_pos"))
        if linked_pos == nil then
            meta:set_int("linked", 0)
            return
        end
        local linked_name = sbz_api.get_node_force(linked_pos)
        if linked_name == nil then
            if not try_linking(pos, meta) then
                meta:set_string("infotext", S("No reactor nearby"))
                meta:set_int("linked", 0)
                meta:set_string("formspec", "")
                return
            end
            return
        end

        ---@diagnostic disable-next-line: cast-local-type
        linked_name = linked_name.name
        if linked_name ~= "sbz_power:reactor_core_on" and linked_name ~= "sbz_power:reactor_core_off" then
            if not try_linking(pos, meta) then
                meta:set_string("infotext", S("No reactor nearby"))
                meta:set_int("linked", 0)
                meta:set_string("formspec", "")
                return
            end
        end

        if not sbz_api.is_on(linked_pos) then
            meta:set_string("infotext", S("Linked but off"))
            meta:set_string("formspec", make_infoscreen_off_formspec(meta))
        else
            meta:set_string("infotext", "Linked")
            meta:set_string("formspec", make_infoscreen_on_formspec(meta))
        end
    end,
    on_receive_fields = function(pos, formname, fields, sender)
        local meta = core.get_meta(pos)
        if meta:get_int("linked") == 0 then
            meta:set_string("formspec", "")
            return
        end
        local linked_pos = vector.from_string(meta:get_string("linked_pos"))
        local linked_node = linked_pos and sbz_api.get_node_force(linked_pos)
        local linked_name = linked_node and linked_node.name or ""
        if
            not linked_pos
            or (linked_name ~= "sbz_power:reactor_core_on" and linked_name ~= "sbz_power:reactor_core_off")
        then
            core.log("Not linked, name " .. linked_name)
            meta:set_string("formspec", "")
            return
        end

        if fields.turn_on then
            sbz_api.turn_on(linked_pos)
            meta:set_string("infotext", S("Linked but off"))
            meta:set_string("formspec", make_infoscreen_on_formspec(meta))
        elseif fields.turn_off then
            meta:set_string("infotext", "Linked")
            sbz_api.turn_off(linked_pos)
            meta:set_string("formspec", make_infoscreen_off_formspec(meta))
        elseif fields.relink then
            try_linking(pos, meta)
            meta:set_string("formspec", "")
            meta:set_string("infotext", "")
        end
    end,
    on_reactor_update = function(pos)
        local meta = core.get_meta(pos)
        meta:set_string("formspec", make_infoscreen_on_formspec(meta))
    end,
})

do -- Reactor Infoscreen recipe scope
    local Reactor_Infoscreen = "sbz_power:reactor_infoscreen"
    local RG = "sbz_power:reactor_glass"
    local RS = "sbz_power:reactor_shell"
    local CO = "sbz_power:connector_off"
    core.register_craft({
        output = Reactor_Infoscreen,
        recipe = {
            { RG, RS, CO },
        },
    })
end

sbz_api.register_generator("sbz_power:reactor_power_port", {
    description = S("Reactor Power Port"),
    sounds = sbz_audio.machine(),
    paramtype2 = "4dir",
    tiles = {
        reactor_shell,
        reactor_shell,

        reactor_shell,
        reactor_shell,

        reactor_shell,
        "reactor_powerport.png",
    },
    info_generated = POWER_GEN,
    groups = { matter = 1, reactor_shell = 1, pipe_connects = 1, explody = 1, charged = 1 },
    connect_sides = { "front" },
    action = function(pos, node, meta, supply, demand)
        meta:set_string("infotext", "")
        local reactor_pos = vector.from_string(meta:get_string("linked_coords"))

        if reactor_pos == nil then return 0 end
        local state = sbz_api.is_on(reactor_pos)
        if state == true then
            return POWER_GEN
        else
            return 0
        end
    end,
    disallow_pipeworks = true,
})

do -- Reactor Power Port recipe scope
    local Reactor_Power_Port = "sbz_power:reactor_power_port"
    local PP = "sbz_power:power_pipe"
    local RS = "sbz_power:reactor_shell"
    local Ch = "sbz_power:simple_charged_field"
    core.register_craft({
        output = Reactor_Power_Port,
        recipe = {
            { PP, RS, Ch },
        },
    })
end

core.register_node("sbz_power:reactor_coolant_port", {
    description = S("Reactor Coolant Port"),
    sounds = sbz_audio.machine(),
    info_extra = S("Provide it water"),
    paramtype2 = "4dir",
    tiles = {
        reactor_shell,
        reactor_shell,

        reactor_shell,
        reactor_shell,

        reactor_shell,
        "reactor_coolantport.png",
    },
    groups = { matter = 1, reactor_shell = 1, fluid_pipe_connects = 1, fluid_pipe_stores = 1, explody = 1, charged = 1 },
    connect_sides = { "front" },
    on_construct = function(pos)
        core.get_meta(pos):set_string(
            "liquid_inv",
            core.serialize({
                max_count_in_each_stack = 100, -- 100 buckets
                [1] = {
                    name = "sbz_resources:water_source",
                    count = 0,
                    can_change_name = false,
                },
            })
        )
    end,
    on_liquid_inv_update = function(pos, liquid_inv) end,
})

do -- Reactor Coolant Port recipe scope
    local Reactor_Coolant_Port = "sbz_power:reactor_coolant_port"
    local FP = "sbz_power:fluid_pipe"
    local FT = "sbz_power:fluid_tank"
    local RS = "sbz_power:reactor_shell"
    core.register_craft({
        output = Reactor_Coolant_Port,
        recipe = {
            { FP, FT, RS },
        },
    })
end

local function explode(pos)
    local owner = core.get_meta(pos):get_string("owner")
    --breaking nodes
    core.sound_play({ name = "distant-explosion-47562", gain = 0.4 })
    sbz_api.explode(pos, 32, 1.5, false, owner)
    --particle effects
    core.add_particlespawner({
        time = 1,
        amount = 9000,
        pos = pos,
        radius = 1,
        drag = 0.2,
        glow = 14,
        exptime = { min = 2, max = 10 },
        size = { min = 3, max = 6 },
        texture = "reactor_explosion_particle.png",
        attract = {
            kind = "point",
            origin = pos,
            strength = { min = -20, max = 0 },
        },
        acc = { x = 0, y = -3, z = 0 }, -- gravity
        collisiondetection = true,
    })
end

sbz_api.reactor_explode = explode

local CONSUME_EMITTRIUM_EVERY_X_SEC = 30

local function core_tick(pos)
    local meta = core.get_meta(pos)
    local tickcount = meta:get_int("tickcount") or 0
    if tickcount >= CONSUME_EMITTRIUM_EVERY_X_SEC then
        tickcount = 0
        meta:set_int("tickcount", 0)
    else
        meta:set_int("tickcount", tickcount + 1)
    end
    local err = nil
    local nodes = {
        info = nil,
        power = nil,
        emittrium = nil,
        coolant = nil,
        n_shells = 0,
    }
    local iter_start_pos = vector.subtract(pos, { x = 1, y = 1, z = 1 })
    for x = iter_start_pos.x, iter_start_pos.x + 2 do
        for y = iter_start_pos.y, iter_start_pos.y + 2 do
            for z = iter_start_pos.z, iter_start_pos.z + 2 do
                local vec = vector.new(x, y, z)
                local node = sbz_api.get_node_force(vec).name
                if node == "sbz_power:reactor_power_port" then
                    if nodes.power == nil then
                        nodes.power = vec
                    else
                        err = S("You can't have more than 1 power port")
                    end
                    --                elseif node == "sbz_power:reactor_core" then
                    --                    err = "What is a core doing in your reactor shell?"
                    ---                end
                    --- -- no I think I can leave it in, people are going to make funny designs and im all for it!
                elseif node == "sbz_power:reactor_infoscreen" then
                    if nodes.info == nil then
                        nodes.info = vec
                    else
                        err = S("You can't have more than 1 infoscreen")
                    end
                elseif node == "sbz_power:reactor_item_input" then
                    if nodes.emittrium == nil then
                        nodes.emittrium = vec
                    else
                        err = S("You can't have more than 1 Emittrium Input")
                    end
                elseif node == "sbz_power:reactor_coolant_port" then
                    if nodes.coolant == nil then
                        nodes.coolant = vec
                    else
                        err = S("You can't have more than 1 coolant port")
                    end
                end
                nodes.n_shells = nodes.n_shells + core.get_item_group(node, "reactor_shell")
            end
        end
    end
    if nodes.n_shells ~= 27 then
        err = S("Not enough shells/glass")
        sbz_api.turn_off(pos)
    end

    if nodes.emittrium == nil then err = S("No emittrium input?") end
    if nodes.coolant == nil then err = S("No coolant input?") end
    if nodes.power == nil then err = S("No power input/output?") end

    if nodes.info == nil then
        core.chat_send_player(
            meta:get_string("owner"),
            S("You forgot to put up an infoscreen in this reactor (or somehow it wasn't detected)")
        )
        sbz_api.turn_off(pos)
        return
    end
    local emittrium_stack, emittrium_meta
    if nodes.emittrium then
        emittrium_meta = core.get_meta(nodes.emittrium)
        emittrium_stack = emittrium_meta:get_inventory():get_stack("main", 1)

        if tickcount == 0 then
            local new_count = emittrium_stack:get_count() - 16
            if new_count < 0 then
                err = S("Not enough emittrium")
                meta:set_int("tickcount", CONSUME_EMITTRIUM_EVERY_X_SEC) -- resets
            else
                emittrium_stack:set_count(emittrium_stack:get_count() - 16)
                emittrium_meta:get_inventory():set_stack("main", 1, emittrium_stack)
            end
        end
    end
    local info_meta = core.get_meta(nodes.info)
    info_meta:set_string("err", err or "")

    if not err then
        local power_meta = core.get_meta(nodes.power)
        power_meta:set_string("linked_coords", vector.to_string(pos))
        local water = nodes.coolant
        if not water then return end -- err is set when missing
        local water_meta = core.get_meta(water)
        local water_inv = core.deserialize(water_meta:get_string("liquid_inv")) --[[@as sbz.LiquidInv]]
        if water_inv[1].count == 0 then
            info_meta:set_string("err", S("Not enough coolant"))
            sbz_api.turn_off(pos)
            return
        end

        water_inv[1].count = math.max(water_inv[1].count - 1, 0)
        water_meta:set_string("liquid_inv", core.serialize(water_inv))

        info_meta:set_int("water_level", water_inv[1].count)
        info_meta:set_int("emittrium_level", emittrium_stack:get_count())
        core.registered_nodes["sbz_power:reactor_infoscreen"].on_reactor_update(nodes.info)
        unlock_achievement(meta:get_string("owner"), "qid_building_the_emittrium_reactor_and_turning_it_on")
    else
        sbz_api.turn_off(pos)
    end
end

core.register_abm({
    nodenames = { "sbz_power:reactor_core_on" },
    action = core_tick,
    interval = 1,
    chance = 1,
})

mesecon.register_on_mvps_move(function(moved_nodes)
    for i = 1, #moved_nodes do
        local moved_node = moved_nodes[i]
        if moved_node.node.name == "sbz_power:reactor_power_port" then
            local meta = core.get_meta(moved_node.pos)
            local linked_coords = vector.from_string(meta:get_string("linked_coords"))
            if linked_coords then
                linked_coords = (linked_coords - vector.copy(moved_node.oldpos)) + vector.copy(moved_node.pos)
                meta:set_string("linked_coords", vector.to_string(linked_coords))
            end
        elseif moved_node.node.name == "sbz_power:reactor_infoscreen" then
            local meta = core.get_meta(moved_node.pos)
            local linked_coords = vector.from_string(meta:get_string("linked_pos"))
            if linked_coords then
                linked_coords = (linked_coords - vector.copy(moved_node.oldpos)) + vector.copy(moved_node.pos)
                meta:set_string("linked_pos", vector.to_string(linked_coords))
            end
        end
    end
end)
