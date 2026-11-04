--
-- Per-antimatter-generator, per-player sound tracking.
--
-- active_generators: set of position hashes for generators currently running.
-- was_active: tracks previous state per generator to detect genuine transitions.
-- sounds: map of (pos_key .. "_" .. player_name) -> sound handle.
-- fading_out: map of (pos_key .. "_" .. player_name) -> sound handle currently
--             fading out, pending cleanup on the next cycle.
--
local S = core.get_translator("sbz_power")
local active_generators = {}
local was_active = {}
local sounds = {}
local fading_out = {}

local formspec =
    -- stylua: ignore
    [[
formspec_version[7]
size[8.2,9]
style_type[list;spacing=.2;size=.8]

item_image[1.4,1.9;1,1;sbz_resources:matter_dust]
list[context;input;1.5,2;1,1;0]

item_image[5.7,1.9;1,1;sbz_resources:antimatter_dust]
list[context;input;5.8,2;1,1;1]

list[current_player;main;0.2,5;8,4;]

listring[context;input]
listring[current_player;main]
]]

local HEAR_RADIUS = 16 -- nodes, true sphere
local CYCLE = 1 -- seconds between per-player distance checks

local function sound_key(pos_key, player_name)
    return pos_key .. "_" .. player_name
end

local function set_generator_active(pos, is_active)
    local key = core.hash_node_position(pos)

    -- Only act on genuine state transitions.
    if was_active[key] == is_active then return end
    was_active[key] = is_active

    if is_active then
        core.log("verbose", "[amgen] generator became active at " .. core.pos_to_string(pos))
        active_generators[key] = pos
    else
        -- Fade out sound for all players currently hearing this generator.
        for _, player in ipairs(core.get_connected_players()) do
            local player_name = player:get_player_name()
            local sk = sound_key(key, player_name)
            if sounds[sk] then
                core.log("verbose", "[amgen] fading out sound for " .. player_name .. " at " .. core.pos_to_string(pos))
                core.sound_fade(sounds[sk], 1.2, 0.0)
                fading_out[sk] = sounds[sk]
                sounds[sk] = nil
            end
        end
        core.log("verbose", "[amgen] generator became inactive at " .. core.pos_to_string(pos))
        active_generators[key] = nil
    end
end

local function cleanup_generator(pos)
    local key = core.hash_node_position(pos)
    was_active[key] = nil
    set_generator_active(pos, false)
end

-- Update sounds for a single player across all active generators.
local function update_player_sound(player)
    local player_name = player:get_player_name()
    local ppos = player:get_pos()

    for key, gpos in pairs(active_generators) do
        local sk = sound_key(key, player_name)
        local in_range = vector.distance(ppos, gpos) <= HEAR_RADIUS

        -- Clean up any completed fade-out from the previous cycle.
        if fading_out[sk] then
            core.log(
                "verbose",
                "[amgen] stopping completed fade-out for " .. player_name .. " at " .. core.pos_to_string(gpos)
            )
            core.sound_stop(fading_out[sk])
            fading_out[sk] = nil
        end

        if sounds[sk] then
            -- Sound already playing: fade out if player has left range.
            if not in_range then
                core.log(
                    "verbose",
                    "[amgen] "
                        .. player_name
                        .. " left range of generator at "
                        .. core.pos_to_string(gpos)
                        .. ", fading out"
                )
                core.sound_fade(sounds[sk], 1.2, 0.0)
                fading_out[sk] = sounds[sk]
                sounds[sk] = nil
            end
        elseif in_range then
            -- Player has entered range: start sound with fade-in.
            core.log(
                "verbose",
                "[amgen] "
                    .. player_name
                    .. " entered range of generator at "
                    .. core.pos_to_string(gpos)
                    .. ", starting sound"
            )
            local handle = core.sound_play({ name = "sbz_amgen_loop", gain = 1.0, fade = 0.5 }, {
                pos = gpos,
                to_player = player_name,
                max_hear_distance = HEAR_RADIUS,
                loop = true,
            })
            if handle then
                sounds[sk] = handle
            else
                core.log(
                    "warning",
                    "[amgen] sound_play returned nil for " .. player_name .. " at " .. core.pos_to_string(gpos)
                )
            end
        end
    end
end

-- Globalstep cycle.
local timer = 0
core.register_globalstep(function(dtime)
    timer = timer + dtime
    if timer < CYCLE then return end
    timer = 0
    for _, player in ipairs(core.get_connected_players()) do
        update_player_sound(player)
    end
end)

-- Stop and clean up all sounds for a player when they leave.
core.register_on_leaveplayer(function(player)
    local player_name = player:get_player_name()
    core.log("verbose", "[amgen] player " .. player_name .. " left, cleaning up sounds")
    for key, _ in pairs(active_generators) do
        local sk = sound_key(key, player_name)
        if sounds[sk] then
            core.sound_stop(sounds[sk])
            sounds[sk] = nil
        end
        if fading_out[sk] then
            core.sound_stop(fading_out[sk])
            fading_out[sk] = nil
        end
    end
end)

sbz_api.register_stateful_generator("sbz_power:antimatter_generator", {
    description = S("Antimatter Generator"),
    info_extra = {
        S("Generates 600 power"),
        S("Needs 1 antimatter/s and 1 matter/s"),
    },
    groups = { matter = 1, pipe_connects = 1, disallow_pipeworks = 1, tubedevice = 1, tubedevice_receiver = 1 },
    tiles = {
        "antimatter_gen_top.png",
        "antimatter_gen_top.png",
        "antimatter_gen_side.png",
    },
    sounds = sbz_audio.machine(),
    input_inv = "input",
    output_inv = "input",
    on_construct = function(pos)
        local meta = core.get_meta(pos)
        local inv = meta:get_inventory()

        inv:set_size("input", 2)

        meta:set_string("formspec", formspec)
    end,
    on_destruct = function(pos)
        core.log("verbose", "[amgen] inactive node destroyed at " .. core.pos_to_string(pos) .. ", ensuring cleanup")
        cleanup_generator(pos)
    end,

    autostate = true,
    action = function(pos, node, meta, supply, demand)
        local inv = meta:get_inventory()

        -- Get the actual item stacks from the unified 'input' list
        local matter_stack = inv:get_stack("input", 1)
        local anti_stack = inv:get_stack("input", 2)

        -- Check if both slots contain at least 1 of the required dusts
        if
            matter_stack:get_name() == "sbz_resources:matter_dust"
            and matter_stack:get_count() >= 1
            and anti_stack:get_name() == "sbz_resources:antimatter_dust"
            and anti_stack:get_count() >= 1
        then
            -- Consuming the items: Take 1 from each stack
            matter_stack:take_item(1)
            anti_stack:take_item(1)

            -- Write the modified stacks back to the inventory
            inv:set_stack("input", 1, matter_stack)
            inv:set_stack("input", 2, anti_stack)

            meta:set_string("infotext", "Running")
            set_generator_active(pos, true)

            local def = {
                amount = 25,
                time = 1,
                glow = 14,
                size = 3,
                pos = pos,
                vel = { min = -vector.new(5, 5, 5), max = vector.new(5, 5, 5) },
                exptime = 3,
            }
            def.texture = "antimatter_dust.png"
            core.add_particlespawner(def)

            def.texture = "matter_dust.png"
            core.add_particlespawner(def)
            return 600
        end

        meta:set_string("infotext", S("Can't react"))
        set_generator_active(pos, false)
        return 0 -- REJECT everything else
    end,

    allow_metadata_inventory_put = function(pos, listname, index, stack, player)
        if listname == "input" then
            local name = stack:get_name()
            if index == 1 then -- Matter
                return (name == "sbz_resources:matter_dust") and stack:get_count() or 0
            elseif index == 2 then -- Antimatter
                return (name == "sbz_resources:antimatter_dust") and stack:get_count() or 0
            end
        end
        return 0 -- REJECT everything else
    end,

    allow_metadata_inventory_move = function(pos, from_list, from_index, to_list, to_index, count, player)
        if to_list == "input" then
            local inv = core.get_meta(pos):get_inventory()
            local stack = inv:get_stack(from_list, from_index)
            local name = stack:get_name()
            if to_index == 1 then
                return (name == "sbz_resources:matter_dust") and count or 0
            elseif to_index == 2 then
                return (name == "sbz_resources:antimatter_dust") and count or 0
            end
        end
        return 0
    end,
    tube = {
        input_inventory = "input",
        connect_sides = { left = 1, right = 1, back = 1, front = 1, top = 1, bottom = 1 },
        insert_object = function(pos, node, stack, direction)
            local inv = core.get_meta(pos):get_inventory()
            local stackname = stack:get_name()

            if stackname == "sbz_resources:matter_dust" then
                -- Target slot 1 specifically so matter doesn't bleed into slot 2
                local s = inv:get_stack("input", 1)
                local leftover = s:add_item(stack)
                inv:set_stack("input", 1, s)
                return leftover
            elseif stackname == "sbz_resources:antimatter_dust" then
                -- Target slot 2 specifically so antimatter doesn't bleed into slot 1
                local s = inv:get_stack("input", 2)
                local leftover = s:add_item(stack)
                inv:set_stack("input", 2, s)
                return leftover
            end
            return stack
        end,
        can_insert = function(pos, node, stack, direction)
            local name = stack:get_name()
            local inv = core.get_meta(pos):get_inventory()

            if name == "sbz_resources:matter_dust" then
                return inv:room_for_item("input", ItemStack("sbz_resources:matter_dust"))
            elseif name == "sbz_resources:antimatter_dust" then
                return inv:room_for_item("input", ItemStack("sbz_resources:antimatter_dust"))
            end
            return false
        end,
    },
}, {
    tiles = {
        "antimatter_gen_top.png",
        "antimatter_gen_top.png",
        {
            name = "antimatter_gen_side_on.png",
            animation = { type = "vertical_frames", aspect_w = 16, aspect_h = 16, length = 1.0 },
        },
    },
    light_source = 14,
    on_destruct = function(pos)
        core.log("verbose", "[amgen] active node destroyed at " .. core.pos_to_string(pos) .. ", cleaning up sounds")
        cleanup_generator(pos)
    end,
})

core.register_lbm({
    label = "Migrate antimatter generator to single-input listring style",
    name = "sbz_power:antimatter_generator_upgrade_v2",
    nodenames = { "sbz_power:antimatter_generator_off", "sbz_power:antimatter_generator_on" },
    action = function(pos, node)
        local meta = core.get_meta(pos)
        local inv = meta:get_inventory()

        -- Grab items from old lists if they exist
        local old_matter = inv:get_stack("matter", 1)
        local old_anti = inv:get_stack("antimatter", 1)

        -- Resize to remove old lists and create new 'input' list
        inv:set_size("matter", 0)
        inv:set_size("antimatter", 0)
        inv:set_size("input", 2)

        -- Put items back into the new slots
        inv:set_stack("input", 1, old_matter)
        inv:set_stack("input", 2, old_anti)

        -- Update the formspec to the one with the listring
        meta:set_string("formspec", formspec)
    end,
})

do -- Antimatter Generator recipe scope
    local Antimatter_Generator = "sbz_power:antimatter_generator"
    local RM = "sbz_resources:reinforced_matter"
    local MD = "sbz_resources:matter_dust"
    local Ne = "sbz_meteorites:neutronium"
    local AD = "sbz_resources:antimatter_dust"
    core.register_craft({
        output = Antimatter_Generator,
        recipe = {
            { RM, RM, RM },
            { MD, Ne, AD },
            { RM, RM, RM },
        },
    })
end
