-- Rotation logic needed for placement and merge functionality to work right (and intuitively).

-- Define rotation axes as integer indices for fast array lookups
local P_X, P_Y, P_Z = 1, 2, 3
local M_X, M_Y, M_Z = 4, 5, 6
local X180, Y180, Z180 = 7, 8, 9

--TODO: Implement a screw-driver replacement using this LUT
--stylua: ignore

-- Key the input param2 with the output param2 if a particular rotation is applied to it
-- (really just the facedir bits of param2, color bits ignored for this chart)
sbz_sub_blocks.facedir_axis_rotation = {
-- start     +X,  +Y,  +Z,  -X,  -Y,  -Z, X180, Y180, Z180
    [0]  = {  4,   1,  16,   8,   3,  12,   22,    2,   20 },
    [1]  = {  5,   2,  17,   9,   0,  13,   23,    3,   21 },
    [2]  = {  6,   3,  18,  10,   1,  14,   20,    0,   22 },
    [3]  = {  7,   0,  19,  11,   2,  15,   21,    1,   23 },
    [4]  = { 22,  13,   5,   0,  19,   7,    8,   10,    6 },
    [5]  = { 23,  14,   6,   1,  16,   4,    9,   11,    7 },
    [6]  = { 20,  15,   7,   2,  17,   5,   10,    8,    4 },
    [7]  = { 21,  12,   4,   3,  18,   6,   11,    9,    5 },
    [8]  = {  0,  17,  11,  22,  15,   9,    4,    6,   10 },
    [9]  = {  1,  18,   8,  23,  12,  10,    5,    7,   11 },
    [10] = {  2,  19,   9,  20,  13,  11,    6,    4,    8 },
    [11] = {  3,  16,  10,  21,  14,   8,    7,    5,    9 },
    [12] = { 13,   9,   0,  15,   7,  20,   14,   18,   16 },
    [13] = { 14,  10,   1,  12,   4,  21,   15,   19,   17 },
    [14] = { 15,  11,   2,  13,   5,  22,   12,   16,   18 },
    [15] = { 12,   8,   3,  14,   6,  23,   13,   17,   19 },
    [16] = { 19,   5,  20,  17,  11,   0,   18,   14,   12 },
    [17] = { 16,   6,  21,  18,   8,   1,   19,   15,   13 },
    [18] = { 17,   7,  22,  19,   9,   2,   16,   12,   14 },
    [19] = { 18,   4,  23,  16,  10,   3,   17,   13,   15 },
    [20] = { 10,  23,  12,   6,  21,  16,    2,   22,    0 },
    [21] = { 11,  20,  13,   7,  22,  17,    3,   23,    1 },
    [22] = {  8,  21,  14,   4,  23,  18,    0,   20,    2 },
    [23] = {  9,  22,  15,   5,  20,  19,    1,   21,    3 },
} -- Example Usage:
--[[
-- Rotate 90 degrees around +X axis (from +X, facing origin: rotate clockwise).
local new_facedir = sbz_sub_blocks.facedir_axis_rotation[current_facedir][P_X]
--]]

-- Basic data meaning for what the facedir param2 bits represent
-- (for reference when thinking about it in terms of uv mapping).
-- `up` and `right` refer to the reference face's local meanings
local FACEDIR_ORIENTATION = {
    -- reference face on +Y (top)
    [0]  = { normal="+Y", up="+Z", right="+X" },
    [1]  = { normal="+Y", up="+X", right="-Z" },
    [2]  = { normal="+Y", up="-Z", right="-X" },
    [3]  = { normal="+Y", up="-X", right="+Z" },

    -- reference face on +Z (south side)
    [4]  = { normal="+Z", up="-Y", right="+X" },
    [5]  = { normal="+Z", up="+X", right="+Y" },
    [6]  = { normal="+Z", up="+Y", right="-X" },
    [7]  = { normal="+Z", up="-X", right="-Y" },

    -- reference face on -Z (north side)
    [8]  = { normal="-Z", up="+Y", right="+X" },
    [9]  = { normal="-Z", up="+X", right="-Y" },
    [10] = { normal="-Z", up="-Y", right="-X" },
    [11] = { normal="-Z", up="-X", right="+Y" },

    -- reference face on +X (west side)
    [12] = { normal="+X", up="+Z", right="-Y" },
    [13] = { normal="+X", up="-Y", right="-Z" },
    [14] = { normal="+X", up="-Z", right="+Y" },
    [15] = { normal="+X", up="+Y", right="+Z" },

    -- reference face on -X (east side)
    [16] = { normal="-X", up="+Z", right="+Y" },
    [17] = { normal="-X", up="+Y", right="-Z" },
    [18] = { normal="-X", up="-Z", right="-Y" },
    [19] = { normal="-X", up="-Y", right="+Z" },

    -- reference face on -Y (bottom)
    [20] = { normal="-Y", up="+Z", right="-X" },
    [21] = { normal="-Y", up="-X", right="-Z" },
    [22] = { normal="-Y", up="-Z", right="+X" },
    [23] = { normal="-Y", up="+X", right="+Z" },
}

local function axis_str(axis, sign)
    if axis == "x" then
        return sign == 1 and "+X" or "-X"
    elseif axis == "y" then
        return sign == 1 and "+Y" or "-Y"
    else -- "z"
        return sign == 1 and "+Z" or "-Z"
    end
end

local function local_rot_to_up_right(local_rot, u_axis, u_sign, v_axis, v_sign)
    -- Pattern matches FACEDIR_ORIENTATION for +Y:
    -- 0: up = +v, right = +u
    -- 1: up = +u, right = -v
    -- 2: up = -v, right = -u
    -- 3: up = -u, right = +v
    if local_rot == 0 then
        return axis_str(v_axis, v_sign), axis_str(u_axis, u_sign)
    elseif local_rot == 1 then
        return axis_str(u_axis, u_sign), axis_str(v_axis, -v_sign)
    elseif local_rot == 2 then
        return axis_str(v_axis, -v_sign), axis_str(u_axis, -u_sign)
    else -- 3
        return axis_str(u_axis, -u_sign), axis_str(v_axis, v_sign)
    end
end

local function find_facedir(normal, up, right)
    for facedir, ori in pairs(FACEDIR_ORIENTATION) do
        if ori.normal == normal and ori.up == up and ori.right == right then
            return facedir
        end
    end
    return nil
end

-- Returns the reference-face normal ("+X", "-Y", etc.) for a given facedir
-- value.  This is to check whether a placement lies flat or upright against a face
local function get_facedir_normal(facedir)
    local orientation = FACEDIR_ORIENTATION[facedir]
    return orientation and orientation.normal
end

--------------------------------------------------------------------------
-- W/U/V axis frame
--
-- W is whichever world axis is "dominant" for a given context -- for
-- placement, the clicked face's outward normal. U and V are the other two
-- axes, in a fixed order, so code that needs "the other two axes" doesn't
-- have to re-derive them every time:
--
--   W = +X  ->  U = +Z,  V = +Y
--   W = +Y  ->  U = +X,  V = +Z
--   W = +Z  ->  U = -X,  V = +Y
--   W = -X  ->  U = -Z,  V = +Y
--   W = -Y  ->  U = +X,  V = -Z
--   W = -Z  ->  U = +X,  V = +Y
--
-- This lines up with FACEDIR_ORIENTATION's own convention (up x right =
-- normal, i.e. V x U = W cyclically): every W/U/V triple above is exactly
-- the (normal, up, right) triple of one specific facedir value. That's
-- verified below at load time, and each entry is annotated with which
-- facedir it corresponds to.
--stylua: ignore
local WUV_FRAME_BY_NORMAL = {
    [P_X] = { u = P_Z, v = P_Y }, -- facedir 15
    [P_Y] = { u = P_X, v = P_Z }, -- facedir 0
    [P_Z] = { u = M_X, v = P_Y }, -- facedir 6
    [M_X] = { u = M_Z, v = P_Y }, -- facedir 17
    [M_Y] = { u = P_X, v = M_Z }, -- facedir 22
    [M_Z] = { u = P_X, v = P_Y }, -- facedir 8
}

local AXIS_ENUM_TO_STR = {
    [P_X] = "+X", [P_Y] = "+Y", [P_Z] = "+Z",
    [M_X] = "-X", [M_Y] = "-Y", [M_Z] = "-Z",
}

local STR_TO_AXIS_ENUM = {
    ["+X"] = P_X, ["+Y"] = P_Y, ["+Z"] = P_Z,
    ["-X"] = M_X, ["-Y"] = M_Y, ["-Z"] = M_Z,
}

local AXIS_NEGATE = {
    [P_X] = M_X, [P_Y] = M_Y, [P_Z] = M_Z,
    [M_X] = P_X, [M_Y] = P_Y, [M_Z] = P_Z,
}

-- Sanity-check WUV_FRAME_BY_NORMAL against FACEDIR_ORIENTATION at load
-- time (normal = W, up = V, right = U), and cache the matching facedir.
for w, uv in pairs(WUV_FRAME_BY_NORMAL) do
    local facedir = find_facedir(AXIS_ENUM_TO_STR[w], AXIS_ENUM_TO_STR[uv.v], AXIS_ENUM_TO_STR[uv.u])
    assert(
        facedir,
        "sbz_sub_blocks: WUV_FRAME_BY_NORMAL entry for W=" .. AXIS_ENUM_TO_STR[w] .. " has no matching facedir"
    )
    uv.facedir = facedir
end

--------------------------------------------------------------------------
-- Merge-compatibility rotation-check order
--
-- When trying to merge two shapes, I didn't want to just test bitmasks in
-- the sequence of facedir values 0-23 because that felt lame and arbitrary.
-- So here I'm going with a sort of "righty tighty" approach to rotating them
-- in such a way that it makes more intuitive sense to a player and still
-- guarantees that all 24 orientations will be tried.
--
--   START, W, W, W, U, V, V, V, W, U, U, U,
--   W, V, V, V, W, U, U, U, V, W, W, W
--stylua: ignore
local ROTATION_ORDER_RECIPE = {
    "W", "W", "W",
    "U", "V", "V", "V",
    "W", "U", "U", "U",
    "W", "V", "V", "V",
    "W", "U", "U", "U",
    "V", "W", "W", "W",
}

-- Applies one recipe step to a local (w, u, v) frame. Turning about the
-- named axis leaves that axis fixed and rotates the other two into each
-- other, using the same handedness as FACEDIR_ORIENTATION (V x U = W
-- cyclically: also U x W = V, and W x V = U).
local function step_frame(op, w, u, v)
    if op == "W" then
        return w, v, AXIS_NEGATE[u]
    elseif op == "U" then
        return AXIS_NEGATE[v], u, w
    else -- "V"
        return u, AXIS_NEGATE[w], v
    end
end

-- ROTATION_CHECK_ORDER[start_facedir + 1] is an array of all 24 facedir
-- values, walk-ordered, starting with start_facedir itself. Precomputed
-- once at load time (one table per possible starting facedir) so looking
-- it up at merge time is a plain array index, no per-call math.
local ROTATION_CHECK_ORDER = {}
for start_facedir = 0, 23 do
    local ori = FACEDIR_ORIENTATION[start_facedir]
    local w = STR_TO_AXIS_ENUM[ori.normal]
    local u = STR_TO_AXIS_ENUM[ori.right]
    local v = STR_TO_AXIS_ENUM[ori.up]

    local order = { start_facedir }
    for _, op in ipairs(ROTATION_ORDER_RECIPE) do
        w, u, v = step_frame(op, w, u, v)
        local facedir = find_facedir(AXIS_ENUM_TO_STR[w], AXIS_ENUM_TO_STR[v], AXIS_ENUM_TO_STR[u])
        assert(facedir, "sbz_sub_blocks: rotation-order walk produced an orientation with no matching facedir")
        order[#order + 1] = facedir
    end

    assert(#order == 24, "sbz_sub_blocks: rotation-order walk did not produce 24 entries")
    local seen = {}
    for _, facedir in ipairs(order) do
        assert(not seen[facedir], "sbz_sub_blocks: rotation-order walk produced a duplicate facedir")
        seen[facedir] = true
    end

    ROTATION_CHECK_ORDER[start_facedir + 1] = order
end

-- Returns the 24-entry walk-ordered facedir list starting at start_facedir.
-- Do not mutate the returned array -- it's the shared precomputed table.
local function get_rotation_check_order(start_facedir)
    return ROTATION_CHECK_ORDER[start_facedir + 1]
end

-- Per-shape rotation offset (90-degree steps), applied game-wide unless a
-- sbz_sub_blocks.register call overrides it via reg_def.rotation_offsets.
sbz_sub_blocks.default_rotation_offsets = {
    corner = 1,
    notched = 1,
    clump = 3,
    hinge = 0,
    chevron = 1,
    checkered = 0,
    sconce = 0,
    boot = 0,
    cubby = 3,
    hateful_bow = 0,
    hedgehog = 0,
    triple_diagonal = 0,
    triple_notched = 2,
    triagonal = 3,
    triagonally_notched = 1,
    lefty = 2,
    righty = 0,
    rabbit = 1,
    step = 2,
}

-- true if the shape fits into a corner
-- rather than being flat-on like `stair`
sbz_sub_blocks.default_corner_style = {
    corner = true,
    notched = true,
    clump = true,
    hinge = true,
    chevron = true,
    checkered = true,
    sconce = true,
    boot = true,
    cubby = false, -- Yeah, I know it's diagonally symmetric, but nah.
    hateful_bow = true,
    hedgehog = true,
    triple_diagonal = true,
    triple_notched = true,
    triagonal = true,
    triagonally_notched = true,
    lefty = true,
    righty = true,
    rabbit = true,
    -- Left as flat-on (false/unset): slab, stair, chevron, step
}

sbz_sub_blocks.default_facing_modes = {
    corner              = "corner",
    notched             = "corner",
    clump               = "corner",
    hinge               = "corner",
    chevron             = "corner",
    checkered           = "corner",
    sconce              = "corner",
    boot                = "corner",
    hateful_bow         = "corner",
    hedgehog            = "corner",
    triple_diagonal     = "corner",
    triple_notched      = "corner",
    triagonal           = "corner",
    triagonally_notched = "corner",
    lefty               = "corner",
    righty              = "corner",
    rabbit              = "corner",
    cubby               = "side",
    stair               = "side",
    step                = "side",
    slab                = "slab",
}

local function resolve_facing_mode(shape, corner_style)
    if shape == "slab" then return "slab" end
    if corner_style == nil then
        return sbz_sub_blocks.default_facing_modes[shape] or "side"
    end
    return corner_style and "corner" or "side"
end

-- Facedir groups 0-3 / 20-23 both mean "upright" vs "upside-down"; the
-- upside-down group starts at param2's facedir bits value 20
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

-- Flips a facedir (0-3) upside-down via the axis-rotation table:
-- rotates 180° around Z for facings 0/2, or around X for 1/3.
local function flip_upside_down(param2)
    local flip_axis = (param2 % 2 == 0) and Z180 or X180
    return sbz_sub_blocks.facedir_axis_rotation[param2][flip_axis]
end

sbz_sub_blocks.enable_smart_placement = true

-- Raycast-derived placement rotation.
--
-- Facing comes from *where on the clicked face* the player clicked, not
-- from camera direction. `facing_mode` (set per-shape at registration)
-- controls how the click position maps to a facedir:
--   "corner" - corner-fitting shapes: facing = clicked quadrant (diagonal)
--   "side"   - axis-aligned shapes: facing = clicked side (cardinal)
--   "flat"   - like "side", but a dead-center click lays it flush instead
--   "slab"   - a center click lies flat against the clicked face (still
--              rotated by the diagonal quadrant clicked); an outer click
--              stands the slab upright against whichever adjacent face
--              that quadrant points toward, so you can build a wall
--              straight up just by clicking carefully near an edge

-- How close to face-center still counts as "centered" for flush placement.
local CENTER_EPSILON = 0.15

-- How far from face-center still counts as "centered" for slab flat-lay
-- placement; beyond this radius (in both axes) the slab stands up instead.
local SLAB_CENTER_RADIUS = 0.25

-- +/-1 (0 treated as positive) so quadrant math never zeroes out.
local function sign(n)
    return (n < 0) and -1 or 1
end

-- Axis ("x"/"y"/"z") and sign of the clicked face, from its normal.
local function dominant_face_axis(normal)
    local ax, ay, az = math.abs(normal.x), math.abs(normal.y), math.abs(normal.z)
    if ay >= ax and ay >= az then return "y", sign(normal.y) end
    if ax >= az then return "x", sign(normal.x) end
    return "z", sign(normal.z)
end

-- Base facedir values per normal axis and sign
local FACE_BASE_FACEDIR = {
    y = { [1] = 0,  [-1] = 20 },
    z = { [1] = 4,  [-1] = 8  },
    x = { [1] = 12, [-1] = 16 }
}

-- Extracts local 2D coordinates on the face based on the required quadrants
-- Correct Luanti axis mapping:
-- +X = East, -X = West
-- +Z = North, -Z = South

local function get_local_uv(offset, face_axis, face_sign)
    -- +Y (top): u = +X (east), v = +Z (north)
    if face_axis == "y" then
        if face_sign == 1 then
            return offset.x, offset.z, "x", 1, "z", 1
        else
            -- -Y (bottom)
            return offset.x, -offset.z, "x", -1, "z", 1
        end
    end

    -- +Z (north face): u = +X (east), v = -Y (down)
    if face_axis == "z" then
        if face_sign == 1 then
            return offset.x, -offset.y, "x", 1, "y", -1
        else
            -- -Z (south face): u = +X (east), v = +Y (up)
            return offset.x, offset.y, "x", 1, "y", 1
        end
    end

    -- +X (east face): u = -Z (south), v = -Y (down)
    if face_axis == "x" then
        if face_sign == 1 then
            return -offset.z, -offset.y, "z", -1, "y", -1
        else
            -- -X (west face): u = +Z (north), v = -Y (down)
            return offset.z, -offset.y, "z", 1, "y", -1
        end
    end
end

-- Corner shapes use a direct quadrant to facedir (0-3) mapping.
local CORNER_QUADRANT_IDX = {
    [1] = { [1] = 0, [-1] = 1 },
    [-1] = { [1] = 3, [-1] = 2 },
}

-- Returns 0-3 rotation index for corner placement
local function get_corner_rotation(u, v)
    return CORNER_QUADRANT_IDX[sign(u)][sign(v)]
end

-- Returns 0-3 rotation index for side/cardinal placement
local function get_side_rotation(u, v)
    if math.abs(u) > math.abs(v) then
        return sign(u) > 0 and 1 or 3
    else
        return sign(v) > 0 and 0 or 2
    end
end

-- Returns 0-3 rotation index, supporting flush center placement
local function get_flat_rotation(u, v)
    if math.abs(u) < CENTER_EPSILON and math.abs(v) < CENTER_EPSILON then
        return 0 -- Default flush/center orientation
    end
    return get_side_rotation(u, v)
end

-- Returns true if local face coordinates (u, v) fall within the "center"
-- region a slab should lie flat in, rather than stand upright.
local function is_slab_center_click(u, v)
    return math.abs(u) < SLAB_CENTER_RADIUS and math.abs(v) < SLAB_CENTER_RADIUS
end

local AXIS_UNIT_VECTOR = {
    x = { 1, 0, 0 },
    y = { 0, 1, 0 },
    z = { 0, 0, 1 },
}

local function axis_to_vec(axis, axis_sign)
    local v = AXIS_UNIT_VECTOR[axis]
    return { v[1] * axis_sign, v[2] * axis_sign, v[3] * axis_sign }
end

local function vec_cross(a, b)
    return {
        a[2] * b[3] - a[3] * b[2],
        a[3] * b[1] - a[1] * b[3],
        a[1] * b[2] - a[2] * b[1],
    }
end

local function vec_to_axis_sign(v)
    if v[1] ~= 0 then return "x", (v[1] > 0 and 1 or -1) end
    if v[2] ~= 0 then return "y", (v[2] > 0 and 1 or -1) end
    return "z", (v[3] > 0 and 1 or -1)
end

-- Given a chosen normal and "up" axis/sign, derives the "right" axis/sign
-- that completes a proper right-handed frame (normal = normal x up... more
-- precisely right = normal x up, matching the up x right = normal
-- convention every entry in FACEDIR_ORIENTATION follows).
local function right_from_normal_and_up(normal_axis, normal_sign, up_axis, up_sign)
    return vec_to_axis_sign(vec_cross(
        axis_to_vec(normal_axis, normal_sign),
        axis_to_vec(up_axis, up_sign)
    ))
end

-- Facedir from the raycast hit point, or nil if intersection data is
-- missing; caller is responsible for failing loudly on nil.
local function raycast_facedir(pointed_thing, facing_mode)
    local under = pointed_thing.under
    local hit = pointed_thing.intersection_point
    local normal = pointed_thing.intersection_normal
    if not (under and hit and normal) then return nil end

    local offset = {
        x = hit.x - under.x,
        y = hit.y - under.y,
        z = hit.z - under.z,
    }

    local face_axis, face_sign = dominant_face_axis(normal)

    -- Get local 2D coords and their axis/sign mapping
    local u, v, u_axis, u_sign, v_axis, v_sign =
        get_local_uv(offset, face_axis, face_sign)

    local up, right, axis_str_val

    if facing_mode == "slab" then
        if is_slab_center_click(u, v) then
            -- Center click: lie flat against the clicked face, still
            -- rotated according to the diagonal quadrant clicked.
            local local_rot = get_corner_rotation(u, v)
            up, right = local_rot_to_up_right(local_rot, u_axis, u_sign, v_axis, v_sign)
            axis_str_val = axis_str(face_axis, face_sign)
        else
            -- Outer click: stand upright on the side of the diagonal quadrant clicked
            local target_axis, target_sign
            if math.abs(u) > math.abs(v) then
                target_axis, target_sign = u_axis, -u_sign * sign(u)
            else
                target_axis, target_sign = v_axis, -v_sign * sign(v)
            end

            -- Keep the clicked face's own normal as "up" so the slab
            -- stands upright instead of toppling onto its side.
            local up_axis, up_sign = face_axis, face_sign
            local right_axis, right_sign =
                right_from_normal_and_up(target_axis, target_sign, up_axis, up_sign)

            axis_str_val = axis_str(target_axis, target_sign)
            up = axis_str(up_axis, up_sign)
            right = axis_str(right_axis, right_sign)
        end
    else
        local local_rot
        if facing_mode == "corner" then
            local_rot = get_corner_rotation(u, v)
        elseif facing_mode == "flat" then
            local_rot = get_flat_rotation(u, v)
        else -- "side"
            local_rot = get_side_rotation(u, v)
        end

        -- Desired orientation in world axes
        up, right = local_rot_to_up_right(local_rot, u_axis, u_sign, v_axis, v_sign)
        axis_str_val = axis_str(face_axis, face_sign)
    end

    -- Look up the exact facedir from the LUT
    local facedir = assert(
        find_facedir(axis_str_val, up, right),
        "sbz_sub_blocks: FACEDIR_ORIENTATION missing mapping for normal="
            .. axis_str_val .. " up=" .. up .. " right=" .. right
    )

    return facedir
end

local function raycast_dir_placement(itemstack, placer, pointed_thing, rotation_offset, facing_mode)
    local param2 = assert(
        raycast_facedir(pointed_thing, facing_mode),
        "sbz_sub_blocks: raycast_facedir failed to resolve intersection data for placement"
    )

    param2 = apply_rotation_offset(param2, rotation_offset)
    return core.item_place(itemstack, placer, pointed_thing, param2)
end

local function placement_and_rotation(itemstack, placer, pointed_thing, rotation_offset, facing_mode)
    if placer and sbz_sub_blocks.enable_smart_placement then
        return raycast_dir_placement(itemstack, placer, pointed_thing, rotation_offset, facing_mode)
    end
    return core.item_place(itemstack, placer, pointed_thing)
end

return {
    placement_and_rotation = placement_and_rotation,
    raycast_facedir = raycast_facedir,
    apply_rotation_offset = apply_rotation_offset,
    resolve_facing_mode = resolve_facing_mode,

    WUV_FRAME_BY_NORMAL = WUV_FRAME_BY_NORMAL,
    ROTATION_CHECK_ORDER = ROTATION_CHECK_ORDER,
    get_rotation_check_order = get_rotation_check_order,
    find_facedir = find_facedir,
    get_facedir_normal = get_facedir_normal,
}
