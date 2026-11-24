-- Engine integration: run a join callback before every other join callback.
-- core.register_on_joinplayer cannot request an earlier position, so this inserts directly into
-- the engine's callback array. Keep to the one callback that needs it (waypoint HUD setup).

local join_order = {}

---@param callback fun(player: PlayerRef)
function join_order.register_first(callback)
    assert(type(callback) == "function")
    table.insert(core.registered_on_joinplayers, 1, callback)
end

return join_order
