-- Euler rotation (pitch, yaw, roll) in quarter turns per facedir 0..23.
-- Rows are the node's up axis: +Y, +Z, -Z, +X, -X, -Y.
local quarter_turns = {
    { 0, 0, 0 },
    { 0, 3, 0 },
    { 0, 2, 0 },
    { 0, 1, 0 },
    { 3, 1, 1 },
    { 2, 1, 1 },
    { 1, 1, 1 },
    { 0, 1, 1 },
    { 1, 3, 1 },
    { 0, 3, 1 },
    { 3, 3, 1 },
    { 2, 3, 1 },
    { 0, 0, 1 },
    { 3, 0, 1 },
    { 2, 0, 1 },
    { 1, 0, 1 },
    { 2, 2, 1 },
    { 1, 2, 1 },
    { 0, 2, 1 },
    { 3, 2, 1 },
    { 0, 0, 2 },
    { 0, 1, 2 },
    { 0, 2, 2 },
    { 0, 3, 2 },
}

---@type table<integer, vector>
local objrot = {}
for i, t in ipairs(quarter_turns) do
    objrot[i - 1] = vector.new(t[1], t[2], t[3]) * (math.pi / 2)
end

---@type table<integer, vector>
local up_axis = {
    [0] = vector.new(0, 1, 0),
    vector.new(0, 0, 1),
    vector.new(0, 0, -1),
    vector.new(1, 0, 0),
    vector.new(-1, 0, 0),
    vector.new(0, -1, 0),
}

--- Strips color bits from param2.
---@param param2 integer
---@return integer facedir
function node_visuals.get_facedir(param2)
    return param2 % 32
end

--- Returns the entity rotation that makes a sprite face out of the node front.
---@param facedir integer 0..23
---@return vector rotation
function node_visuals.get_object_rotation(facedir)
    return objrot[facedir]
end

--- Returns the front, up and right unit vectors of a node.
---@param param2 integer
---@return vector front
---@return vector up
---@return vector right
function node_visuals.get_node_vectors(param2)
    local facedir = node_visuals.get_facedir(param2)
    local front = -core.facedir_to_dir(facedir)
    local up = up_axis[math.floor(facedir / 4)]
    return front, up, vector.cross(front, up)
end
