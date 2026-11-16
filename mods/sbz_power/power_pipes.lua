local S = core.get_translator("sbz_power")

local function wire(len, stretch_to)
    local full = 0.5
    local base_box = { -len, -len, -len, len, len, len }
    if stretch_to == "top" then
        base_box[5] = full
    elseif stretch_to == "bottom" then
        base_box[2] = -full
    elseif stretch_to == "front" then
        base_box[3] = -full
    elseif stretch_to == "back" then
        base_box[6] = full
    elseif stretch_to == "right" then
        base_box[4] = full
    elseif stretch_to == "left" then
        base_box[1] = -full
    end
    return base_box
end

local wire_size = 1 / 8

core.register_node(
    "sbz_power:power_pipe",
    unifieddyes.def({
        description = S("Emittrium Power Cable"),
        sounds = sbz_audio.matter(),
        connects_to = { "group:pipe_connects" },
        connect_sides = { "top", "bottom", "front", "left", "back", "right" },

        tiles = { "power_pipe.png" },

        drawtype = "nodebox",
        light_source = 3,
        paramtype = "light",
        paramtype2 = "color",
        sunlight_propagates = true,

        groups = { matter = 1, cracky = 3, pipe_connects = 1, pipe_conducts = 1, explody = 100 },

        node_box = {
            type = "connected",
            disconnected = wire(wire_size),
            connect_top = wire(wire_size, "top"),
            connect_bottom = wire(wire_size, "bottom"),
            connect_front = wire(wire_size, "front"),
            connect_back = wire(wire_size, "back"),
            connect_left = wire(wire_size, "left"),
            connect_right = wire(wire_size, "right"),
        },
        use_texture_alpha = "clip",
    })
)

core.register_alias("sbz_power:power_cable", "sbz_power:power_pipe") -- old!

do -- Emittrium Power Cable recipe scope
    local Power_Cable = "sbz_power:power_pipe"
    local RE = "sbz_resources:raw_emittrium"
    local MP = "sbz_resources:matter_plate"
    core.register_craft({
        type = "shapeless",
        output = Power_Cable,
        recipe = { RE, MP },
    })
end

core.register_node("sbz_power:airtight_power_cable", {
    description = S("Airtight Emittrium Power Cable"),
    connects_to = { "group:pipe_connects" },
    connect_sides = { "top", "bottom", "front", "left", "back", "right" },

    tiles = { "airtight_power_cable.png" },
    sounds = sbz_audio.glass(),
    drawtype = "mesh",
    mesh = "voxelmodel.obj",
    light_source = 3,
    paramtype = "light",
    paramtype2 = "wallmounted",
    sunlight_propagates = true,

    groups = { matter = 1, cracky = 3, pipe_connects = 1, pipe_conducts = 1, explody = 100 },

    use_texture_alpha = "clip",
})

do -- Airtight Power Cable recipe scope
    local Airtight_Power_Cable = "sbz_power:airtight_power_cable"
    local PC = "sbz_power:power_pipe" -- ("Emittrium Power Cable" in-game)
    local EG = "sbz_resources:emittrium_glass"
    core.register_craft({
        output = Airtight_Power_Cable,
        type = "shapeless",
        recipe = { PC, EG },
    })
end

core.register_node("sbz_power:reinf_power_pipe", {
    description = S("Reinforced Emittrium Power Cable"),
    connects_to = { "group:pipe_connects" },
    connect_sides = { "top", "bottom", "front", "left", "back", "right" },

    tiles = { "rein_power_pipe.png" },
    drawtype = "nodebox",
    light_source = 3,
    paramtype = "light",
    sunlight_propagates = true,

    groups = { matter = 1, cracky = 3, pipe_connects = 1, pipe_conducts = 1 },

    node_box = {
        type = "connected",
        disconnected = wire(wire_size),
        connect_top = wire(wire_size, "top"),
        connect_bottom = wire(wire_size, "bottom"),
        connect_front = wire(wire_size, "front"),
        connect_back = wire(wire_size, "back"),
        connect_left = wire(wire_size, "left"),
        connect_right = wire(wire_size, "right"),
    },
    use_texture_alpha = "clip",
})

do -- Reinforced Emittrium Power Cable recipe scope
    local Reinforced_Power_Cable = "sbz_power:reinf_power_pipe"
    local Power_Cable = "sbz_power:power_pipe"
    local MP = "sbz_resources:matter_plate"
    local RP = "sbz_resources:reinforcement_paste"
    core.register_craft({
        type = "shapeless",
        output = Reinforced_Power_Cable,
        recipe = { Power_Cable, MP, RP },
    })
end

core.register_node("sbz_power:reinf_airtight_power_cable", {
    description = S("Reinforced Airtight Emittrium Power Cable"),
    connects_to = { "group:pipe_connects" },
    connect_sides = { "top", "bottom", "front", "left", "back", "right" },

    tiles = { "rein_airtight_power_cable.png" },

    drawtype = "mesh",
    mesh = "voxelmodel.obj",
    light_source = 3,
    paramtype = "light",
    paramtype2 = "wallmounted",
    sunlight_propagates = true,

    groups = { matter = 1, cracky = 3, pipe_connects = 1, pipe_conducts = 1 },

    use_texture_alpha = "clip",
})

do -- Airtight Power Cable recipe scope
    local Reinforced_Airtight_Power_Cable = "sbz_power:reinf_airtight_power_cable"
    local PC = "sbz_power:reinf_power_pipe" -- ("Reinforced Emittrium Power Cable" in-game)
    local EG = "sbz_resources:emittrium_glass"
    core.register_craft({
        output = Reinforced_Airtight_Power_Cable,
        type = "shapeless",
        recipe = { PC, EG },
    })
end

--resize to tubes size for power tube
local wire_size = 3 / 16

pipeworks.register_tube("sbz_power:power_tube", {
    description = "Power Tube",
    plain = { { name = "power_tube_plain.png", backface_culling = pipeworks.tube_backface_culling, color = "white" } },
    noctr = { { name = "power_tube_noctr.png", backface_culling = pipeworks.tube_backface_culling, color = "white" } },
    node_def = {
        connects_to = { "group:pipe_connects", "group:tube", "group:tubedevice" },
        connect_sides = { "top", "bottom", "front", "left", "back", "right" },

        light_source = 7,
        paramtype = "light",
        sunlight_propagates = true,

        groups = { matter = 1, cracky = 3, pipe_connects = 1, pipe_conducts = 1 },

        node_box = {
            type = "connected",
            disconnected = wire(wire_size),
            connect_top = wire(wire_size, "top"),
            connect_bottom = wire(wire_size, "bottom"),
            connect_front = wire(wire_size, "front"),
            connect_back = wire(wire_size, "back"),
            connect_left = wire(wire_size, "left"),
            connect_right = wire(wire_size, "right"),
        },

        tube = {
            priority = 50,
        },
    },
})

do -- Power Tube recipe scope
    local Power_Tube = "sbz_power:power_tube_1"
    local AI = "sbz_chem:aluminum_ingot"
    local RPC = "sbz_power:reinf_power_pipe"
    local CI = "sbz_chem:copper_ingot"
    local EC = "sbz_resources:emittrium_circuit"
    core.register_craft({
        output = Power_Tube,
        recipe = {
            { AI, CI, AI },
            { RPC, "", RPC },
            { AI, EC, AI },
        },
    })
end

--mekinism like pipe
local battery_capacity = 500
pipeworks.register_tube("sbz_power:power_battery_tube", {
    description = "Power Battery Tube",
    plain = { { name = "power_tube_plain.png", backface_culling = pipeworks.tube_backface_culling, color = "green" } },
    noctr = { { name = "power_tube_noctr.png", backface_culling = pipeworks.tube_backface_culling, color = "green" } },
    node_def = {
        connects_to = { "group:pipe_connects", "group:tube", "group:tubedevice" },
        connect_sides = { "top", "bottom", "front", "left", "back", "right" },

        light_source = 7,
        paramtype = "light",
        sunlight_propagates = true,

        groups = { matter = 1, cracky = 3, pipe_connects = 1, pipe_conducts = 1, sbz_battery = 1, sbz_machine = 1 },
        battery_max = battery_capacity,

        node_box = {
            type = "connected",
            disconnected = wire(wire_size),
            connect_top = wire(wire_size, "top"),
            connect_bottom = wire(wire_size, "bottom"),
            connect_front = wire(wire_size, "front"),
            connect_back = wire(wire_size, "back"),
            connect_left = wire(wire_size, "left"),
            connect_right = wire(wire_size, "right"),
        },

        on_rightclick = function(pos, node, clicker, stack, pointed)
            local meta = core.get_meta(pos)
            local power = meta:get_int("power")
            local max_power = battery_capacity
            core.show_formspec(
                clicker:get_player_name(),
                "sbz_power:battery_fs",
                sbz_api.battery_fs(sbz_power.round_power(power), sbz_power.round_power(max_power))
            )
            meta:set_string("infotext", string.format(S("Battery: %s power"), sbz_api.format_power(power, max_power)))
        end,

        action = function(pos, node, meta, supply, demand)
            local current_power = meta:get_int("power")
            meta:set_string(
                "infotext",
                string.format(S("Battery: %s power"), sbz_api.format_power(current_power, battery_capacity))
            )
        end,

        tube = {
            priority = 50,
        },
    },
})

do -- Power Battery Tube recipe scope
    local Power_Battery_Tube = "sbz_power:power_battery_tube_1"
    local AI = "sbz_chem:aluminum_ingot"
    local RPC = "sbz_power:reinf_power_pipe"
    local TI = "sbz_chem:titanium_ingot"
    local BB = "sbz_power:battery"
    local PC = "sbz_resources:phlogiston_circuit"
    core.register_craft({
        output = Power_Battery_Tube,
        recipe = {
            { AI, TI, AI },
            { RPC, BB, RPC },
            { AI, PC, AI },
        },
    })
end
