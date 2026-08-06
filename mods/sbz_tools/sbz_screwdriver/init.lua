--[=[
This file is part of screwdriver mod.

Original mod.
Copyright (C) 2013-2022 Original screwdriver Mod Contributors

Modifications for Skyblock: Zero.
Copyright (C) 2024-2025 Skyblock: Zero screwdriver Mod Contributors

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

sbz_screwdriver = {}

local S = core.get_translator("sbz_screwdriver")
core.register_alias("screwdriver:screwdriver", "sbz_screwdriver:screwdriver")

-- Passed to node-level on_rotate callbacks to filter which rotations they
-- accept (e.g. rotate_simple below only allows ROTATE_FACE); the actual
-- rotation is fully described by the axis vector computed in the handler.
sbz_screwdriver.ROTATE_FACE = 1 -- yaw, left-click
sbz_screwdriver.ROTATE_AXIS = 2 -- pitch, right-click
sbz_screwdriver.ROTATE_ROLL = 3 -- roll, aux1+click

sbz_screwdriver.disallow = function(pos, node, user, mode, new_param2)
    return false
end
sbz_screwdriver.rotate_simple = function(pos, node, user, mode, new_param2)
    if mode ~= sbz_screwdriver.ROTATE_FACE then return false end
end

-- Simplified version of core's builtin/game/falling.lua attached-node check:
-- https://github.com/luanti-org/luanti/blob/master/builtin/game/falling.lua
local function check_attached_node(pos, rotation)
    local d = core.wallmounted_to_dir(rotation)
    local p2 = vector.add(pos, d)
    local n = core.get_node(p2).name
    local def2 = core.registered_nodes[n]
    if def2 and not def2.walkable then return false end
    return true
end

-- Pitch/roll are derived from camera yaw so that what the player expects, kind
-- of just... happens. I tried by faces, but it got weird with nodebox shapes.

-- https://en.wikipedia.org/wiki/Rodrigues%27_rotation_formula, simplified
-- for a 90-degree turn: v' = (axis x v) + axis * dot(axis, v).
local function rotate_vec_90(v, axis)
    return vector.add(vector.cross(axis, v), vector.multiply(axis, vector.dot(axis, v)))
end

-- Dominant compass axis (+X/-X/+Z/-Z) of user:get_look_dir(), snapped at
-- the 45-degree midpoints between adjacent directions.
local function get_camera_facing_axis(user)
    local look = user and user:get_look_dir() or vector.new(0, 0, 1)
    if math.abs(look.x) >= math.abs(look.z) then
        return vector.new(look.x >= 0 and 1 or -1, 0, 0)
    end
    return vector.new(0, 0, look.z >= 0 and 1 or -1)
end

-- Opposite of the camera axis: a player looks into the face they're
-- rotating, not along its outward normal.
local function get_facing_axis(user)
    return vector.multiply(get_camera_facing_axis(user), -1)
end

-- Facing axis turned 90 degrees around -Y, so a right-clicked node tips
-- forward and down toward the player (facing north -> +X, west -> +Z).
local function get_pitch_axis(user)
    return rotate_vec_90(get_facing_axis(user), vector.new(0, -1, 0))
end

sbz_screwdriver.rotate = {}

-- paramtype2 rotation encodings: https://api.luanti.org/nodes/#node-paramtype2-types
-- They make no cohesive sense to me, so I just hardcoded a table to rotate from one to
-- another without needing to think about bit-packing and axis swapping. Seriously,
-- I just do NOT like how it basically expected a player to think like a programmer
-- and have a chart handy or something. Just to use a damn screwdriver.  --AbbyRead

-- facedir / colorfacedir (24 orientations: full yaw/pitch/roll)
-- Keyed by [current_facedir][axis_column] -> new facedir.
--stylua: ignore
local facedir_axis_rotation = {
-- start    +X,  +Y,  +Z,  -X,  -Y,  -Z
    [0]  = {  4,   1,  16,   8,   3,  12 },
    [1]  = {  5,   2,  17,   9,   0,  13 },
    [2]  = {  6,   3,  18,  10,   1,  14 },
    [3]  = {  7,   0,  19,  11,   2,  15 },
    [4]  = { 22,  13,   5,   0,  19,   7 },
    [5]  = { 23,  14,   6,   1,  16,   4 },
    [6]  = { 20,  15,   7,   2,  17,   5 },
    [7]  = { 21,  12,   4,   3,  18,   6 },
    [8]  = {  0,  17,  11,  22,  15,   9 },
    [9]  = {  1,  18,   8,  23,  12,  10 },
    [10] = {  2,  19,   9,  20,  13,  11 },
    [11] = {  3,  16,  10,  21,  14,   8 },
    [12] = { 13,   9,   0,  15,   7,  20 },
    [13] = { 14,  10,   1,  12,   4,  21 },
    [14] = { 15,  11,   2,  13,   5,  22 },
    [15] = { 12,   8,   3,  14,   6,  23 },
    [16] = { 19,   5,  20,  17,  11,   0 },
    [17] = { 16,   6,  21,  18,   8,   1 },
    [18] = { 17,   7,  22,  19,   9,   2 },
    [19] = { 18,   4,  23,  16,  10,   3 },
    [20] = { 10,  23,  12,   6,  21,  16 },
    [21] = { 11,  20,  13,   7,  22,  17 },
    [22] = {  8,  21,  14,   4,  23,  18 },
    [23] = {  9,  22,  15,   5,  20,  19 },
}

local FACEDIR_AXIS_COLUMN = { x = { [1] = 1, [-1] = 4 }, y = { [1] = 2, [-1] = 5 }, z = { [1] = 3, [-1] = 6 } }

local function facedir_axis_column(axis)
    if axis.x ~= 0 then return FACEDIR_AXIS_COLUMN.x[axis.x > 0 and 1 or -1] end
    if axis.y ~= 0 then return FACEDIR_AXIS_COLUMN.y[axis.y > 0 and 1 or -1] end
    return FACEDIR_AXIS_COLUMN.z[axis.z > 0 and 1 or -1]
end

sbz_screwdriver.rotate.facedir = function(pos, node, mode, axis)
    local rotation = node.param2 % 32 -- get first 5 bits
    local other = node.param2 - rotation
    local column = facedir_axis_column(axis)
    local row = facedir_axis_rotation[rotation]
    rotation = row and row[column] or 0
    return rotation + other
end

sbz_screwdriver.rotate.colorfacedir = sbz_screwdriver.rotate.facedir

-- 4dir / color4dir (4 orientations: yaw only, no pitch or roll storage)
sbz_screwdriver.rotate["4dir"] = function(pos, node, mode, axis)
    if not axis or axis.y == 0 then
        return nil -- no pitch/roll to represent
    end
    local rotation = node.param2 % 4 -- get first 2 bits
    local other = node.param2 - rotation
    rotation = (rotation + (axis.y > 0 and 1 or -1)) % 4
    return rotation + other
end

sbz_screwdriver.rotate["color4dir"] = sbz_screwdriver.rotate["4dir"]

-- wallmounted / colorwallmounted (6 orientations, no roll storage)
-- param2 only stores which way the node points, so yaw/pitch/roll are
-- all just "turn that direction around the given axis" (self-rolling a
-- node around the axis it already points along is correctly a no-op).
sbz_screwdriver.rotate.wallmounted = function(pos, node, mode, axis)
    local wallmounted = node.param2 % 8 -- get first 3 bits
    local other = node.param2 - wallmounted
    local dir = rotate_vec_90(core.wallmounted_to_dir(wallmounted), axis)
    local rotation = core.dir_to_wallmounted(dir)

    if core.get_item_group(node.name, "attached_node") ~= 0 then
        for i = 1, 5 do
            if not check_attached_node(pos, rotation) then
                dir = rotate_vec_90(dir, axis)
                rotation = core.dir_to_wallmounted(dir)
            else
                break
            end
        end
    end

    return rotation + other
end

sbz_screwdriver.rotate.colorwallmounted = sbz_screwdriver.rotate.wallmounted

-- Redirect clicks from blocking entities (like drawer visuals) back to
-- the underlying node if the entity implements get_screwdriver_pos().
local function resolve_pointed_thing(pointed_thing)
    if pointed_thing.type == "node" then return pointed_thing end
    if pointed_thing.type ~= "object" then return nil end

    local ent = pointed_thing.ref and pointed_thing.ref:get_luaentity()
    local pos = ent and ent.get_screwdriver_pos and ent:get_screwdriver_pos()
    if not pos then return nil end

    return { type = "node", under = pos, above = pos }
end

sbz_screwdriver.handler = function(itemstack, user, pointed_thing, click, uses)
    pointed_thing = resolve_pointed_thing(pointed_thing)
    if not pointed_thing then return end

    local pos = pointed_thing.under
    local player_name = user and user:get_player_name() or ""

    if core.is_protected(pos, player_name) then
        core.record_protection_violation(pos, player_name)
        return
    end

    local node = core.get_node(pos)
    local ndef = core.registered_nodes[node.name]
    if not ndef then return itemstack end
    local fn = sbz_screwdriver.rotate[ndef.paramtype2]
    if not fn and not ndef.on_rotate then return itemstack end

    -- get_player_control() fields (aux1, sneak, ...):
    -- https://api.luanti.org/class-reference/#playerobjectref
    local control = user and user:get_player_control() or {}
    local mode, axis

    if control.aux1 then
        mode = sbz_screwdriver.ROTATE_ROLL
        local facing_axis = get_facing_axis(user)
        axis = (click == "left") and facing_axis or vector.multiply(facing_axis, -1)
    elseif click == "left" then
        mode = sbz_screwdriver.ROTATE_FACE
        axis = control.sneak and vector.new(0, -1, 0) or vector.new(0, 1, 0)
    else
        mode = sbz_screwdriver.ROTATE_AXIS
        local pitch_axis = get_pitch_axis(user)
        axis = control.sneak and vector.multiply(pitch_axis, -1) or pitch_axis
    end

    local should_rotate = true
    local new_param2
    if fn then
        new_param2 = fn(pos, node, mode, axis)
        if not new_param2 then return itemstack end -- rotation refused
    else
        new_param2 = node.param2
    end

    -- Node provides a handler, so let the handler decide instead if the node can be rotated
    if ndef.on_rotate then
        -- Copy pos and node because callback can modify it
        local result = ndef.on_rotate(
            vector.new(pos),
            { name = node.name, param1 = node.param1, param2 = node.param2 },
            user,
            mode,
            new_param2
        )
        if result == false then
            return itemstack
        elseif result == true then
            should_rotate = false
        end
    elseif ndef.on_rotate == false then
        return itemstack
    elseif ndef.can_dig and not ndef.can_dig(pos, user) then
        return itemstack
    end
    if should_rotate and new_param2 ~= node.param2 then
        node.param2 = new_param2
        core.swap_node(pos, node)
        core.check_for_falling(pos)
    end

    --[[
	if not core.is_creative_enabled(player_name) then
		itemstack:add_wear_by_uses(uses or 200)
	end
	--]]

    return itemstack
end

core.register_tool("sbz_screwdriver:screwdriver", {
    description = S("Screwdriver") .. "\n"
        .. S("Dig: Yaw rotate clockwise from top-down perspective (Shift+Dig: reverse)") .. "\n"
        .. S("Place: Pitch rotate from player's perspective (Shift+Place: reverse)") .. "\n"
        .. S("Aux1+Dig: Roll rotate from player's perspective (Aux1+Place: reverse)"),
    inventory_image = "sbz_screwdriver.png",
    groups = { tool = 1 },
    on_use = function(itemstack, user, pointed_thing)
        sbz_screwdriver.handler(itemstack, user, pointed_thing, "left", 200)
        return itemstack
    end,
    on_place = function(itemstack, user, pointed_thing)
        sbz_screwdriver.handler(itemstack, user, pointed_thing, "right", 200)
        return itemstack
    end,
})

do -- scope the recipe's local ingredient names
    local Screwdriver = "sbz_screwdriver:screwdriver"
    local AD = "sbz_resources:antimatter_dust"
    local MD = "sbz_resources:matter_dust"
    core.register_craft({
        output = Screwdriver,
        recipe = {
            { AD },
            { MD },
            { MD },
        },
    })
end

core.register_alias("screwdriver:screwdriver1", "sbz_screwdriver:screwdriver")
core.register_alias("screwdriver:screwdriver2", "sbz_screwdriver:screwdriver")
core.register_alias("screwdriver:screwdriver3", "sbz_screwdriver:screwdriver")
core.register_alias("screwdriver:screwdriver4", "sbz_screwdriver:screwdriver")
