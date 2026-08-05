local S = core.get_translator("sbz_planets")

--[[
dead planets:
    Crust:
       - Red Sand - sbz_resources:red_sand - also nofall ver
       - Dark Sand - sbz_resources:dark_sand - also nofall ver
       - Black Sand - sbz_resources:black_sand - also nofall ver
       - Gravel - sbz_resources:gravel
       - Sand - sbz_resources:sand - also nofall ver
       - Marble - yup
       - Basalt - yup
       - Red Stone - yup
       - Granite - yup
       - Gravel - yup

       - Shape noise
       - Mountains - it's okay to use 3D noise for 2D things...
       - 1/10 chance of having rings
    Core:
       - Liquid Iron (flowing)
       - Liquid Nickel (flowing)
       - Dead Corium (not flowing..)
         - you can extract the dead orb with this, also other radioactive materials

Where liquid chemicals would be registered in sbz_chem
]]

-- sands
local function make_nofall(name)
    local new_name = "sbz_planets:" .. name:sub(name.find(name, ":") + 1, -1) .. "_nofall"
    local def = table.copy(core.registered_nodes[name])
    def.groups.falling_node = 0
    def.groups.not_in_creative_inventory = 1
    def.drop = name
    def.on_dig = core.on_dig
    core.register_node(new_name, def)
end

make_nofall("sbz_resources:sand")
make_nofall("sbz_resources:red_sand")
make_nofall("sbz_resources:gravel")
make_nofall("sbz_resources:dark_sand")
make_nofall("sbz_resources:black_sand")
make_nofall("sbz_resources:white_sand")

core.register_node(
    "sbz_planets:marble",
    unifieddyes.def({
        description = S("Marble"),
        tiles = { { name = "marble.png", scale = 2, align_style = "world" } },
        groups = { matter = 1, charged = 1, explody = 10 },
        sounds = sbz_audio.matter(),
    })
)

sbz_sub_blocks.register("sbz_planets:marble")

core.register_node("sbz_planets:basalt", {
    description = S("Basalt"),
    tiles = { { name = "basalt.png" } },
    groups = { matter = 1, charged = 1, explody = 10 },
    sounds = sbz_audio.matter(),
})
sbz_sub_blocks.register("sbz_planets:basalt")

core.register_node("sbz_planets:red_stone", {
    description = S("Red Stone"),
    tiles = { { name = "red_stone.png" } },
    groups = { matter = 1, charged = 1, explody = 10 },
    sounds = sbz_audio.matter(),
})
sbz_sub_blocks.register("sbz_planets:red_stone")

core.register_node("sbz_planets:thorium_ore", {
    description = S("Thorium Ore"),
    tiles = { { name = "thorium_ore.png" } },
    groups = { matter = 1, charged = 1, explody = 10, silktouch = 1, level = 2, ore = 1, radioactive = 1 },
    sounds = sbz_audio.matter(),
    drop = "sbz_chem:thorium_powder",
})
core.register_ore({
    ore_type = "scatter",
    ore = "sbz_planets:thorium_ore",
    wherein = "sbz_planets:red_stone",
    clust_scarcity = 12 ^ 3,
    clust_num_ores = 8,
    clust_size = 3,
    y_min = 2000,
})
core.register_node("sbz_planets:blue_stone", {
    description = S("Blue Stone"),
    tiles = { { name = "stone.png^[colorize:blue:128" } },
    groups = { matter = 1, charged = 1, explody = 10 },
    sounds = sbz_audio.matter(),
})

core.register_node("sbz_planets:uranium_ore", {
    description = S("Uranium Ore"),
    tiles = { { name = "uranium_ore.png" } },
    groups = { matter = 1, charged = 1, explody = 10, silktouch = 1, level = 2, ore = 1, radioactive = 1 },
    sounds = sbz_audio.matter(),
    drop = "sbz_chem:uranium_powder",
    light_source = 8,
})

core.register_ore({
    ore_type = "scatter",
    ore = "sbz_planets:uranium_ore",
    wherein = "sbz_planets:blue_stone",
    clust_scarcity = 12 ^ 3,
    clust_num_ores = 8,
    clust_size = 3,
    y_min = 2000,
})

sbz_sub_blocks.register("sbz_planets:blue_stone")

core.register_node("sbz_planets:granite", {
    description = S("Granite"),
    tiles = { { name = "granite.png", align_style = "world", scale = 2 } },
    groups = { matter = 1, charged = 1, explody = 10 },
    sounds = sbz_audio.matter(),
})
sbz_sub_blocks.register("sbz_planets:granite")

core.register_node("sbz_planets:dead_core", {
    description = S("Dead Core Piece"),
    tiles = { "dead_core_piece.png" },
    groups = { matter = 1, charged = 1, explody = 1, level = 2 },
    sounds = sbz_audio.matter(),
    light_source = 14,
    damage_per_second = 20,
})

-- ice planet:
-- +gravel

core.register_node("sbz_planets:ice", {
    description = S("Ice"),
    tiles = { "ice.png" },
    groups = { matter = 1, water = 1, cold = 20, charged = 1, slippery = 5, explody = 20 },
    sounds = sbz_audio.ice(),
    light_source = 1,
})
sbz_sub_blocks.register("sbz_planets:ice")

core.register_node("sbz_planets:ice_core", {
    description = S("Ice Core Piece - deprecated"),
    tiles = { "ice_core_piece.png" },
    groups = { matter = 1, charged = 1, slippery = (2 ^ 15) - 1, explody = 10, level = 2 },
    sounds = sbz_audio.ice(),
    light_source = core.LIGHT_MAX,
    drop = "sbz_resources:movable_emitter",
})

core.register_node("sbz_planets:snow", {
    description = S("Snow"),
    tiles = { "snow.png" },
    drawtype = "liquid",
    paramtype = "light",
    groups = {
        oddly_breakable_by_hand = 1,
        matter = 3,
        water = 1,
        cold = 10,
        charged = 1,
        explody = 100,
        movement_factor = 70,
        jump_factor = 70,
    },
    sounds = sbz_audio.snow(),
    walkable = true,
    post_effect_color = "#ffffff9f",
    post_effect_color_shaded = true,
    sunlight_propagates = true,
    liquid_alternative_flowing = "sbz_planets:snow_layer",
    liquid_alternative_source = "sbz_planets:snow",
    recycle_into = "sbz_planets:snowball 8",
    _layered_node = "sbz_planets:snow_layer", -- layer node used by the leveling tool
})

core.register_node("sbz_planets:snow_layer", {
    description = S("Snow layer"),
    tiles = { "snow.png", "blank.png", "snow.png" },
    use_texture_alpha = "clip",
    drawtype = "nodebox",
    paramtype = "light",
    paramtype2 = "leveled",
    place_param2 = 8,
    leveled = 64,
    node_box = {
        type = "leveled",
        fixed = {
            { -0.5, -0.5, -0.5, 0.5, -0.5, 0.5 },
        },
    },
    collision_box = {
        type = "leveled",
        fixed = {
            { -0.5, -0.5, -0.5, 0.5, -0.5, 0.5 },
        },
    },
    groups = {
        oddly_breakable_by_hand = 1,
        matter = 3,
        water = 1,
        cold = 1,
        charged = 1,
        explody = 1000,
        not_in_creative_inventory = 1,
        attached_node = 1, -- keep engine's "drop if support removed" behavior
        float = 1,
        movement_factor = 70,
        jump_factor = 70,
    },
    sounds = sbz_audio.snow(),
    walkable = true,
    climbable = false,
    node_placement_prediction = "", -- wait for level calc before showing
    post_effect_color = "#ffffff9f",
    post_effect_color_shaded = true,
    sunlight_propagates = true,
    drop = "sbz_planets:snowball",

    _full_node = "sbz_planets:snow",

    on_construct = function(pos)
        local node = core.get_node(pos)
        local MAX_LEVEL = 64
        local search_pos = vector.copy(pos)
        local max_search = 64
        local place_sound = sbz_audio.snow().place

        for _ = 1, max_search do
            local below_pos = vector.offset(search_pos, 0, -1, 0)
            local below_node = core.get_node(below_pos)

            if below_node.name == "sbz_planets:snow_layer" then
                search_pos = below_pos -- descend through partial layers to merge with them
            elseif below_node.name == "sbz_planets:snow" then
                break -- resting on solid full-snow block; valid support, nothing to merge
            else
                local below_def = core.registered_nodes[below_node.name]
                if below_def and below_def.walkable then
                    break -- resting on solid ground
                else
                    search_pos = below_pos -- fall through air to look further down
                end
            end
        end

        local target_node = core.get_node(search_pos)
        local below_target = core.get_node(vector.offset(search_pos, 0, -1, 0))
        local below_target_def = core.registered_nodes[below_target.name]

        -- If it falls through the world or hits an invalid support, it is removed without sound
        if
            not (below_target_def and below_target_def.walkable)
            and target_node.name ~= "sbz_planets:snow_layer"
            and target_node.name ~= "sbz_planets:snow"
        then
            core.remove_node(pos)
            return
        end

        -- Case 1: Stays at the original position (doesn't fall)
        if vector.equals(search_pos, pos) then
            if node.param2 >= MAX_LEVEL then 
                core.swap_node(pos, { name = "sbz_planets:snow" })
            end
            -- Play sound at original position
            if place_sound then
                core.sound_play(place_sound, {pos = pos})
            end
            return
        end

        core.remove_node(pos)

        -- If it falls onto an already full block, it disappears (no sound needed here)
        if target_node.name == "sbz_planets:snow" then return end

        local existing_level = (target_node.name == "sbz_planets:snow_layer") and target_node.param2 or 0
        local combined = existing_level + node.param2

        -- Case 2: Falls and merges at a lower position
        if combined >= MAX_LEVEL then
            core.swap_node(search_pos, { name = "sbz_planets:snow" })
        else
            core.swap_node(search_pos, { name = "sbz_planets:snow_layer", param2 = combined })
        end
        -- Play sound at the lower merged position
        if place_sound then
            core.sound_play(place_sound, {pos = search_pos})
        end
    end,
})

core.register_lbm({
    label = "Quantize snow layers to intervals of 8",
    name = "sbz_planets:quantize_snow_layers",
    nodenames = { "sbz_planets:snow_layer" },
    run_at_every_load = false, -- only runs once per mapblock
    action = function(pos, node)
        local p2 = node.param2
        local new_p2

        -- round to the nearest multiple of 8, rounding 1-7 up to 8
        if p2 >= 1 and p2 <= 7 then
            new_p2 = 8
        else
            new_p2 = math.floor(p2 / 8) * 8
        end

        if new_p2 <= 0 then
            core.remove_node(pos)
        elseif new_p2 >= 64 then
            core.swap_node(pos, { name = "sbz_planets:snow" })
        elseif new_p2 ~= p2 then
            node.param2 = new_p2
            core.swap_node(pos, node)
        end
    end,
})

core.register_node("sbz_planets:colorium_core", {
    description = S("Colorium Core Piece - Deprecated"),
    tiles = { "blank.png^[invert:rgba" },
    groups = { matter = 1, charged = 1, slippery = (2 ^ 15) - 1, explody = 1, level = 2, not_in_creative_inventory = 1 },
    sounds = sbz_audio.matter(),
    light_source = core.LIGHT_MAX,
    drop = "sbz_bio:colorium_emitter",
})

local water_color = "#576ee180"

core.register_node("sbz_planets:water_source_nofall", {
    description = S("Not Water"),
    sounds = {
        footstep = { name = "mix_notwater_step" },
    },
    drawtype = "liquid",
    tiles = {
        { name = "water.png", backface_culling = false },
        { name = "water.png", backface_culling = true },
    },
    inventory_image = (core.inventorycube("water.png")) .. "^[colorize:blue:50",
    use_texture_alpha = "blend",
    groups = { liquid = 3, habitat_conducts = 1, transparent = 1, liquid_capturable = 0, water = 1 },
    post_effect_color = water_color,
    post_effect_color_shaded = true,
    paramtype = "light",
    walkable = false,
    pointable = false,
    climbable = true,
    buildable_to = true,
    liquid_renewable = false,
    liquidtype = "none",
    liquid_viscosity = 1,
    drowning = 1,
})

core.register_node("sbz_planets:colorium_mapgen_sapling", {
    description = S("Mapgen Sapling (I guess you just got an instant sapling. lol.)"),
    -- drop = "",
    groups = { not_in_creative_inventory = 1 },
    drawtype = "allfaces",
    tiles = {
        { name = "colorium_sapling.png", backface_culling = false },
    },
    use_texture_alpha = "clip",
})

--- ===== crafting recipes ===== ----

do -- Blue Stone recipe scope
    local Blue_Stone = "sbz_planets:blue_stone"
    local Pe = "sbz_resources:pebble"
    local RE = "sbz_resources:raw_emittrium"
    core.register_craft({
        output = Blue_Stone,
        recipe = {
            { Pe, Pe, Pe },
            { Pe, RE, Pe },
            { Pe, Pe, Pe },
        },
    })
end

do -- Red Stone recipe scope
    local Red_Stone = "sbz_planets:red_stone"
    local Pe = "sbz_resources:pebble"
    local CD = "sbz_resources:core_dust"
    core.register_craft({
        output = Red_Stone,
        recipe = {
            { Pe, Pe, Pe },
            { Pe, CD, Pe },
            { Pe, Pe, Pe },
        },
    })
end

do -- Basalt recipe scope
    local Basalt = "sbz_planets:basalt"
    local Pe = "sbz_resources:pebble"
    local CP = "sbz_resources:charged_particle"
    core.register_craft({
        output = Basalt,
        recipe = {
            { Pe, Pe, Pe },
            { Pe, CP, Pe },
            { Pe, Pe, Pe },
        },
    })
end

do -- Marble recipe scope
    local Marble = "sbz_planets:marble"
    local Pe = "sbz_resources:pebble"
    local WS = "sbz_resources:white_sand"
    core.register_craft({
        output = Marble,
        recipe = {
            { Pe, Pe, Pe },
            { Pe, WS, Pe },
            { Pe, Pe, Pe },
        },
    })
end

do -- Granite recipe scope
    local Granite = "sbz_planets:granite"
    local Pe = "sbz_resources:pebble"
    local Sa = "sbz_resources:sand"
    core.register_craft({
        output = Granite,
        recipe = {
            { Pe, Pe, Pe },
            { Pe, Sa, Pe },
            { Pe, Pe, Pe },
        },
    })
end

sbz_api.recipe.register_craft({
    type = "crushing",
    items = { "sbz_planets:ice" },
    output = "sbz_planets:snow 2",
})

sbz_api.recipe.register_craft({
    type = "compressing",
    items = { "sbz_planets:snow 2" },
    output = "sbz_planets:ice",
})

do -- Snowball recipe scope
    local Snowball = "sbz_planets:snowball"
    local Sn = "sbz_planets:snow" -- (a full snow cube node)
    core.register_craft({
        type = "shapeless",
        output = Snowball .. " 8",
        recipe = { Sn },
    })
end

do -- Snow recipe scope
    local Snow = "sbz_planets:snow"
    local SB = "sbz_planets:snowball"
    core.register_craft({
        output = Snow,
        type = "shapeless",
        recipe = {
            SB, SB, SB, SB,
            SB, SB, SB, SB,
        },
    })
    sbz_api.register_recycle_recipe(Snow)
end

-- now at last, the ores
-- intentionally not worth it to craft

do -- Thorium Ore recipe scope
    local Thorium_Ore = "sbz_planets:thorium_ore"
    local TP = "sbz_chem:thorium_powder"
    local RS = "sbz_planets:red_stone"
    core.register_craft({
        output = Thorium_Ore,
        recipe = {
            { TP, TP, TP },
            { TP, RS, TP },
            { TP, TP, TP },
        },
    })
end

do -- Uranium Ore recipe scope
    local Uranium_Ore = "sbz_planets:uranium_ore"
    local UP = "sbz_chem:uranium_powder"
    local BS = "sbz_planets:blue_stone"
    core.register_craft({
        output = Uranium_Ore,
        recipe = {
            { UP, UP, UP },
            { UP, BS, UP },
            { UP, UP, UP },
        },
    })
end

do -- Dwarf Orb Ore recipe scope
    local Dwarf_Orb_Ore = "sbz_planets:dwarf_orb_ore"
    local Dw = "sbz_planets:dwarf_orb"
    local St = "sbz_resources:stone"
    core.register_craft({
        output = Dwarf_Orb_Ore,
        recipe = {
            { Dw, Dw, Dw },
            { Dw, St, Dw },
            { Dw, Dw, Dw },
        },
    })
end

--[[
    THE FOLLOWING 2 FUNCTIONS and the moves string ARE FROM STELLUA - though heavily modified
    https://github.com/theidealist101/stellua/blob/main/mods/stl_core/trees.lua#L4
    https://github.com/theidealist101/stellua/blob/main/mods/stl_core/trees.lua#L15

    They are licensed under GNU GPL v3.0

Stellua
Copyright (C) 2024 theidealist (theidealistmusic@gmail.com)

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program.  If not, see <https://www.gnu.org/licenses/>.

These functions have been modified.
Anything else besides those functions is licensed normally.
]]

local MOVES = "FfffTTTABCDabcd++--&&^^//**"

--Create random axiom recursively
local axioms = 0

local function make_axiom_internal(rand, depth)
    axioms = axioms + 1
    if axioms >= 10 then return "" end
    if depth >= 3 then return "" end
    depth = depth or 0
    local out = {}
    for _ = 1, rand:next(4, 8) do
        local char = rand:next(-1, string.len(MOVES))
        if char <= 0 then
            out[#out + 1] = "[" .. make_axiom_internal(rand, depth + 1) .. "]"
        else
            out[#out + 1] = string.sub(MOVES, char, char)
        end
    end
    if axioms < 1 then out[#out + 1] = make_axiom_internal(rand, 0) end
    return table.concat(out)
end

local function make_axiom(rand)
    axioms = 0
    local result = make_axiom_internal(rand, 0)
    axioms = 0
    return result
end

--Generate random L-system definition
local random_enough = 100000
local function make_treedef(rand)
    return {
        axiom = make_axiom(rand),
        rules_a = make_axiom(rand),
        rules_b = make_axiom(rand),
        rules_c = make_axiom(rand),
        rules_d = make_axiom(rand),
        trunk = "sbz_bio:colorium_tree",
        leaves = "sbz_bio:colorium_leaves",
        angle = rand:next(10, 50),
        -- map iterations to 3 to 7, with 3 being the most likely
        iterations = math.round(3 + (4 * ((rand:next(0, random_enough) / random_enough) ^ 1.4))),
        random_level = rand:next(0, 3),
        trunk_type = ({ "single", "single", "single", "double", "crossed" })[rand:next(1, 5)],
        thin_branches = true,
        fruit_chance = 0,
        seed = rand:next(),
        tree_core = "sbz_bio:colorium_tree_core",
        max_size = 4000,
    }
end

--[[ things are licensed normally now... ]]
sbz_api.make_treedef = make_treedef
sbz_api.make_axiom = make_axiom

core.register_abm({
    label = "Colorium mapgen sapling",
    nodenames = { "sbz_planets:colorium_mapgen_sapling" },
    interval = 1,
    chance = 1,
    catch_up = false,
    action = function(pos, node, aoc, aocw)
        local planet = select(2, next(sbz_api.planets.area:get_areas_for_pos(pos, true, false)))
        if planet == nil then return core.remove_node(pos) end

        local center = (vector.subtract(planet.max, planet.min) / 2) + planet.min
        local angle = vector.dir_to_rotation(vector.normalize(vector.subtract(center, pos)))
        core.remove_node(pos)
        local dna = make_treedef(PcgRandom(math.floor(pos.x) + math.ceil(pos.y) + math.round(pos.z)))
        sbz_api.spawn_tree(pos, dna, "", angle)
    end,
})
