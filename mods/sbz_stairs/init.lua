--[=[
This file is an extended counterpart of init.lua from
the mtg "stairs" mod, which is available at the following link:
https://github.com/luanti-org/minetest_game/tree/master/mods/stairs

Original mod.
Copyright (C) 2012-2023 Original stairs Mod Contributors

Modifications for Skyblock: Zero.
Copyright (C) 2024-2026 Skyblock: Zero sbz_stairs Mod Contributors

Please see COPYRIGHT.md for names of authors and contributors.

This is free software; you can redistribute it and/or
modify it under the terms of the GNU Lesser General Public
License as published by the Free Software Foundation; either
version 2.1 of the License, or (at your option) any later version.

This software is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
Lesser General Public License for more details.

You should have received a copy of the GNU Lesser General Public
License along with this software; if not, see <https://www.gnu.org/licenses/>.
]=]

-- Global namespace for functions
sbz_stairs = {}

-- Per-shape rotation offset (90-degree steps), applied game-wide unless a
-- sbz_stairs.register call overrides it via reg_def.rotation_offsets.
sbz_stairs.default_rotation_offsets = {
    -- Corner-style shapes below all got an extra +1 (90 degrees) on top
    -- of whatever they already had, per current testing.
    corner = 1,
    notched = 1,
    clump = 3,
    hinge = 2,
    checkered = 1,
    sconce = 1,
    boot = 1,
    cubby = 1,
    hateful_bow = 1,
    hedgehog = 1,
    triple_diagonal = 1,
    triple_notched = 1,
    triagonal = 1,
    triagonally_notched = 1,
    lefty = 1,
    righty = 1,
    rabbit = 1,

    -- Flat-on shapes, unchanged.
    step = 2,
}

-- true if the shape fits into a corner
-- rather than being flat-on like `stair`
sbz_stairs.default_corner_style = {
    corner = true,
    notched = true,
    clump = true,
    hinge = true,
    checkered = true,
    sconce = true,
    boot = true,
    cubby = true,
    hateful_bow = true,
    hedgehog = true,
    triple_diagonal = true,
    triple_notched = true,
    triagonal = true,
    triagonally_notched = true,
    lefty = true,
    righty = true,
    rabbit = true,
    -- Left as flat-on (false/unset): slab, stair, half_stair, step
}

local S = core.get_translator("sbz_stairs")

local SQRT1_2 = 0.7071067811865476 -- cos(45deg) == sin(45deg)

-- Horizontal-only facedir from the player's look direction (pitch
-- ignored), rather than their position relative to the node.
--
-- When `corner_style` is true, the look vector is rotated 45 degrees
-- around the vertical axis before it's quantized to a facedir. This
-- doesn't change how many rotations are possible (still 4, 90 degrees
-- apart) - it shifts *which* look angles map to which of those 4
-- rotations, so a corner-shaped node's diagonal point faces the camera
-- the same way a flat-on shape's face would.
local function camera_facedir(placer, corner_style)
    local look = placer:get_look_dir()
    local horiz = { x = look.x, y = 0, z = look.z }
    if math.abs(horiz.x) < 1e-6 and math.abs(horiz.z) < 1e-6 then
        -- Looking straight up/down: horizontal facing is undefined, so
        -- avoid feeding dir_to_facedir a zero-length vector.
        horiz = { x = 0, y = 0, z = 1 }
    end
    if corner_style then
        horiz = {
            x = horiz.x * SQRT1_2 - horiz.z * SQRT1_2,
            y = 0,
            z = horiz.x * SQRT1_2 + horiz.z * SQRT1_2,
        }
    end
    return core.dir_to_facedir(horiz)
end

-- Facedir groups 0-3 / 20-23 both mean "upright" vs "upside-down"; the
-- upside-down group starts at param2 20 and is mirrored relative to 0-3.
local FACEDIR_UPSIDE_DOWN = 20

-- Rotates an already-computed facedir by extra 90-degree steps, so a
-- shape's weird default facing can be corrected without touching its
-- node box.
local function apply_rotation_offset(param2, steps)
    steps = (steps or 0) % 4
    if steps == 0 then return param2 end
    local group = param2 - (param2 % 4)
    local idx = param2 % 4
    if group == FACEDIR_UPSIDE_DOWN then
        -- Mirrored relative to 0-3, so it rotates the opposite way for
        -- the same visual effect.
        idx = (idx - steps) % 4
    else
        idx = (idx + steps) % 4
    end
    return group + idx
end

local function rotate_and_place(itemstack, placer, pointed_thing, rotation_offset, corner_style)
    local p0 = pointed_thing.under
    local p1 = pointed_thing.above
    local param2 = 0

    if placer then
        param2 = camera_facedir(placer, corner_style)

        local finepos = core.pointed_thing_to_face_pos(placer, pointed_thing)
        local fpos = finepos.y % 1

        if p0.y - 1 == p1.y or (fpos > 0 and fpos < 0.5) or (fpos < -0.5 and fpos > -0.999999999) then
            param2 = param2 + FACEDIR_UPSIDE_DOWN
            if param2 == 21 then
                param2 = 23
            elseif param2 == 23 then
                param2 = 21
            end
        end

        param2 = apply_rotation_offset(param2, rotation_offset)
    end
    return core.item_place(itemstack, placer, pointed_thing, param2)
end

-- Set backface culling and world-aligned textures
local function set_textures(images, worldalign)
    local stair_images = {}
    for i, image in ipairs(images) do
        stair_images[i] = type(image) == "string" and { name = image } or table.copy(image)
        if stair_images[i].backface_culling == nil then stair_images[i].backface_culling = true end
        if worldalign and stair_images[i].align_style == nil then stair_images[i].align_style = "world" end
    end
    return stair_images
end

-- paramtype2 values implying the base node was already rotatable.
local ROTATABLE_PARAMTYPE2 = {
    facedir = true,
    colorfacedir = true,
    ["4dir"] = true,
    color4dir = true,
    wallmounted = true,
    colorwallmounted = true,
}

-- paramtype2 values meaning the base node is already color-capable.
local COLOR_PARAMTYPE2 = {
    color = true,
    colorfacedir = true,
    color4dir = true,
    colorwallmounted = true,
    colordegrotate = true,
}

-- true/false if a tile gives an explicit align_style, else nil.
local function tiles_worldaligned(tiles)
    if not tiles then return nil end
    for _, t in ipairs(tiles) do
        if type(t) == "table" and t.align_style then
            return t.align_style == "world"
        end
    end
    return nil
end

-- Default for reg_def.align: honor an explicit align_style, else world-align
-- unless the base node was already rotatable, or has inner_tiles (which get
-- quadrant-composited per face and would be thrown off by world-align).
local function default_align(def)
    local explicit = tiles_worldaligned(def.tiles)
    if explicit ~= nil then return explicit end
    if def.inner_tiles then return false end
    return not ROTATABLE_PARAMTYPE2[def.paramtype2]
end

local SHAPE_HUMAN_NAMES = {
    slab = S("Slab"),
    stair = S("Stair"),
    half_stair = S("Half-Stair"),
    corner = S("Stair Corner"),
    notched = S("Notched Block"),
    cubby = S('"Cubby" Shape'),
    checkered = S("Checkered Shape"),
    sconce = S('"Sconce" Shape'),
    step = S("Step"),
    boot = S('"Boot" Shape'),
    hinge = S('"Hinge" Shape'),
    hateful_bow = S('"Hateful Bow" Shape'),
    clump = S("Clump"),
    hedgehog = S('"Hedgehog" Shape'),
    triple_diagonal = S("Triple-Diagonal Clumps"),
    triple_notched = S("Triple-Notched Block"),
    triagonal = S("Triagonal Clumps"),
    triagonally_notched = S("Triagonally-Notched Block"),
    lefty = S('"Lefty" Shape'),
    righty = S('"Righty" Shape'),
    rabbit = S('"Rabbit" Shape'),
}

-- Maps new shape key -> old shape key, so we can alias every
-- variant this loop produces without hardcoding full node names.
local OLD_SHAPE_NAMES = {
    corner = "stair_outer",
    notched = "stair_inner",
}

local function internal2human(v)
    return SHAPE_HUMAN_NAMES[v] or "!Unknown! (FIX THIS)"
end

local NODE_BOXES = {
    slab = {--[[    ______
                   /\     \
                   \ \_____\
                    \/_____/    ]]
        { -0.5, -0.5, -0.5, 0.5, 0, 0.5 },
    },
    stair = {--[[    ______
                    /\_____\
                   / /____/
                   \ \_____\
                    \/_____/    ]]
        { -0.5, -0.5, -0.5, 0.5, 0.0, 0.5 },
        { -0.5, 0.0, 0.0, 0.5, 0.5, 0.5 },
    },
    half_stair = {--[[    ___
                         /\__\
                        / /__/
                        \ \__\
                         \/__/    ]]
        { -0.5, 0.5, 0.5, 0, 0, 0 },
        { -0.5, 0, 0.5, 0, -0.5, -0.5 },
    },
    corner = {--[[       ___
                     ___/\__\
                    /\  \/__/
                    \ \_____\
                     \/_____/    ]]
        { -0.5, -0.5, -0.5, 0.5, 0.0, 0.5 },
        { -0.5, 0.0, 0.0, 0.0, 0.5, 0.5 },
    },
    notched = {--[[    ______
                      /\___  \
                     / /__/\__\
                     \ \__\/  /
                      \/_____/    ]]
        { -0.5, -0.5, -0.5, 0.5, 0.0, 0.5 },
        { -0.5, 0.0, 0.0, 0.5, 0.5, 0.5 },
        { -0.5, 0.0, -0.5, 0.0, 0.5, 0.0 },
    },
    hinge = {--[[   _______
                   /\______\
                   \/______/
                   /\______\
                   \/______/   ]]
        { 0, 0.5, 0.5, 0.5, -0.5, 0 },
        { -0.5, 0.5, 0, 0, -0.5, -0.5 },
    },
    checkered = { --[[ hard to draw ]]
        { 0, 0.5, 0, 0.5, 0, -0.5 },
        { -0.5, 0.5, 0.5, 0, 0, 0 },
        { 0, 0, 0.5, 0.5, -0.5, 0 },
        { -0.5, 0, 0, 0, -0.5, -0.5 },
    },
    sconce = {--[[     ______
                      /\___  \
                      \/__/\__\
                      /\__\/__/
                      \/__/       ]]
        { -0.5, 0.5, 0.5, 0, 0, -0.5 },
        { 0, 0.5, 0, 0.5, 0, -0.5 },
        { 0, 0, 0.5, 0.5, -0.5, 0 },
    },
    step = {--[[    _______
                   /\______\
                   \/______/   ]]
        { -0.5, 0, 0, 0.5, -0.5, -0.5 },
    },
    boot = {--[[       ___
                      /\__\
                   ___\/__/
                  /\______\
                  \/______/   ]]
        { 0, 0.5, 0.5, 0.5, 0, 0 },
        { -0.5, 0, 0, 0, -0.5, -0.5 },
        { 0, 0, 0.5, 0.5, -0.5, 0 },
    },
    cubby = {--[[    ______
                    /\_____\
                   /\/____/
                   \/\_____\
                    \/_____/    ]]
        { 0, 0.5, 0.5, 0.5, 0, -0.5 },
        { -0.5, 0, 0.5, 0.5, -0.5, 0 },
        { -0.5, 0, 0, 0, -0.5, -0.5 },
    },
    clump = {--[[      ___
                      /\__\
                      \/__/
            ]]
        { 0, 0, 0, 0.5, -0.5, -0.5 },
    },
    hateful_bow = {--[[ ___
                       /\__\___
                       \/__/\__\
                           \/__/    ]]
        { 0, 0, 0.5, 0.5, -0.5, 0 },
        { -0.5, 0, 0, 0, -0.5, -0.5 },
    },
    hedgehog = {--[[    ___
                       /\  \___
                       \ \_____\
                       / /  ___/
                       \/__/        ]]
        { 0, 0.5, 0.5, 0.5, 0, 0 },
        { -0.5, 0, 0.5, 0.5, -0.5, 0 },
        { 0, 0, 0, 0.5, -0.5, -0.5 },
    },
    triple_diagonal = {--[[
                       ___
                      /\__\___
                      \/__/\__\
                      /\__\/__/
                      \/__/        ]]
        { 0, 0.5, 0.5, 0.5, 0, 0 },
        { -0.5, 0, 0.5, 0, -0.5, 0 },
        { 0, 0, 0, 0.5, -0.5, -0.5 },
    },
    triple_notched = { --[[ hard to draw ]]
        { -0.5, 0.5, 0.5, 0, 0, 0 },
        { -0.5, 0.5, 0, 0.5, 0, -0.5 },
        { 0, 0, 0.5, 0.5, -0.5, 0 },
        { -0.5, 0, 0, 0, -0.5, -0.5 },
    },
    triagonal = {--[[     ___
                         /\__\
                      ___\/__/
                     /\__\
                     \/__/   ]]
        { -0.5, 0.5, 0.5, 0, 0, 0 },
        { 0, 0, 0, 0.5, -0.5, -0.5 },
    },
    triagonally_notched = { --[[ hard to draw ]]
        { 0, 0.5, 0.5, 0.5, 0, 0 },
        { -0.5, 0.5, 0, 0.5, 0, -0.5 },
        { -0.5, 0, 0.5, 0.5, -0.5, 0 },
        { -0.5, 0, 0, 0, -0.5, -0.5 },
    },
    lefty = {--[[        ___
                        /\__\
                      _/_/__/
                     /\_____\
                     \/_____/    ]]
        { -0.5, 0.5, 0, 0, 0, -0.5 },
        { -0.5, 0, 0.5, 0.5, -0.5, 0 },
        { -0.5, 0, 0, 0, -0.5, -0.5 },
    },
    righty = {--[[       ___
                     ___/\__\
                    /\  \/  /
                    \ \__\_/
                     \/__/    ]]
        { 0, 0.5, 0.5, 0.5, 0, 0 },
        { -0.5, 0, 0.5, 0.5, -0.5, 0 },
        { -0.5, 0, 0, 0, -0.5, -0.5 },
    },
    rabbit = {--[[       ___
                     ___/\__\
                    /\/\__\_/
                    \ \/__/__\
                     \/______/    ]]
        { 0, 0.5, 0.5, 0.5, 0, 0 },
        { -0.5, 0.5, 0, 0, 0, -0.5 },
        { -0.5, 0, 0.5, 0.5, -0.5, -0.5 },
    },
}

-- All sub-shape keys, in registration order. Built once from NODE_BOXES
-- (rather than hand-listed a second time) so the two can't drift out of
-- sync. Registration order doesn't affect behavior - each shape is
-- registered independently - but a fixed, alphabetical order keeps output
-- (and diffs) deterministic.
local SHAPE_LIST = {}
for shape in pairs(NODE_BOXES) do
    SHAPE_LIST[#SHAPE_LIST + 1] = shape
end
table.sort(SHAPE_LIST)

-- Quadrant numbering (reading order), each an 8x8 corner of a 16x16 texture:
--   1 2
--   3 4
-- Values below are each quadrant's top-left pixel offset.
local QUADRANT_OFFSET = {
    [1] = { 0, 0 }, -- top-left
    [2] = { 8, 0 }, -- top-right
    [3] = { 0, 8 }, -- bottom-left
    [4] = { 8, 8 }, -- bottom-right
}

-- Overlays one quadrant of `inner` onto the matching quadrant of a 16x16
-- outer texture. A same-size [combine can't crop without also shifting the
-- image, so this crops to 8x8 first, then re-places that crop at the
-- correct spot on a transparent 16x16 canvas (nested/escaped [combine).
local function inner_quadrant_overlay(inner, q)
    local off = assert(QUADRANT_OFFSET[q], "invalid quadrant " .. tostring(q))
    local qx, qy = off[1], off[2]
    return string.format("([combine:16x16:%d,%d=[combine\\:8x8\\:%d,%d=%s)", qx, qy, -qx, -qy, inner)
end

-- Luanti lets a node's `tiles` list be shorter than 6 entries and just
-- reuses the last texture given for whatever faces are left unspecified.
-- That filling-in happens on the engine side and isn't reflected back into
-- core.registered_nodes[name].tiles, so we redo it here before indexing
-- individual faces below - otherwise unspecified faces are nil.
local function expand_tiles(tiles)
    local n = tiles and #tiles or 0
    if n == 0 or n >= 6 then return tiles end
    local last = tiles[n]
    local out = {}
    for i = 1, 6 do out[i] = tiles[i] or last end
    return out
end

-- Composites the given quadrants (e.g. {1, 3}) of `inner` onto `outer` for
-- one face; nil/empty leaves it untouched. `outer` may be a string or a
-- tiledef table (set_textures output) - either way returns a plain string.
local function composite_face(outer, inner, quadrants)
    local outer_name = type(outer) == "table" and outer.name or outer
    if not (quadrants and inner) then return outer_name end
    local tex = outer_name
    for _, q in ipairs(quadrants) do
        tex = tex .. "^" .. inner_quadrant_overlay(inner, q)
    end
    return tex
end

-- Per shape, per face (Luanti tile order: +Y -Y +X -X +Z -Z), which
-- quadrant(s) get the inner texture composited in. Unlisted = untouched.
local SHAPE_INNER_QUADRANTS = {
    cubby = { [1] = { 1, 3 }, [2] = { 2 }, [3] = { 3 }, [4] = { 1, 2 }, [6] = { 4 } },
    half_stair = { [1] = { 3 }, [3] = { 2, 3, 4 }, [6] = { 1 } },
    sconce = { [1] = { 2 }, [2] = { 1, 2, 3 }, [3] = { 2 }, [4] = { 3 }, [5] = { 1 }, [6] = { 4 } },
    hinge = { [3] = { 1, 3 }, [4] = { 1, 3 }, [5] = { 2, 4 }, [6] = { 2, 4 } },
    slab = { [1] = { 1, 2, 3, 4 } },
    triagonal = { [1] = { 4 }, [2] = { 3 }, [3] = { 2 }, [4] = { 4 }, [5] = { 3 }, [6] = { 1 } },
    triagonally_notched = { [1] = { 1 }, [2] = { 2 }, [3] = { 3 }, [4] = { 1 }, [5] = { 2 }, [6] = { 4 } },
    checkered = { [1] = { 2, 3 }, [2] = { 2, 3 }, [3] = { 2, 3 }, [4] = { 2, 3 }, [5] = { 1, 4 }, [6] = { 1, 4 }, },
    corner = { [1] = { 2, 3, 4 }, [3] = { 2 }, [6] = { 1 } },
    boot = { [1] = { 3 }, [3] = { 3 }, [4] = { 1, 3 }, [5] = { 4 }, [6] = { 2, 4 } },
    lefty = { [1] = { 1, 2 }, [3] = { 1, 3 }, [5] = { 2 }, [6] = { 4 } },
    righty = { [1] = { 1, 3 }, [3] = { 3 }, [4] = { 1 }, [6] = { 2, 4 } },
    rabbit = { [1] = { 1, 4 }, [3] = { 1 }, [4] = { 1 }, [5] = { 2 }, [6] = { 2 } },
    stair = { [1] = { 3, 4 }, [6] = { 1, 2 } },
    hateful_bow = { [1] = { 2, 3 }, [3] = { 3 }, [4] = { 3 }, [5] = { 4 }, [6] = { 4 } },
    step = { [1] = { 3, 4 }, [5] = { 3, 4 } },
    triple_notched = { [1] = { 2 }, [2] = { 2, 3 }, [3] = { 2, 3 }, [4] = { 3 }, [5] = { 1, 4 }, [6] = { 4 } },
    notched = { [1] = { 4 }, [3] = { 1 }, [6] = { 2 } },
    hedgehog = { [1] = { 1, 4 }, [4] = { 1, 4 }, [6] = { 2, 3 } },
    triple_diagonal = { [1] = { 1, 4 }, [2] = { 4 }, [3] = { 4 }, [4] = { 1, 4 }, [5] = { 3 }, [6] = { 2, 3 } },
    clump = { [1] = { 4 }, [4] = { 4 }, [5] = { 3 } },
}

-- reg_def.rotation_offset (0-3, default 0): extra 90-degree steps for
--     every sub-shape of this block.
-- reg_def.rotation_offsets (table, default {}): per-shape overrides
--     (e.g. { clump = 1 }), keyed by NODE_BOXES shape names. Overrides
--     sbz_stairs.default_rotation_offsets for that shape, this call only;
--     otherwise stacks additively (mod 4) with reg_def.rotation_offset.
-- reg_def.corner_style_shapes (table, default {}): per-shape overrides
--     (e.g. { clump = false }), keyed by NODE_BOXES shape names.
--     Overrides sbz_stairs.default_corner_style for that shape, this call
--     only. true = corner-style (look direction gets a 45-degree
--     pre-rotation before quantizing to a facedir); false/nil = flat-on
--     (no pre-rotation).
-- Pairs of complementary shapes that combine into exactly one full block
-- (e.g. a stair + its leftover step). Each pair is listed once, keyed by
-- either member - the registration loop checks both directions, so listing
-- both "boot -> cubby" and "cubby -> boot" would just register the same
-- recipe twice.
local COMBO_INFO = {
    stair               = { count = 1, byproduct = "step",                byproduct_count = 1 },
    half_stair          = { count = 2, byproduct = "step",                byproduct_count = 1 },
    corner              = { count = 1, byproduct = "half_stair",          byproduct_count = 1 },
    notched             = { count = 1, byproduct = "clump",               byproduct_count = 1 },
    boot                = { count = 1, byproduct = "cubby",               byproduct_count = 1 },
    triple_diagonal     = { count = 1, byproduct = "triple_notched",      byproduct_count = 1 },
    triagonal           = { count = 1, byproduct = "triagonally_notched", byproduct_count = 1 },
    rabbit              = { count = 1, byproduct = "hateful_bow",         byproduct_count = 1 },
}

function sbz_stairs.register(name, reg_def)
    local def = assert(core.registered_nodes[name])
    reg_def = reg_def or {}
    if reg_def == "leveled" then reg_def = { leveled = true } end
    if reg_def.align == nil then reg_def.align = default_align(def) end
    reg_def.rotation_offset = reg_def.rotation_offset or 0
    reg_def.rotation_offsets = reg_def.rotation_offsets or {}
    reg_def.corner_style_shapes = reg_def.corner_style_shapes or {}
    local tex = reg_def.tex
    local inner_tiles = def.inner_tiles

    local has_color = COLOR_PARAMTYPE2[def.paramtype2] or false

    -- Cut sub-blocks are decorative only; strip machine behavior (formspec,
    -- power, pipe I/O) from the copy when the base node is a machine.
    local is_machine_base = def.groups and def.groups.sbz_machine == 1
    local MACHINE_ONLY_KEYS = {
        "action", "on_construct", "after_dig_node", "on_receive_fields",
        "allow_metadata_inventory_move", "allow_metadata_inventory_put", "allow_metadata_inventory_take",
        "on_metadata_inventory_put", "on_metadata_inventory_take", "on_metadata_inventory_move",
        "tube", "input_inv", "output_inv",
        "power_needed", "idle_consume", "action_interval", "autostate", "control_action_raw",
        "_after_dig_drop",
    }

    -- Tracks (variant, byproduct) pairs already registered per call, since
    -- the recipe-check loop below queries both directions of each pair.
    local registered_combos = {}

    for _, v in ipairs(SHAPE_LIST) do
        local def_copy = table.copy(def)

        if is_machine_base then
            for _, key in ipairs(MACHINE_ONLY_KEYS) do
                def_copy[key] = nil
            end
            def_copy.groups.sbz_machine = nil
            def_copy.groups.pipe_connects = nil
        end

        local nb = {
            type = "fixed",
            fixed = assert(NODE_BOXES[v], "no node box defined for shape " .. tostring(v)),
        }

        def_copy.groups[v] = 1
        def_copy.groups.cnc = 1 -- lets already-cut sub-blocks go back into the CNC
        def_copy.groups.not_in_creative_inventory = 1
        def_copy.groups.habitat_conducts = 1
        def_copy.tiles = expand_tiles(reg_def.tiles or def_copy.tiles)

        for k, v_mod in
            pairs(unifieddyes.def({
                description = def_copy.description .. " " .. internal2human(v),
                drawtype = "nodebox",
                paramtype = "light",
                paramtype2 = has_color and "colorfacedir" or "facedir",
                param2 = 0, -- reset param2 (colorfacedir/facedir both start unrotated)
                sunlight_propagates = true,
                use_texture_alpha = "clip",
                is_ground_content = false,
                on_place = function(itemstack, placer, pointed_thing)
                    if pointed_thing.type ~= "node" then return itemstack end

                    local shape_offset = reg_def.rotation_offsets[v]
                    if shape_offset == nil then shape_offset = sbz_stairs.default_rotation_offsets[v] or 0 end
                    local rotation_offset = reg_def.rotation_offset + shape_offset

                    local corner_style = reg_def.corner_style_shapes[v]
                    if corner_style == nil then corner_style = sbz_stairs.default_corner_style[v] end

                    return rotate_and_place(itemstack, placer, pointed_thing, rotation_offset, corner_style)
                end,

                node_box = nb,
                tiles = set_textures(def_copy.tiles, reg_def.align),
            }))
        do
            def_copy[k] = v_mod
        end
        -- Strip the inherited place_param2 so it doesn't break stair/slab rotation overrides
        if def_copy.paramtype2 == "colorfacedir" or def_copy.paramtype2 == "facedir" then
            def_copy.place_param2 = nil
        end
        local tiles = table.copy(def_copy.tiles)
        local quadrants = SHAPE_INNER_QUADRANTS[v]

        if inner_tiles and quadrants then
            -- Primary path: composite the per-shape inner-texture quadrants
            -- over each face's outer texture, as specced per shape/face.
            for face = 1, 6 do
                local face_quadrants = quadrants[face]
                if face_quadrants then
                    def_copy.tiles[face] = composite_face(tiles[face], inner_tiles[face], face_quadrants)
                end
            end
            def_copy.tiles = set_textures(def_copy.tiles, reg_def.align)
        elseif tex then
            -- Legacy fallback for nodes without inner_tiles: use the old
            -- hand-tiled textures from reg_def.tex (stair_front/side/cross).
            local function default_textures()
                def_copy.tiles[1] = tex.stair_front -- top
                def_copy.tiles[2] = tiles[1] -- bottom
                -- sides
                def_copy.tiles[3] = tex.stair_side
                def_copy.tiles[4] = tex.stair_side .. "^[transformFX"

                def_copy.tiles[5] = tiles[1] --tex.stair_front
                def_copy.tiles[6] = tex.stair_front
            end
            -- Most shapes just use default_textures(); a few need bespoke
            -- tiling (and looser texture requirements) - those live here.
            local texture_overrides = {
                slab = function()
                    if not tex.stair_front then return false end
                    def_copy.tiles[2] = def_copy.tiles[1]
                    for i = 3, 6 do
                        def_copy.tiles[i] = tex.stair_front
                    end
                    return true
                end,
                notched = function()
                    if not tex.stair_side then return false end
                    def_copy.tiles[1] = tex.stair_side .. "^[transformFXFY"
                    def_copy.tiles[2] = tiles[1]
                    def_copy.tiles[3] = tex.stair_side
                    def_copy.tiles[4] = tiles[1]
                    def_copy.tiles[5] = tiles[1]
                    def_copy.tiles[6] = tex.stair_side .. "^[transformFX"
                    return true
                end,
                corner = function()
                    if not (tex.stair_cross and tex.stair_side) then return false end
                    def_copy.tiles[1] = tex.stair_side
                    def_copy.tiles[2] = tiles[1]
                    def_copy.tiles[3] = tex.stair_cross
                    def_copy.tiles[4] = tex.stair_side .. "^[transformFX"
                    def_copy.tiles[5] = tex.stair_side
                    def_copy.tiles[6] = tex.stair_cross
                    return true
                end,
            }

            local override = texture_overrides[v]
            if override then
                override()
            elseif tex.stair_front and tex.stair_side then
                default_textures()
            end
            def_copy.tiles = set_textures(def_copy.tiles, reg_def.align)
        end

        local variant = name .. "_" .. v -- full block's name with a sub-block variant suffix
        core.register_node(variant, def_copy)

        -- Backwards compatibility: point the old technical name at the
        -- newly-renamed node so existing worlds/inventories keep working.
        local old_shape = OLD_SHAPE_NAMES[v]
        if old_shape then core.register_alias(name .. "_" .. old_shape, variant) end

        -- Back-crafting recipes (into base-block recipe ingredients)
        local item = ItemStack(name)
        local full_block = item:get_definition() or {}
        local components = full_block.recycle_into -- expecting a single ingredient type and maybe an amount
        local can_recycle = components ~= nil and components ~= ""
        local component_name, component_amount

        if can_recycle then
            local amount
            component_name, amount = full_block.recycle_into:match("^(%S+)%s*(%d*)$")
            component_amount = tonumber(amount) or 1
        end

        -- Only unset/"normal"/"regular" recycle_type gets back-crafting
        -- recipes; non-crafting recycle methods (e.g. "crushing") are skipped.
        local recycle_type = full_block.recycle_type
        local craftable_recycling = recycle_type == nil or recycle_type == "normal" or recycle_type == "regular"

        -- Back-crafting recipes (from distributed input in the crafting grid)
        local recycle_info = {
            -- numerator, denominator

            slab = { 1, 2 },
            hinge = { 1, 2 },
            checkered = { 1, 2 },
            sconce = { 1, 2 },
            hedgehog = { 1, 2 },
            lefty = { 1, 2 },
            righty = { 1, 2 },

            step = { 1, 4 },
            hateful_bow = { 1, 4 },
            triagonal = { 1, 4 },

            clump = { 1, 8 },

            half_stair = { 3, 8 },
            boot = { 3, 8 },
            triple_diagonal = { 3, 8 },

            stair = { 3, 4 },
            triagonally_notched = { 3, 4 },
            rabbit = { 3, 4 },

            corner = { 5, 8 },
            cubby = { 5, 8 },
            triple_notched = { 5, 8 },

            notched = { 7, 8 },
        }
        local info = recycle_info[v]

        if info then
            local numerator = info[1]
            local denominator = info[2]

            -- Recycling into crafting components.
            if
                craftable_recycling
                and can_recycle
                and component_amount >= denominator
                and component_amount % denominator == 0
            then
                core.register_craft({
                    output = component_name .. " " .. tostring(numerator * (component_amount / denominator)),
                    recipe = { { variant } },
                })
            end

            -- Recombine pieces into whole blocks.
            core.register_craft({
                type = "shapeless",
                output = name .. " " .. tostring(numerator),
                recipe = (function()
                    local r = {}
                    for i = 1, denominator do
                        r[i] = variant
                    end
                    return r
                end)(),
            })

            -- Optional second recipe for denominator 4 variants.
            if denominator == 4 then
                local recipe = {}
                for i = 1, 8 do
                    recipe[i] = variant
                end

                core.register_craft({
                    type = "shapeless",
                    output = name .. " " .. tostring(numerator * 2),
                    recipe = recipe,
                })
            end
        end
    end

    -- Second pass: combine two complementary shapes into 1 full block. Runs
    -- after all variants exist, since e.g. "stair" registers before "step".
    for shape, combo in pairs(COMBO_INFO) do
        local variant = name .. "_" .. shape
        local byproduct_variant = name .. "_" .. combo.byproduct

        if core.registered_items[variant] and core.registered_items[byproduct_variant] then
            local key = variant < byproduct_variant and (variant .. "|" .. byproduct_variant)
                or (byproduct_variant .. "|" .. variant)

            if not registered_combos[key] then
                registered_combos[key] = true

                local recipe = {}
                for i = 1, combo.count do
                    recipe[#recipe + 1] = variant
                end
                for i = 1, combo.byproduct_count do
                    recipe[#recipe + 1] = byproduct_variant
                end

                core.register_craft({
                    type = "shapeless",
                    output = name .. " 1",
                    recipe = recipe,
                })
            end
        end
    end

    if reg_def.leveled == true then
        local c = table.copy(def)
        for k, v in pairs({
            description = c.description .. S(" - Leveled"),
            drawtype = "nodebox",
            paramtype = "light",
            paramtype2 = "leveled",
            sunlight_propagates = true,
            use_texture_alpha = "clip",
            is_ground_content = false,
            node_box = {
                type = "leveled",
                fixed = { -0.5, -0.5, -0.5, 0.5, 0.5, 0.5 },
            },
            tiles = set_textures(c.tiles, reg_def.align),
        }) do
            c[k] = v
        end
        core.register_node(def.name .. "_leveled", c)
    end

    local info_extra = {}
    if type(def.info_extra) == "table" then
        for i, line in ipairs(def.info_extra) do info_extra[i] = line end
    elseif type(def.info_extra) == "string" then
        info_extra[1] = def.info_extra
    end
    info_extra[#info_extra + 1] = S("This node can be cut into stairs.")

    local g = def.groups
    for k, v in pairs({ cnc = 1, cnc_leveled = reg_def.leveled and 1 or 0 }) do
        g[k] = v
    end
    core.override_item(name, {
        info_extra = info_extra,
        groups = g,
    })
end

local action = function(action)
    return function(stack, placer, pointed)
        if pointed.type ~= "node" then return end
        local amount = (action == "place") and 1 or -1
        local control = placer:get_player_control()
        local r = 1
        if control.sneak then amount = amount * 5 end
        if control.aux1 then
            amount = amount * 5
            r = 5
            if control.sneak then r = 30 end
        end
        local bpos = pointed.under

        local function doit(pos, a)
            local n = core.get_node(pos)
            if n == nil then return end
            local ndef = core.registered_nodes[n.name]
            if ndef == nil then return end
            if ndef.paramtype2 ~= "leveled" then return end
            local level = core.get_node_level(pos)
            local max = core.get_node_max_level(pos)
            level = math.round(level + a)
            if level <= 0 then level = 0 end
            if level >= max then level = max end
            if control.zoom then level = 0 end
            core.set_node_level(pos, level)
        end

        if r == 1 then
            doit(bpos, amount)
        else
            local minpos = vector.subtract(bpos, r)
            local maxpos = vector.add(bpos, r)
            local y = bpos.y
            for x = minpos.x, maxpos.x do
                for z = minpos.z, maxpos.z do
                    local p = vector.new(x, y, z)
                    local dst = vector.distance(bpos, p)
                    if dst < r then doit(p, amount - dst) end
                end
            end
        end
        return stack
    end
end
core.register_craftitem("sbz_stairs:leveled_tool", {
    description = S("Leveled node tool"),
    info_extra = {
        S("Placing: Increase level by 1"),
        S("Breaking: Decrease level by 1"),
        S("Shift+<any action>: Multiply the increase/decrease by 5"),
        S("Aux+<any action>: Mountain making mode, and multiplies by 5, radius is changed by shift"),
        S("Zoom+<any action>: Resets the level"),
    },
    groups = {
        ui_decor = 1,
        not_in_creative_inventory = 1, --[[ !!UNUSED!!]]
    },
    inventory_image = "leveled_tool.png",
    range = 10,
    liquids_pointable = true,
    on_place = action("place"),
    on_use = action("dig"),
    stack_max = 1,
})
