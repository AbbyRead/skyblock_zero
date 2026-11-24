---@meta waypoints

---One saved waypoint slot; persisted per-player as JSON on `ui_waypoints` meta.
---@class WaypointDef
---@field active boolean|nil Whether a HUD waypoint marker is currently shown
---@field name string|nil Player-chosen label; falls back to "Waypoint #N" when unset
---@field world_pos vector|nil
---@field color integer|nil 1-based index into the fixed `hud_colors` list

---Container stored and loaded as a whole by `waypoints/model.lua`.
---@class WaypointsData
---@field selected integer? 1-based index of the selected waypoint slot
---@field display_pos boolean|nil Whether HUD markers are prefixed with their coordinates
---@field data table<integer, WaypointDef>

---One entry of the waypoint color list.
---@class sbz_ui.WaypointColor
---@field hex string ColorString, "#RRGGBB"
---@field rgb integer Same color as a number, for HUD definitions
---@field name string Translated display name

---Waypoint storage and HUD handling used by `waypoints/page.lua`; not public API and free to change.
---Needs a joined player: join creates the HUD element table that every change updates.
---@class WaypointsInternals
---@field SLOT_COUNT integer Waypoint slots per player
---@field hud_colors sbz_ui.WaypointColor[] A waypoint stores a 1-based index into this list
---@field format_coords fun(pos: vector): string
---@field get_data fun(player: PlayerRef): WaypointsData Read from the `ui_waypoints` meta key
---@field update_slot fun(player: PlayerRef, i: integer, change: fun(waypoint: WaypointDef)) Apply `change` to slot `i` (created if missing), save, and replace its HUD element
---@field set_display_pos fun(player: PlayerRef, enabled: boolean|nil) Save the coordinates setting and replace every HUD element
---@field icon fun(active: boolean|nil, hex: string): string Texture of a waypoint icon, bright when active
---@field setup_player fun(player: PlayerRef) Create the HUD elements of a joining player; run first on join by `engine/join_order.lua`

---@class sbz_ui
---@field waypoints WaypointsInternals
