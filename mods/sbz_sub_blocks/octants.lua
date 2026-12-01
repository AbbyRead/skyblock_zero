-- Beefy boy bitmask and shape merge logic housed here.

--stylua: ignore start

local rotation = sbz_sub_blocks.rotation

--[[
Octant section binary xyz to Clump ID:

 Decimal | Binary |  x  |  y  |  z  | Clump ID
 --------+--------+-----+-----+-----+----------
     0   |  000   |  0  |  0  |  0  |    1
     1   |  001   |  0  |  0  |  1  |    3
     2   |  010   |  0  |  1  |  0  |    5
     3   |  011   |  0  |  1  |  1  |    7
     4   |  100   |  1  |  0  |  0  |    0
     5   |  101   |  1  |  0  |  1  |    2
     6   |  110   |  1  |  1  |  0  |    4
     7   |  111   |  1  |  1  |  1  |    6

               Clump ID Layout
               Top      Bottom
              ------    ------
             | 7  6 |  | 3  2 |   ^ +Z
             | 5  4 |  | 1  0 |  -> +X
              ------    ------
                +Y        -Y

         Clump xyz offsets in binary:
             Top          Bottom
          ----------    ----------
         | 011  111 |  | 001  101 |   ^ +Z
         | 010  110 |  | 000  100 |  -> +X
          ----------    ----------
             +Y            -Y
--]]

local BINARY_XYZ_OFFSETS_BY_CLUMP_IDS = {
--  ID   xyz
    [0] = 4, -- binary: 100
    [1] = 0, -- binary: 000
    [2] = 5, -- binary: 101
    [3] = 1, -- binary: 001
    [4] = 6, -- binary: 110
    [5] = 2, -- binary: 010
    [6] = 7, -- binary: 111
    [7] = 3, -- binary: 011
}

local CLUMP_IDS_BY_BINARY_XYZ_OFFSETS = {
--  xyz  ID
    [0] = 1, -- x: 0, y: 0, z: 0
    [1] = 3, -- x: 0, y: 0, z: 1
    [2] = 5, -- x: 0, y: 1, z: 0
    [3] = 7, -- x: 0, y: 1, z: 1
    [4] = 0, -- x: 1, y: 0, z: 0
    [5] = 2, -- x: 1, y: 0, z: 1
    [6] = 4, -- x: 1, y: 1, z: 0
    [7] = 6, -- x: 1, y: 1, z: 1
}

-- Shapes indices in order of most to least pairings possible
local air = 1                   -- (23 compatible shapes)
local clump = 2                 -- (22 compatible shapes)
local hateful_bow = 3           -- (19 compatible shapes)
local step = 4                  -- (17 compatible shapes)
local chevron = 5               -- (14 compatible shapes)
local triagonal = 6             -- (14 compatible shapes)
local boot = 7                  -- (13 compatible shapes)
local triple_diagonal = 8       -- (12 compatible shapes)
local sconce = 9                --  (9 compatible shapes)
local lefty = 10                --  (8 compatible shapes)
local righty = 11               --  (8 compatible shapes)
local hinge = 12                --  (7 compatible shapes)
local hedgehog = 13             --  (7 compatible shapes)
local slab = 14                 --  (6 compatible shapes)
local cubby = 15                --  (6 compatible shapes)
local corner = 16               --  (5 compatible shapes)
local checkered = 17            --  (5 compatible shapes)
local triple_notched = 18       --  (4 compatible shapes)
local stair = 19                --  (3 compatible shapes)
local triagonally_notched = 20  --  (3 compatible shapes)
local rabbit = 21               --  (3 compatible shapes)
local notched = 22              --  (2 compatible shapes)
local full = 23                 --  (only compatible with air)


local EMPTY_OCTANT_MASK = 0x00 -- no clumps filled
local FULL_OCTANT_MASK = 0xFF -- all 8 clumps filled

local band, bor, bnot = bit.band, bit.bor, bit.bnot
local lshift, rshift = bit.lshift, bit.rshift

-- Plays the destination node's registered placement sound, if any.
local function play_place_sound(node_name, pos)
    local def = core.registered_nodes[node_name]
    local sound = def and def.sounds and def.sounds.place
    if sound then
        core.sound_play(sound, { pos = pos, gain = 1.0, max_hear_distance = 8 })
    end
end

-- Shapes in binary, with bit N representing the Clump ID
-- If a bit is 0, it indicates that particular clump is absent.
-- If a bit is 1, it indicates that particular clump is present.
-- Each value table is in order of the facedir_bits values (0 to 23, although Lua starts it at 1. So um... yeah.  :/  It's actually 1 to 24 as the table indices.)
local OCTANT_MASKS = {
                [air] = { 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00 },
              [clump] = { 0x01, 0x02, 0x08, 0x04, 0x10, 0x20, 0x02, 0x01, 0x04, 0x08, 0x80, 0x40, 0x02, 0x20, 0x80, 0x08, 0x10, 0x01, 0x04, 0x40, 0x20, 0x10, 0x40, 0x80 },
        [hateful_bow] = { 0x06, 0x09, 0x06, 0x09, 0x21, 0x12, 0x21, 0x12, 0x48, 0x84, 0x48, 0x84, 0x28, 0x82, 0x28, 0x82, 0x41, 0x14, 0x41, 0x14, 0x90, 0x60, 0x90, 0x60 },
               [step] = { 0x03, 0x0A, 0x0C, 0x05, 0x30, 0x22, 0x03, 0x11, 0x0C, 0x88, 0xC0, 0x44, 0x22, 0xA0, 0x88, 0x0A, 0x11, 0x05, 0x44, 0x50, 0x30, 0x50, 0xC0, 0xA0 },
            [chevron] = { 0x0E, 0x0D, 0x07, 0x0B, 0x23, 0x13, 0x31, 0x32, 0xC8, 0xC4, 0x4C, 0x8C, 0xA8, 0x8A, 0x2A, 0xA2, 0x45, 0x54, 0x51, 0x15, 0xD0, 0xE0, 0xB0, 0x70 },
          [triagonal] = { 0x81, 0x42, 0x18, 0x24, 0x18, 0x24, 0x42, 0x81, 0x24, 0x18, 0x81, 0x42, 0x42, 0x24, 0x81, 0x18, 0x18, 0x81, 0x24, 0x42, 0x24, 0x18, 0x42, 0x81 },
               [boot] = { 0x46, 0x19, 0x26, 0x89, 0x25, 0x52, 0xA1, 0x1A, 0x58, 0x85, 0x4A, 0xA4, 0x2C, 0x83, 0x38, 0xC2, 0xC1, 0x34, 0x43, 0x1C, 0x98, 0x62, 0x91, 0x64 },
    [triple_diagonal] = { 0x49, 0x16, 0x29, 0x86, 0x16, 0x61, 0x92, 0x29, 0x94, 0x49, 0x86, 0x68, 0x86, 0x29, 0x92, 0x68, 0x94, 0x61, 0x16, 0x49, 0x68, 0x92, 0x61, 0x94 },
             [sconce] = { 0xB4, 0xE1, 0xD2, 0x78, 0xC9, 0x9C, 0x6C, 0xC6, 0x63, 0x36, 0x39, 0x93, 0x59, 0x56, 0x65, 0x95, 0x6A, 0x9A, 0xA9, 0xA6, 0x87, 0x2D, 0x1E, 0x4B },
              [lefty] = { 0x2E, 0x8D, 0x47, 0x1B, 0xA3, 0x1B, 0x35, 0x72, 0xCA, 0xE4, 0x5C, 0x8D, 0xB8, 0xCA, 0x2E, 0xA3, 0x47, 0x5C, 0xD1, 0x35, 0xD1, 0xE4, 0xB8, 0x72 },
             [righty] = { 0x4E, 0x1D, 0x27, 0x8B, 0x27, 0x53, 0xB1, 0x3A, 0xD8, 0xC5, 0x4E, 0xAC, 0xAC, 0x8B, 0x3A, 0xE2, 0xC5, 0x74, 0x53, 0x1D, 0xD8, 0xE2, 0xB1, 0x74 },
              [hinge] = { 0x66, 0x99, 0x66, 0x99, 0xA5, 0x5A, 0xA5, 0x5A, 0x5A, 0xA5, 0x5A, 0xA5, 0x3C, 0xC3, 0x3C, 0xC3, 0xC3, 0x3C, 0xC3, 0x3C, 0x99, 0x66, 0x99, 0x66 },
           [hedgehog] = { 0x4D, 0x17, 0x2B, 0x8E, 0x17, 0x71, 0xB2, 0x2B, 0xD4, 0x4D, 0x8E, 0xE8, 0x8E, 0x2B, 0xB2, 0xE8, 0xD4, 0x71, 0x17, 0x4D, 0xE8, 0xB2, 0x71, 0xD4 },
               [slab] = { 0x0F, 0x0F, 0x0F, 0x0F, 0x33, 0x33, 0x33, 0x33, 0xCC, 0xCC, 0xCC, 0xCC, 0xAA, 0xAA, 0xAA, 0xAA, 0x55, 0x55, 0x55, 0x55, 0xF0, 0xF0, 0xF0, 0xF0 },
              [cubby] = { 0x5E, 0x3D, 0xA7, 0xCB, 0x67, 0xD3, 0xB9, 0x3E, 0xD9, 0xC7, 0x6E, 0xBC, 0xAD, 0x9B, 0x7A, 0xE6, 0xE5, 0x76, 0x5B, 0x9D, 0xDA, 0xE3, 0xB5, 0x7C },
             [corner] = { 0x8F, 0x4F, 0x1F, 0x2F, 0x3B, 0x37, 0x73, 0xB3, 0xEC, 0xDC, 0xCD, 0xCE, 0xEA, 0xAE, 0xAB, 0xBA, 0x5D, 0xD5, 0x75, 0x57, 0xF4, 0xF8, 0xF2, 0xF1 },
          [checkered] = { 0x96, 0x69, 0x96, 0x69, 0x69, 0x96, 0x69, 0x96, 0x69, 0x96, 0x69, 0x96, 0x69, 0x96, 0x69, 0x96, 0x69, 0x96, 0x69, 0x96, 0x96, 0x69, 0x96, 0x69 },
     [triple_notched] = { 0xB6, 0xE9, 0xD6, 0x79, 0xE9, 0x9E, 0x6D, 0xD6, 0x6B, 0xB6, 0x79, 0x97, 0x79, 0xD6, 0x6D, 0x97, 0x6B, 0x9E, 0xE9, 0xB6, 0x97, 0x6D, 0x9E, 0x6B },
              [stair] = { 0xCF, 0x5F, 0x3F, 0xAF, 0x3F, 0x77, 0xF3, 0xBB, 0xFC, 0xDD, 0xCF, 0xEE, 0xEE, 0xAF, 0xBB, 0xFA, 0xDD, 0xF5, 0x77, 0x5F, 0xFC, 0xFA, 0xF3, 0xF5 },
[triagonally_notched] = { 0x7E, 0xBD, 0xE7, 0xDB, 0xE7, 0xDB, 0xBD, 0x7E, 0xDB, 0xE7, 0x7E, 0xBD, 0xBD, 0xDB, 0x7E, 0xE7, 0xE7, 0x7E, 0xDB, 0xBD, 0xDB, 0xE7, 0xBD, 0x7E },
             [rabbit] = { 0x6F, 0x9F, 0x6F, 0x9F, 0xB7, 0x7B, 0xB7, 0x7B, 0xDE, 0xED, 0xDE, 0xED, 0xBE, 0xEB, 0xBE, 0xEB, 0xD7, 0x7D, 0xD7, 0x7D, 0xF9, 0xF6, 0xF9, 0xF6 },
            [notched] = { 0xEF, 0xDF, 0x7F, 0xBF, 0xBF, 0x7F, 0xF7, 0xFB, 0xFE, 0xFD, 0xDF, 0xEF, 0xFE, 0xEF, 0xBF, 0xFB, 0xDF, 0xFD, 0xF7, 0x7F, 0xFD, 0xFE, 0xFB, 0xF7 },
               [full] = { 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF },
}

-- Shapes able to be combined in at least one rotation together (values table in pairings order numbering):
local POSSIBLE_COMBOS = {
                [air] = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23 },
              [clump] = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22     },
        [hateful_bow] = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19,     21         },
               [step] = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16,         19                 },
            [chevron] = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11,     13, 14,     16                             },
          [triagonal] = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12,         15,                 20             },
               [boot] = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12,         15                                 },
    [triple_diagonal] = { 1, 2, 3, 4, 5, 6, 7, 8, 9,            13,             17, 18                      },
             [sconce] = { 1, 2, 3, 4, 5, 6, 7, 8, 9                                                         },
              [lefty] = { 1, 2, 3, 4, 5, 6, 7,       10                                                     },
             [righty] = { 1, 2, 3, 4, 5, 6, 7,          11                                                  },
              [hinge] = { 1, 2, 3, 4,    6, 7,              12                                              },
           [hedgehog] = { 1, 2, 3, 4, 5,       8,               13                                          },
               [slab] = { 1, 2, 3, 4, 5,                            14                                      },
              [cubby] = { 1, 2, 3, 4,    6, 7                                                               },
             [corner] = { 1, 2, 3, 4, 5                                                                     },
          [checkered] = { 1, 2, 3,             8,                               17                          },
     [triple_notched] = { 1, 2, 3,             8                                                            },
              [stair] = { 1, 2,    4                                                                        },
[triagonally_notched] = { 1, 2,          6                                                                  },
             [rabbit] = { 1, 2, 3                                                                           },
            [notched] = { 1, 2                                                                              },
               [full] = { 1                                                                                 },
}

-- Each shape index with its corresponding complement that when combined in at least
-- one direction with the existing node would make the result add up to a full block
local COMPLEMENTS = {
                [air] = full,
              [clump] = notched,
        [hateful_bow] = rabbit,
               [step] = stair,
            [chevron] = corner,
          [triagonal] = triagonally_notched,
               [boot] = cubby,
    [triple_diagonal] = triple_notched,
             [sconce] = sconce,
              [lefty] = lefty,
             [righty] = righty,
              [hinge] = hinge,
           [hedgehog] = hedgehog,
               [slab] = slab,
              [cubby] = boot,
             [corner] = chevron,
          [checkered] = checkered,
     [triple_notched] = triple_diagonal,
              [stair] = step,
[triagonally_notched] = triagonal,
             [rabbit] = hateful_bow,
            [notched] = clump,
               [full] = air,
}

-- Generate instant lookup option
local POSSIBLE_COMBOS_HASH = {}

for shape_index, compatibles in pairs(POSSIBLE_COMBOS) do
    POSSIBLE_COMBOS_HASH[shape_index] = {}
    for _, comp_shape_index in ipairs(compatibles) do
        -- Flip the array value into a hash map key
        POSSIBLE_COMBOS_HASH[shape_index][comp_shape_index] = true
    end
end

-- Shape strings keyed to their shape indices
local SHAPE_STRINGS = {
     [1] = "air",
     [2] = "clump",
     [3] = "hateful_bow",
     [4] = "step",
     [5] = "chevron",
     [6] = "triagonal",
     [7] = "boot",
     [8] = "triple_diagonal",
     [9] = "sconce",
    [10] = "lefty",
    [11] = "righty",
    [12] = "hinge",
    [13] = "hedgehog",
    [14] = "slab",
    [15] = "cubby",
    [16] = "corner",
    [17] = "checkered",
    [18] = "triple_notched",
    [19] = "stair",
    [20] = "triagonally_notched",
    [21] = "rabbit",
    [22] = "notched",
    [23] = "full",
}

--stylua: ignore end
-- Inverse of the above table
local SHAPE_INDEX_BY_NAME = {}
for shape_index, shape_string in pairs(SHAPE_STRINGS) do
    SHAPE_INDEX_BY_NAME[shape_string] = shape_index
end

-- Build the shape/rotation <-> octant mask lookups.
local SHAPE_DATA_BY_OCTANT_MASK = {} -- Returns { shape_index, facedir_bits } from indexing an octant_mask
-- No two different shapes share any of the same masks.

for shape_index, masks in pairs(OCTANT_MASKS) do
    for i, octant_mask in ipairs(masks) do
        local facedir_bits = i - 1

        local matches = SHAPE_DATA_BY_OCTANT_MASK[octant_mask]
        if not matches then
            matches = {}
            SHAPE_DATA_BY_OCTANT_MASK[octant_mask] = matches
        end
        matches[#matches + 1] = { shape_index = shape_index, facedir_bits = facedir_bits }
    end
end

-- shape_index + facedir_bits -> octant_mask, or nil if unknown
local function get_octant_mask_by_shape_index(shape_index, facedir_bits)
    local masks = OCTANT_MASKS[shape_index]
    local inner_index = (facedir_bits or 0) + 1
    return masks and masks[inner_index]
end

-- octant_mask -> array of every {shape_index, facedir_bits} that matches it
local function get_shape_data(octant_mask)
    return SHAPE_DATA_BY_OCTANT_MASK[octant_mask]
end

-- octant_mask -> the first {shape_index, facedir_bits} that matches it, or nil
local function find_shape_index_by_octant_mask(octant_mask)
    local matches = SHAPE_DATA_BY_OCTANT_MASK[octant_mask]
    return matches and matches[1]
end

local function combine_octant_masks(mask_a, mask_b)
    if band(mask_a, mask_b) ~= 0 then return nil end

    local new_octant_mask = bor(mask_a, mask_b)
    return new_octant_mask, get_shape_data(new_octant_mask)
end

-- Combine two shapes using their integer indices
local function combine_shapes_by_index(shape_index_a, facedir_bits_a, shape_index_b, facedir_bits_b)
    local mask_a = get_octant_mask_by_shape_index(shape_index_a, facedir_bits_a)
    local mask_b = get_octant_mask_by_shape_index(shape_index_b, facedir_bits_b)

    if mask_a and mask_b then return combine_octant_masks(mask_a, mask_b) end
    return nil, nil
end

-- Bitwise operations to check and manipulate filled clumps within an octant mask.
local function has_clump(octant_mask, clump_id)
    return band(octant_mask, lshift(1, clump_id)) ~= 0
end

local function add_clump(octant_mask, clump_id)
    return bor(octant_mask, lshift(1, clump_id))
end

-- 2D shapes eligible for the face-click "nudge" fallback described below.
-- These are the shapes that can occupy either level of placement
local TWO_D_NUDGE_SHAPES = {
    [step] = true,
    [slab] = true,
    [chevron] = true,
    [hateful_bow] = true,
}

-- Nudges an octant bitmask one clump-width in the direction of a clicked
-- face's normal. `face_axis` is "x"/"y"/"z" and `face_positive` is true for
-- the positive direction, false for negative.
--
-- This lets a flat-lying 2D shape (step, slab, chevron, hateful_bow) "slide"
-- toward whichever face got clicked when its own click-derived orientation
-- doesn't merge with the existing shape, before falling back to a blind
-- rotation search.
local function try_nudge_2d(input_mask, face_axis, face_positive)
    local shifted
    if face_axis == "x" then
        shifted = face_positive and rshift(input_mask, 1) or lshift(input_mask, 1)
    elseif face_axis == "y" then
        shifted = face_positive and lshift(input_mask, 4) or rshift(input_mask, 4)
    else -- "z"
        shifted = face_positive and lshift(input_mask, 2) or rshift(input_mask, 2)
    end
    return band(shifted, FULL_OCTANT_MASK)
end

local function add_clump_to_shape(shape_index, facedir_bits, clump_id)
    local octant_mask = get_octant_mask_by_shape_index(shape_index, facedir_bits)
    if not octant_mask or has_clump(octant_mask, clump_id) then return nil end
    local new_octant_mask = add_clump(octant_mask, clump_id)
    return new_octant_mask, get_shape_data(new_octant_mask)
end

-- Clump placement specific
local UPGRADE_TABLE = {}

for shape_index, masks in pairs(OCTANT_MASKS) do
    local by_facedir_bits = {}
    UPGRADE_TABLE[shape_index] = by_facedir_bits

    for i, octant_mask in ipairs(masks) do
        local facedir_bits = i - 1
        local by_clump_id = {}
        by_facedir_bits[facedir_bits] = by_clump_id

        for clump_id = 0, 7 do
            if not has_clump(octant_mask, clump_id) then
                by_clump_id[clump_id] = get_shape_data(add_clump(octant_mask, clump_id))
            end
        end
    end
end

-- Maps a face's normal axis to the two axes that span that face's plane,
-- in a fixed order. This order must stay consistent wherever it's used.
local AXIS_SQUARE_ORDER = {
    y = { "x", "z" },
    x = { "y", "z" },
    z = { "x", "y" },
}

-- Identifies the clicked flat face and checks if it landed on the block's outer bound.
local function get_clicked_face_segment_details(raycast_pointed)
    -- `under` is the clicked block; `intersection_point` is the raycast hit's global
    -- fine coordinates. Subtracting gives the hit point relative to the block's center.
    local local_pos = vector.subtract(raycast_pointed.intersection_point, raycast_pointed.under)
    local intersection_normal = raycast_pointed.intersection_normal

    local axis_of_clicked_face_normal
    local normal_points_positive

    -- Identify which of the flat, axis-aligned nodebox sides the player clicked.
    for _, axis in ipairs({ "y", "x", "z" }) do
        if math.abs(intersection_normal[axis]) > 0.5 then
            -- Record the axis of the clicked face ("y", "x", or "z")
            axis_of_clicked_face_normal = axis
            -- True if the face points up/east/north (1), false if down/west/south (-1)
            normal_points_positive = (intersection_normal[axis] > 0)
            break
        end
    end

    -- Check if the click landed on the outer edge of a standard block
    local epsilon = 0.001
    local is_outer_boundary = true

    if axis_of_clicked_face_normal then
        -- A node's center is at 0 locally, with its bounds being 0.5 out from that in any axis direction.
        local expected_edge_position = normal_points_positive and 0.5 or -0.5
        local distance_from_edge = math.abs(local_pos[axis_of_clicked_face_normal] - expected_edge_position)

        -- If the click is at standard node bounds, you've clicked an outer portion
        is_outer_boundary = (distance_from_edge < epsilon)
    end

    return axis_of_clicked_face_normal, normal_points_positive, is_outer_boundary, local_pos
end

-- Resolves octant coordinate from hit face normal/quadrant to return clump ID
local function get_octant_clump_id(dominant_axis, is_positive, local_pos)
    local sx, sy = AXIS_SQUARE_ORDER[dominant_axis][1], AXIS_SQUARE_ORDER[dominant_axis][2]

    local coord = {}
    coord[dominant_axis] = is_positive and 1 or -1
    coord[sx] = local_pos[sx] > 0 and 1 or -1
    coord[sy] = local_pos[sy] > 0 and 1 or -1

    local digit_x = coord.x > 0 and 1 or 0
    local digit_y = coord.y > 0 and 1 or 0
    local digit_z = coord.z > 0 and 1 or 0

    return CLUMP_IDS_BY_BINARY_XYZ_OFFSETS[digit_x * 4 + digit_y * 2 + digit_z]
end

-- Maps colorfacedir indices (0-7) to extended palette indices that match in color value
local PALETTE_8_TO_256 = {
    [0] = 240, -- #FFFFFF
    [1] = 96, -- #FF0000
    [2] = 98, -- #FF8000
    [3] = 100, -- #FFFF00
    [4] = 104, -- #00FF00
    [5] = 108, -- #00FFFF
    [6] = 112, -- #0000FF
    [7] = 114, -- #8000FF
}

-- Maps colorfacedir indices (0-7) to colorwallmounted palette indices that match in color value
local PALETTE_8_TO_32 = {
    [0] = 0, -- #FFFFFF
    [1] = 8, -- #FF0000
    [2] = 9, -- #FF8000
    [3] = 10, -- #FFFF00
    [4] = 11, -- #00FF00
    [5] = 12, -- #00FFFF
    [6] = 13, -- #0000FF
    [7] = 14, -- #8000FF
}

-- Helper to determine the correct param2 for a full block based on its paramtype2
local function get_full_block_color_param2(node_name, color_index)
    local def = core.registered_nodes[node_name]
    if def and def.paramtype2 == "colorwallmounted" then
        local palette = PALETTE_8_TO_32[color_index] or color_index
        return lshift(palette, 3)
    end
    return PALETTE_8_TO_256[color_index] or color_index
end

-- Upgrade an sub-block by placing one clump inside of an empty section,
-- or upgrade a neighboring block if that fails,
-- or place on an empty neighboring space if that fails,
-- or disallow placement if that also fails.
local function try_merge_clump(itemstack, placer, full_block_name, pointed, is_neighbor_retry)
    -- Use the passed 'pointed' data instead of generating a new raycast here
    if not (pointed and pointed.intersection_point and pointed.intersection_normal) then return nil end

    local dominant_axis, is_positive, is_outer_boundary, local_pos = get_clicked_face_segment_details(pointed)

    -- If it's an outer boundary, we return nil so shared_on_place can try the 'above' block.
    -- Skip this on a neighbor retry -- see the note on is_neighbor_retry above.
    if is_outer_boundary and not is_neighbor_retry then return nil end

    local pos_under = pointed.under
    local current_node = core.get_node(pos_under)
    local current_sub_block = sbz_sub_blocks._shape_info[current_node.name]
    if not current_sub_block or current_sub_block.base ~= full_block_name then return nil end

    local current_shape_index = SHAPE_INDEX_BY_NAME[current_sub_block.shape]
    local clump_id = get_octant_clump_id(dominant_axis, is_positive, local_pos)
    local facedir = current_node.param2 % 32
    local color_bits = current_node.param2 - facedir

    local upgrade_matches = current_shape_index
        and UPGRADE_TABLE[current_shape_index][facedir]
        and UPGRADE_TABLE[current_shape_index][facedir][clump_id]
    local upgrade_match = upgrade_matches and upgrade_matches[1]
    local upgraded_shape_index = upgrade_match and upgrade_match.shape_index
    local upgraded_facedir_bits = upgrade_match and upgrade_match.facedir_bits

    local upgraded_shape_string = upgraded_shape_index and SHAPE_STRINGS[upgraded_shape_index]
    if not upgraded_shape_string then return nil end

    local target_node_name
    local new_facedir_bits

    if upgraded_shape_string == "full" then
        target_node_name = current_sub_block.base
        local color_index = rshift(color_bits, 5)

        -- Remap param2 with the correct color palette based on target block's paramtype2
        new_facedir_bits = get_full_block_color_param2(target_node_name, color_index)
    else
        target_node_name = current_sub_block.base .. "_" .. upgraded_shape_string
        new_facedir_bits = upgraded_facedir_bits + color_bits
    end

    core.swap_node(pos_under, { name = target_node_name, param2 = new_facedir_bits })
    play_place_sound(target_node_name, pos_under)
    if not core.is_creative_enabled(placer:get_player_name()) then itemstack:take_item() end
    return itemstack
end

local function resolve_facing_mode(shape_string, shape_info)
    if shape_info and shape_info.facing_mode then return shape_info.facing_mode end
    return rotation.resolve_facing_mode(shape_string)
end

local function resolve_rotation_offset(shape_string, shape_info)
    if shape_info and shape_info.rotation_offset then return shape_info.rotation_offset end
    return sbz_sub_blocks.default_rotation_offsets[shape_string] or 0
end

local function try_merge_shape(itemstack, placer, full_block_name, pointed, is_neighbor_retry)
    if not (pointed and pointed.intersection_point and pointed.intersection_normal) then return nil end

    -- Check if the clicked face is an outer boundary of the block space, and note the
    -- clicked face's own axis/sign for the 2D nudge fallback further down
    local click_face_axis, click_face_positive, is_outer_boundary = get_clicked_face_segment_details(pointed)

    -- Reject outer boundary clicks (delegating to 'above' placement) unless retrying a neighbor
    if is_outer_boundary and not is_neighbor_retry then return nil end

    -- Identify the target block in the world and ensure it's a matching sub-block material
    local pos_under = pointed.under
    local current_node = core.get_node(pos_under)
    local current_sub_block = sbz_sub_blocks._shape_info[current_node.name]
    if not current_sub_block or current_sub_block.base ~= full_block_name then return nil end

    -- Identify the incoming item and ensure it's a matching sub-block material
    local incoming_sub_block = sbz_sub_blocks._shape_info[itemstack:get_name()]
    if not incoming_sub_block or incoming_sub_block.base ~= full_block_name then return nil end

    -- Look up shape indices for both the existing and incoming sub-blocks
    local current_shape_index = SHAPE_INDEX_BY_NAME[current_sub_block.shape]
    local incoming_shape_index = SHAPE_INDEX_BY_NAME[incoming_sub_block.shape]

    -- Extract rotation and color data from the existing block early for the fast-track
    local current_facedir = current_node.param2 % 32
    local color_bits = current_node.param2 - current_facedir
    local current_mask = get_octant_mask_by_shape_index(current_shape_index, current_facedir)
    if not current_mask then return nil end

    -- Exact complements add up to a full block right away
    if COMPLEMENTS[current_shape_index] == incoming_shape_index then
        -- Auto-snap to full block, bypassing all click-rotation and nudge logic
        local color_index = rshift(color_bits, 5)
        local new_color = get_full_block_color_param2(full_block_name, color_index)

        core.swap_node(pos_under, { name = full_block_name, param2 = new_color })
        play_place_sound(full_block_name, pos_under)

        if not core.is_creative_enabled(placer:get_player_name()) then itemstack:take_item() end

        return itemstack
    end

    -- Fast reject if the two shape types are entirely incompatible in any rotation
    local possible = current_shape_index and POSSIBLE_COMBOS_HASH[current_shape_index]
    if not (possible and incoming_shape_index and possible[incoming_shape_index]) then return nil end

    -- Calculate the intended orientation (facedir) for the incoming shape based on the player's click
    local incoming_facing_mode = resolve_facing_mode(incoming_sub_block.shape, incoming_sub_block)
    local rotation_pointed = pointed.original_pointed or pointed
    local click_facedir = rotation.raycast_facedir(rotation_pointed, incoming_facing_mode)
    if not click_facedir then return nil end

    local incoming_rotation_offset = resolve_rotation_offset(incoming_sub_block.shape, incoming_sub_block)
    local base_facedir = rotation.apply_rotation_offset(click_facedir, incoming_rotation_offset)

    -- Convert the incoming shape to an octant mask. Priority dynamically shifts depending on
    -- whether this is an inner click (base first) or an outer boundary merge (nudge first).
    local combined_mask, matches
    local base_incoming_mask = get_octant_mask_by_shape_index(incoming_shape_index, base_facedir)

    if base_incoming_mask then
        -- Evaluate if a nudge is valid for this shape and orientation
        local nudged_mask = nil
        if TWO_D_NUDGE_SHAPES[incoming_shape_index] then
            local base_normal = rotation.get_facedir_normal(base_facedir)
            local clicked_normal = (click_face_positive and "+" or "-") .. string.upper(click_face_axis)
            if base_normal == clicked_normal then
                nudged_mask = try_nudge_2d(base_incoming_mask, click_face_axis, click_face_positive)
            end
        end

        -- Execute the priority order based on click context
        if is_outer_boundary and nudged_mask then
            -- Base mask targets the opposite side. Prioritize nudge.
            local mask, match = combine_octant_masks(current_mask, nudged_mask)
            if mask and match then
                combined_mask, matches = mask, match
            end

            -- Fallback to base
            if not combined_mask then
                mask, match = combine_octant_masks(current_mask, base_incoming_mask)
                if mask and match then
                    combined_mask, matches = mask, match
                end
            end
        else
            -- No outer-boundary nudge to prefer here. Prioritize base.
            local mask, match = combine_octant_masks(current_mask, base_incoming_mask)
            if mask and match then
                combined_mask, matches = mask, match
            end

            -- Fallback to nudge
            if not combined_mask and nudged_mask then
                mask, match = combine_octant_masks(current_mask, nudged_mask)
                if mask and match then
                    combined_mask, matches = mask, match
                end
            end
        end
    end

    -- Fall back to rotation search (if neither priority produced a match)
    if not combined_mask then
        local rotation_order = rotation.get_rotation_check_order(base_facedir)
        -- Index 1 is base_facedir itself, already tried above -- skip it here
        for i = 2, #rotation_order do
            local candidate_facedir = rotation_order[i]
            local incoming_mask = get_octant_mask_by_shape_index(incoming_shape_index, candidate_facedir)

            if incoming_mask then
                local mask, match = combine_octant_masks(current_mask, incoming_mask)
                if mask and match then
                    combined_mask, matches = mask, match
                    break
                end
            end
        end
    end

    -- Reject if no rotation (or nudge) of the incoming shape produced a valid combination
    if not (combined_mask and matches) then return nil end

    -- Retrieve the resulting combined shape and its required rotation
    local result = matches[1]
    local result_shape_string = SHAPE_STRINGS[result.shape_index]
    if not result_shape_string then return nil end

    -- Resolve final node name and param2 data, preserving color and handling full-block conversions
    local target_node_name
    local new_facedir_bits

    if result_shape_string == "full" then
        target_node_name = current_sub_block.base
        local color_index = rshift(color_bits, 5)
        new_facedir_bits = get_full_block_color_param2(target_node_name, color_index)
    else
        target_node_name = current_sub_block.base .. "_" .. result_shape_string
        new_facedir_bits = result.facedir_bits + color_bits
    end

    -- Replace the existing block in the world with the newly merged shape
    core.swap_node(pos_under, { name = target_node_name, param2 = new_facedir_bits })
    play_place_sound(target_node_name, pos_under)

    -- Consume the item from the player's inventory if not in creative mode
    if not core.is_creative_enabled(placer:get_player_name()) then itemstack:take_item() end

    -- Return the updated itemstack to indicate successful placement
    return itemstack
end

return {
    BINARY_XYZ_OFFSETS_BY_CLUMP_IDS = BINARY_XYZ_OFFSETS_BY_CLUMP_IDS, -- clump_id -> xyz bits
    CLUMP_IDS_BY_BINARY_XYZ_OFFSETS = CLUMP_IDS_BY_BINARY_XYZ_OFFSETS, --  xyz bits -> clump_id

    SHAPE_STRINGS = SHAPE_STRINGS, -- shape index -> shape string
    SHAPE_INDEX_BY_NAME = SHAPE_INDEX_BY_NAME, -- shape string -> shape index
    AXIS_SQUARE_ORDER = AXIS_SQUARE_ORDER, -- mapping the two axes that span that face's plane
    PALETTE_8_TO_256 = PALETTE_8_TO_256, -- extended palette index equivalents for colorfacedir indices
    OCTANT_MASKS_BY_SHAPE = OCTANT_MASKS, -- shape_index -> { octant_mask_0, octant_mask_1, ... } or nil
    SHAPE_DATA_BY_OCTANT_MASK = SHAPE_DATA_BY_OCTANT_MASK, -- octant_mask -> { { shape_index, facedir_bits }, ... } or nil

    -- Index-based functions (use SHAPE_STRINGS and SHAPE_INDEX_BY_NAME to convert to/from shape strings if needed or desired)
    get_octant_mask_by_shape_index = get_octant_mask_by_shape_index, -- by shape index and facedir_bits (optionally)
    find_shape_indices_by_octant_mask = get_shape_data, -- octant_mask -> { { shape_index, facedir_bits }, ... } or nil
    find_shape_index_by_octant_mask = find_shape_index_by_octant_mask, -- octant_mask -> { shape_index, facedir_bits } or nil
    combine_shapes_by_index = combine_shapes_by_index, -- params: shape_index_a, facedir_bits_a, shape_index_b, facedir_bits_b
    add_clump_to_shape = add_clump_to_shape, -- params: shape_index, facedir_bits, clump_id

    -- Used in sbz_sub_blocks/register.lua
    try_merge_clump = try_merge_clump, -- itemstack, placer, full_block_name, pointed, is_neighbor_retry -> itemstack or nil
    try_merge_shape = try_merge_shape, -- itemstack, placer, full_block_name, pointed, is_neighbor_retry -> itemstack or nil
}
