---@meta _

---@class sbz.WaypointDef
---@field name? string HUD label.
---@field dist? number Minimum distance for the waypoint to show.
---@field max_dist? number Maximum distance for the waypoint to show. Defaults to 1000.
---@field precision? number Defaults to 1.
---@field image? string Texture of an extra image waypoint.

---@class sbz_api
---@field set_waypoint fun(pos: vector, def: sbz.WaypointDef): integer Show a waypoint to all players, return its id.
---@field move_waypoint fun(id: integer?, pos: vector): boolean Return whether the waypoint exists.
---@field remove_waypoint fun(id: integer?)
---@field waypoint_update fun(player: PlayerRef)
---@field waypoint_update_all fun()
