---@meta waypoints

---One saved waypoint slot; persisted per-player as JSON on `ui_waypoints` meta.
---@class WaypointDef
---@field active boolean|nil Whether a HUD waypoint marker is currently shown
---@field name string|nil Player-chosen label; falls back to "Waypoint #N" when unset
---@field world_pos vector|nil
---@field display_pos boolean|nil Whether to prefix the HUD text with the coordinates
---@field color integer|nil 1-based index into the fixed `hud_colors` list

---Container stored/loaded as a whole via `set_waypoint_data`/`get_waypoint_data`.
---@class WaypointsData
---@field selected integer|nil 1-based index of the selected waypoint slot
---@field data table<integer, WaypointDef>
