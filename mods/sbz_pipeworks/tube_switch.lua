-- Tube Switch
-- A connector-shaped basic tube: punch it to cut or restore the flow of items
-- through it. Placed wallmounted, like the Instatube Switch.
--
--   ON  = behaves like a Basic Tube (group "tube", tubelike, same priority),
--         so items pass through and instatubes can inject into it.
--   OFF = still a tube device (so neighbouring tubes stay visually attached)
--         but accepts nothing. Items in front of it bounce back like at any
--         other dead end, and an item caught inside when it is switched off
--         is turned around instead of leaking out the other sides.

local S = core.get_translator("sbz_pipeworks")

local ON = "pipeworks:tube_switch_on"
local OFF = "pipeworks:tube_switch_off"

-- instatube networks cache the nodes around them, so they need to be told
-- when a switch flips (sbz_instatube loads after this mod, so reach it lazily)
local function reset_instatube_nets(pos)
    local api = sbz_api and sbz_api.instatube
    if api and api.remove_all_nets_around then api.remove_all_nets_around(pos) end
end

local function toggle(pos, node, puncher, new_name)
    local pname = puncher and puncher:get_player_name() or ""
    if core.is_protected(pos, pname) then
        core.record_protection_violation(pos, pname)
        return
    end
    node.name = new_name -- param2 kept, so rotation survives
    core.swap_node(pos, node)
    reset_instatube_nets(pos)
    pipeworks.scan_for_tube_objects(pos)
    core.sound_play(
        { name = "foley_switch_toggle", pitch = (new_name == ON) and 1.0 or 0.7 },
        { pos = pos },
        true
    )
end

local node_box = {
    type = "fixed",
    fixed = { { -0.25, -0.5, -0.25, 0.25, 0.5, 0.25 } },
}

local all_sides = { front = 1, back = 1, left = 1, right = 1, top = 1, bottom = 1 }

core.register_node(ON, {
    description = S("Tube Switch"),
    info_extra = {
        S("Punch to disable. Acts as a normal tube while on."),
        S("Priority while on is the same as a normal tube."),
    },
    sounds = sbz_audio.matter(),
    drawtype = "nodebox",
    paramtype = "light",
    paramtype2 = "wallmounted",
    sunlight_propagates = true,
    node_box = node_box,
    tiles = {
        "pipeworks_switch_end.png",
        "pipeworks_switch_end.png",
        "pipeworks_switch_on.png",
        "pipeworks_switch_on.png",
        "pipeworks_switch_on.png",
        "pipeworks_switch_on.png",
    },
    use_texture_alpha = "clip",
    is_ground_content = false,
    groups = {
        matter = 2,
        snappy = 3,
        tube = 1,
        tubedevice = 1,
        dig_generic = 4,
        axey = 1,
        handy = 1,
        pickaxey = 1,
        not_in_creative_inventory = 1,
    },
    drop = OFF,
    tubelike = 1, -- instatubes inject into this as a real tube
    tube = {
        connect_sides = all_sides,
        priority = 50,
    },
    on_punch = function(pos, node, puncher) toggle(pos, node, puncher, OFF) end,
    on_rightclick = function(pos, node, puncher) toggle(pos, node, puncher, OFF) end,
    after_place_node = pipeworks.after_place,
    after_dig_node = pipeworks.after_dig,
})

core.register_node(OFF, {
    description = S("Tube Switch"),
    info_extra = {
        S("Punch to enable. Blocks items while off."),
        S("Priority while on is the same as a normal tube."),
    },
    sounds = sbz_audio.matter(),
    drawtype = "nodebox",
    paramtype = "light",
    paramtype2 = "wallmounted",
    sunlight_propagates = true,
    node_box = node_box,
    tiles = {
        "pipeworks_switch_end.png",
        "pipeworks_switch_end.png",
        "pipeworks_switch_off.png",
        "pipeworks_switch_off.png",
        "pipeworks_switch_off.png",
        "pipeworks_switch_off.png",
    },
    use_texture_alpha = "clip",
    is_ground_content = false,
    groups = {
        matter = 2,
        snappy = 3,
        dig_generic = 4,
        axey = 1,
        handy = 1,
        pickaxey = 1,
        -- tubedevice keeps neighbouring tubes drawn as attached. As a receiver
        -- that refuses everything it also turns back any item caught inside.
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
    after_place_node = pipeworks.after_place,
    after_dig_node = pipeworks.after_dig,
})

do -- Tube Switch recipe scope
    core.register_craft({
        output = OFF,
        type = "shapeless",
        recipe = { "pipeworks:tube_1", "sbz_resources:emittrium_circuit" },
    })
end
