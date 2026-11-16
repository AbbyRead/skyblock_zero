---@meta _

-- builtin/game/register.lua
-- src/script/cpp_api/s_env.cpp

-- ------------------------------- PlayerEvent ------------------------------ --

--[[
Kind of change to a player that triggers `core.register_playerevent` callbacks.
(Not described in lua_api.md.)

* `hud_changed`: a HUD element or flag changed
* `properties_changed`: object properties changed
* `health_changed`: HP changed
* `breath_changed`: breath changed
]]
---@alias PlayerEvent
--- | "hud_changed"
--- | "properties_changed"
--- | "health_changed"
--- | "breath_changed"

-- ---------------------------- core.* functions ---------------------------- --

--[[
Callback for `core.register_playerevent`.
]]
---@alias fn.playerevent fun(player:PlayerRef, event:PlayerEvent)

--[[
Registers a callback called when a player-related event occurs; see `PlayerEvent`.
]]
---@param f fn.playerevent
function core.register_playerevent(f) end
