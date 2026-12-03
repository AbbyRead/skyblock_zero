-- Instatube Switch
-- A connector-shaped instatube: punch it to cut or restore the instatube
-- network running through it. Placed wallmounted like a connector.
--
--   ON  = a normal instatube device (in the "instatube" group, items flow)
--   OFF = still a tube device (so neighbouring tubes stay visually attached)
--         but not in the "instatube" group, so network scans dead-end here
--         and it accepts nothing.

local S = core.get_translator("sbz_instatube")

local ON = "sbz_instatube:switch_on"
local OFF = "sbz_instatube:switch_off"

-- the nodes keep a cached view of the network around them, so drop it whenever the switch changes
local function reset_nets(pos) sbz_api.instatube.remove_all_nets_around(pos) end

local function after_change(pos)
    reset_nets(pos)
    pipeworks.after_place(pos)
end

local function toggle(pos, node, puncher, new_name)
    local pname = puncher and puncher:get_player_name() or ""
    if core.is_protected(pos, pname) then
        core.record_protection_violation(pos, pname)
        return
    end
    node.name = new_name -- param2 kept, so rotation survives
    core.swap_node(pos, node)
    after_change(pos) -- stale networks around here rebuild on the next item
    core.sound_play(
        { name = "foley_switch_toggle", pitch = (new_name == ON) and 1.0 or 0.7 },
        { pos = pos },
        true
    )
end

-- same rod as the sbz_power connector
local node_box = {
    type = "fixed",
    fixed = { { -0.25, -0.5, -0.25, 0.25, 0.5, 0.25 } },
}

local all_sides = { front = 1, back = 1, left = 1, right = 1, top = 1, bottom = 1 }

core.register_node(ON, {
    description = S("Instatube Switch"),
    info_extra = {
        S("Punch to disable. Acts as a normal instatube while on."),
        S("Priority while on is the same as a normal instatube."),
    },
    sounds = sbz_audio.matter(),
    drawtype = "nodebox",
    paramtype = "light",
    paramtype2 = "wallmounted",
    sunlight_propagates = true,
    light_source = 5,
    node_box = node_box,
    tiles = {
        "instatube_switch_end.png",
        "instatube_switch_end.png",
        "instatube_switch_on.png",
        "instatube_switch_on.png",
        "instatube_switch_on.png",
        "instatube_switch_on.png",
    },
    use_texture_alpha = "clip",
    groups = {
        matter = 1,
        cracky = 3,
        instatube = 1,
        tubedevice = 1,
        tubedevice_receiver = 1,
        not_in_creative_inventory = 1,
    },
    drop = OFF,
    tube = {
        connect_sides = all_sides,
        insert_object = function(...) return sbz_api.instatube.insert_object(...) end,
        can_insert = function(...) return sbz_api.instatube.can_insert(...) end,
        priority = 75,
    },
    on_punch = function(pos, node, puncher) toggle(pos, node, puncher, OFF) end,
    on_rightclick = function(pos, node, puncher) toggle(pos, node, puncher, OFF) end,
    after_place_node = after_change,
    after_dig_node = after_change,
})

core.register_node(OFF, {
    description = S("Instatube Switch"),
    info_extra = {
        S("Punch to enable. Cuts the instatube network while off."),
        S("Priority while on is the same as a normal instatube."),
    },
    sounds = sbz_audio.matter(),
    drawtype = "nodebox",
    paramtype = "light",
    paramtype2 = "wallmounted",
    sunlight_propagates = true,
    light_source = 3,
    node_box = node_box,
    tiles = {
        "instatube_switch_end.png",
        "instatube_switch_end.png",
        "instatube_switch_off.png",
        "instatube_switch_off.png",
        "instatube_switch_off.png",
        "instatube_switch_off.png",
    }, 
    use_texture_alpha = "clip",
    groups = {
        matter = 1,
        cracky = 3,
        -- tubedevice keeps neighbouring tubes drawn as attached; without the
        -- instatube group the scan treats this as a dead-end that takes nothing
        tubedevice = 1,
        tubedevice_receiver = 1,
    },
    tube = {
        connect_sides = all_sides,
        can_insert = function() return false end,
        insert_object = function(pos, node, stack) return stack end,
    },
    on_punch = function(pos, node, puncher) toggle(pos, node, puncher, ON) end,
    on_rightclick = function(pos, node, puncher) toggle(pos, node, puncher, ON) end,
    after_place_node = after_change,
    after_dig_node = after_change,
})

do -- Instatube Switch recipe scope
    core.register_craft({
        output = OFF,
        type = "shapeless",
        recipe = { "sbz_instatube:instant_tube", "sbz_resources:emittrium_circuit" },
    })
end
