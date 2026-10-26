---@class node_visuals.Offset Node-local offset
---@field x number Right
---@field y number Up
---@field z number Out of the front face

---@class node_visuals.Opts
---@field offset? node_visuals.Offset Default: {x = 0, y = 0, z = 0.51}
---@field size? node_visuals.Size Default: {x = 0.5, y = 0.5}
---@field entity_name? string Default: node_visuals.DISPLAY_ENTITY
---@field staticdata? string Passed to the entity's on_activate

---@type node_visuals.Offset
local DEFAULT_OFFSET = { x = 0, y = 0, z = 0.51 }
---@type node_visuals.Size
local DEFAULT_SIZE = { x = 0.5, y = 0.5 }
-- Visuals sit at most ~0.55 from the node center.
local SEARCH_RADIUS = 1

-- Convert a node-local offset to a world-space vector.
---@param param2 integer
---@param offset node_visuals.Offset
---@return vector
local function world_offset(param2, offset)
    local front, up, right = node_visuals.get_node_vectors(param2)
    return right * offset.x + up * offset.y + front * offset.z
end

--- Returns the ObjectRefs of visuals owned by the node at pos.
--
-- Matches by entity name and the entity's `parent_pos`.
---@param pos vector Node position
---@param entity_name? string Default: node_visuals.DISPLAY_ENTITY
---@return core.ObjectRef[]
function node_visuals.find_visuals(pos, entity_name)
    entity_name = entity_name or node_visuals.DISPLAY_ENTITY
    local found = {}
    for _, obj in ipairs(core.get_objects_inside_radius(pos, SEARCH_RADIUS)) do
        local luaobj = obj:get_luaentity() --[[@as node_visuals.Display?]]
        if luaobj and luaobj.name == entity_name and luaobj.parent_pos and vector.equals(luaobj.parent_pos, pos) then
            found[#found + 1] = obj
        end
    end
    return found
end

--- Spawns a visual entity on a node, oriented with facedir.
---@param pos vector Node position
---@param param2 integer Node param2
---@param item_name? string Item to display
---@param opts? node_visuals.Opts
---@return core.ObjectRef? obj Nil if the entity could not be added.
function node_visuals.spawn_visual(pos, param2, item_name, opts)
    opts = opts or {}
    local offset = opts.offset or DEFAULT_OFFSET
    local spawn_pos = vector.add(pos, world_offset(param2, offset))
    local obj = core.add_entity(spawn_pos, opts.entity_name or node_visuals.DISPLAY_ENTITY, opts.staticdata)
    if not obj then return end
    obj:set_rotation(node_visuals.get_object_rotation(node_visuals.get_facedir(param2)))

    local luaobj = obj:get_luaentity() --[[@as node_visuals.Display?]]
    if not luaobj then return obj end
    luaobj.parent_pos = vector.copy(pos)
    if item_name then luaobj:set_item(item_name, opts.size or DEFAULT_SIZE) end
    return obj
end

--- Ensures a node has exactly one display showing item_name.
--
-- Spawns it if missing, otherwise updates its item. Removes duplicates.
-- An empty item_name removes the display.
-- Safe to call repeatedly (inventory change, LBM).
-- Does not move or rotate an existing display; respawn it for that.
---@param pos vector Node position
---@param item_name string "" removes the display
---@param opts? node_visuals.Opts
function node_visuals.set_visual(pos, item_name, opts)
    opts = opts or {}
    local found = node_visuals.find_visuals(pos, opts.entity_name)
    local keep = table.remove(found, 1)
    for _, obj in ipairs(found) do obj:remove() end

    if item_name == "" then
        if keep then keep:remove() end
    elseif keep then
        keep:get_luaentity():set_item(item_name, opts.size or DEFAULT_SIZE)
    else
        node_visuals.spawn_visual(pos, core.get_node(pos).param2, item_name, opts)
    end
end

--- Removes visuals owned by the node at pos.
---@param pos vector Node position
---@param entity_name? string Default: node_visuals.DISPLAY_ENTITY
function node_visuals.remove_visuals(pos, entity_name)
    for _, obj in ipairs(node_visuals.find_visuals(pos, entity_name)) do
        obj:remove()
    end
end

--- Builds an on_rotate callback for nodes with visuals.
--
-- Visuals are respawned, not moved: clients interpolate moved entities.
---@param respawn fun(pos: vector) Rebuilds the visuals for the node's new param2
---@return fun(pos: vector, node: core.Node.get, user: core.PlayerRef, mode: integer, new_param2: integer): boolean
function node_visuals.on_rotate(respawn)
    return function(pos, node, _, _, new_param2)
        node.param2 = new_param2
        core.swap_node(pos, node)
        respawn(pos)
        return true
    end
end
