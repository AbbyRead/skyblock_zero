local S = core.get_translator("sbz_ui")

local SLOT_COUNT = 5

---@param hex string ColorString, "#RRGGBB"
---@param name string Translated name
---@return sbz_ui.WaypointColor
local function color(hex, name)
    return { hex = hex, rgb = tonumber(hex:sub(2), 16), name = name }
end

-- A waypoint stores a 1-based index into this list
local hud_colors = {
    color("#FFFFFF", S("White")),
    color("#F77684", S("Red")),
    color("#F77C52", S("Orange")),
    color("#E48D2E", S("Amber")),
    color("#C89E2E", S("Gold")),
    color("#A9AC2E", S("Chartreuse")),
    color("#6CBD2F", S("Lime")),
    color("#35C082", S("Mint")),
    color("#35BCAB", S("Teal")),
    color("#34B8C8", S("Cyan")),
    color("#33B2E7", S("Sky Blue")),
    color("#68A7F6", S("Blue")),
    color("#939BF6", S("Periwinkle")),
    color("#B989F6", S("Violet")),
    color("#F356F6", S("Magenta")),
    color("#F76BB3", S("Pink")),
}

-- Session state, created on join and dropped on leave.
-- Keyed by player name, then by slot index.
---@type table<string, table<integer, HUDID>>
local hud_ids = {}

---@param pos vector
---@return string
local function format_coords(pos)
    return string.format("(%2d, %2d, %2d)", pos.x, pos.y, pos.z)
end

---@param i integer Waypoint slot index
---@return string
local function default_name(i)
    return S("Waypoint @1", i)
end

---@param player PlayerRef
---@param waypoints WaypointsData
local function set_waypoint_data(player, waypoints)
    local meta = player:get_meta()
    if not next(waypoints.data) and not waypoints.display_pos then
        meta:set_string("ui_waypoints", "")
    else
        meta:set_string("ui_waypoints", core.write_json(waypoints))
    end
end

---@param player PlayerRef
---@return WaypointsData
local function get_waypoint_data(player)
    local raw = player:get_meta():get("ui_waypoints")
    ---@type WaypointsData
    local waypoints = raw and core.parse_json(raw) --[[@as WaypointsData?]] or {}
    waypoints.data = waypoints.data or {}

    return waypoints
end

---Replace the slot's HUD element with one that matches its saved state.
---@param player PlayerRef
---@param waypoints WaypointsData
---@param i integer Waypoint slot index
local function refresh_hud(player, waypoints, i)
    local waypoint = waypoints.data[i]
    if not waypoint then return end

    local ids = hud_ids[player:get_player_name()]
    if ids[i] then
        player:hud_remove(ids[i])
        ids[i] = nil
    end
    if not waypoint.active then return end

    local pos = waypoint.world_pos or vector.new()
    local name
    if waypoints.display_pos then
        name = format_coords(pos)
        if waypoint.name then name = name .. ", " .. waypoint.name end
    else
        name = waypoint.name or default_name(i)
    end

    ---@type HUDDef.waypoint
    local hud_def = {
        type = "waypoint",
        number = hud_colors[waypoint.color or 1].rgb,
        name = name,
        text = "m",
        world_pos = pos,
    }
    if not core.features.hud_def_type_field then
        -- Older engines call the field `hud_elem_type`
        hud_def.hud_elem_type = "waypoint"
        hud_def.type = nil
    end
    ids[i] = player:hud_add(hud_def)
end

---@param player PlayerRef
---@param waypoints WaypointsData
local function refresh_all_huds(player, waypoints)
    for i = 1, SLOT_COUNT do
        refresh_hud(player, waypoints, i)
    end
end

---Apply `change` to one slot, save it and replace its HUD element.
---@param player PlayerRef
---@param i integer Waypoint slot index
---@param change fun(waypoint: WaypointDef)
local function update_slot(player, i, change)
    local waypoints = get_waypoint_data(player)
    local waypoint = waypoints.data[i] or {}
    change(waypoint)
    waypoints.data[i] = waypoint
    set_waypoint_data(player, waypoints)
    refresh_hud(player, waypoints, i)
end

---@param player PlayerRef
---@param enabled boolean
local function set_display_pos(player, enabled)
    local data = get_waypoint_data(player)
    data.display_pos = enabled and true or nil
    set_waypoint_data(player, data)
    refresh_all_huds(player, data)
end

sbz_ui.waypoints = {
    SLOT_COUNT = SLOT_COUNT,
    hud_colors = hud_colors,
    format_coords = format_coords,
    default_name = default_name,
    get_data = get_waypoint_data,
    update_slot = update_slot,
    set_display_pos = set_display_pos,
}

-- Inserted first so the HUD elements exist before other join callbacks run;
-- core.register_on_joinplayer has no way to request an earlier position.
table.insert(core.registered_on_joinplayers, 1, function(player)
    hud_ids[player:get_player_name()] = {}
    refresh_all_huds(player, get_waypoint_data(player))
end)

core.register_on_leaveplayer(function(player)
    hud_ids[player:get_player_name()] = nil
end)
