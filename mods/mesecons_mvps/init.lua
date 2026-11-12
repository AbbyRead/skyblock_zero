---@class core.NodeDef
--[[
Called by `sbz_api.move_node` immediately before moving this node.
The move-stopper and destination buildability checks have already
passed, but the node has not yet been moved.
]]
---@field before_movenode? fun(start_pos: ivec, end_pos: ivec)

sbz_api.mvps_stoppers = {}
sbz_api.on_mvps_move = {}

-- NOT ENTIRELY COMPATIBLE
-- because the way sbz does things is posA => posB
-- code is based off of mesecons, thus licensed under LGPLv3

mesecon = {
    mvps_unmov = {},
    mvps_kill = {},
}

--- Objects (entities) that cannot be moved
function mesecon.register_mvps_unmov(objectname)
    mesecon.mvps_unmov[objectname] = true
end

function mesecon.is_mvps_unmov(objectname)
    return mesecon.mvps_unmov[objectname or ""]
end

function mesecon.register_mvps_kill(objectname)
    mesecon.mvps_kill[objectname] = true
end

function mesecon.is_mvps_kill(objectname)
    return mesecon.mvps_kill[objectname or ""]
end

function mesecon.is_mvps_stopper(node, oldpos, pos)
    local stopper = sbz_api.mvps_stoppers[node.name]
    if type(stopper) == "function" then
        stopper = stopper(pos, oldpos, node) -- breaking...
    end

    return stopper
end

function mesecon.register_mvps_stopper(nodename, get_stopper)
    if get_stopper == nil then get_stopper = true end
    sbz_api.mvps_stoppers[nodename] = get_stopper
end

function mesecon.register_on_mvps_move(callback)
    sbz_api.on_mvps_move[#sbz_api.on_mvps_move + 1] = callback
end

local function on_mvps_move(moved_nodes)
    for _, callback in ipairs(sbz_api.on_mvps_move) do
        callback(moved_nodes)
    end
end

sbz_api.move_node = function(A, B)
    -- I haven't seen this code in a few years
    -- what the fuck is this?
    -- please never do your code like this
    -- take this as an example of what to not do, how to NOT design systems, etc. :-)
    -- or you know improve it, i should be the one doing that

    for _, v in pairs(sbz_api.all_caches) do
        local expires = v.expire_on_jump_or_move
        if expires then
            v.cache.data = {}
            v.timer = 0
        end
    end

    local node_A = sbz_api.get_or_load_node(A)

    local node_A_def = core.registered_nodes[node_A.name]
    if not node_A_def then return false end

    if mesecon.is_mvps_stopper(node_A, A, B) then return false end

    local node_B = sbz_api.get_or_load_node(B)

    local nod_B_def = core.registered_nodes[node_B.name]
    if not nod_B_def then return false end

    if nod_B_def.buildable_to == false then return false end
    if node_A_def.before_movenode then node_A_def.before_movenode(A, B) end

    local node_A_meta = core.get_meta(A)
    local node_A_timer = core.get_node_timer(A)

    core.set_node(B, node_A)

    local node_B_meta = core.get_meta(B)
    node_B_meta:from_table(node_A_meta:to_table())
    if node_A_timer:is_started() then
        core.get_node_timer(B):set(node_A_timer:get_timeout(), node_A_timer:get_elapsed())
    end
    core.remove_node(A)

    local objects = core.get_objects_inside_radius(A, 1.5) -- TODO: **WAIT** for luanti to have more sane get_objects_inside_radius, then remove this comment saying: THIS IS LAGGY
    for id, obj in pairs(objects) do
        local pos = obj:get_pos()
        local luaentity = obj:get_luaentity() or {}
        if mesecon.is_mvps_kill(luaentity.name) then
            obj:remove()
        elseif not mesecon.is_mvps_unmov(luaentity.name) then
            obj:set_pos((vector.copy(pos) - vector.copy(A)) + vector.copy(B))
        end
    end

    on_mvps_move({
        {
            oldpos = A,
            pos = B,
            node = node_A,
        },
    })
end

-- Never push into unloaded blocks. Don’t try to pull from them, either.
mesecon.register_mvps_stopper("ignore")
mesecon.register_on_mvps_move(function(moved_nodes)
    if #moved_nodes == 1 then
        for i = 1, #moved_nodes do
            local moved_node = moved_nodes[i]
            core.after(0, function()
                core.check_for_falling(moved_node.oldpos)
                core.check_for_falling(moved_node.pos)
            end)
            local node_def = core.registered_nodes[moved_node.node.name]
            if node_def and node_def.mesecon and node_def.mesecon.on_mvps_move then
                node_def.mesecon.on_mvps_move(moved_node.pos, moved_node.node, moved_node.oldpos, moved_node.meta)
            end
            if node_def.on_movenode then node_def.on_movenode(moved_node.oldpos, moved_node.pos) end
        end
    end
end)
