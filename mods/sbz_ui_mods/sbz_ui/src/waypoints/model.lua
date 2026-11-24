local S = core.get_translator("sbz_ui")

local SLOT_COUNT = 5
local ICON_SIZE = 16 -- match waypoint_icon_pure_mask.png

-- The image is shifted upward so it appears above the waypoint text.
local WAYPOINT_ICON_OFFSET = { x = 0, y = -40 }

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

---@param active boolean|nil
---@param hex string ColorString
---@return string texture
local function waypoint_icon(active, hex)
    return "[fill:"
        .. ICON_SIZE
        .. "x"
        .. ICON_SIZE
        .. ":"
        .. hex
        .. "^[mask:waypoint_icon_compositing_mask.png"
        .. "^"
        .. (active and "waypoint_icon_overlay_bright.png" or "waypoint_icon_overlay_dark.png")
end

-- Session state, created on join and dropped on leave.
-- Each waypoint slot now tracks both its text and icon HUD IDs.
---@type table<string, table<integer, { text: HUDID?, icon: HUDID? }>>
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

---Add a HUD element, handling older engine field naming.
---@param player PlayerRef
---@param hud_def table
---@return HUDID?
local function add_hud_element(player, hud_def)
    if not core.features.hud_def_type_field then
        -- Older engines call the field `hud_elem_type`
        hud_def.hud_elem_type = hud_def.type
        hud_def.type = nil
    end

    return player:hud_add(hud_def)
end

---Replace the slot's HUD elements with ones that match its saved state.
---@param player PlayerRef
---@param waypoints WaypointsData
---@param i integer Waypoint slot index
local function refresh_hud(player, waypoints, i)
    local waypoint = waypoints.data[i]
    if not waypoint then return end

    local ids = hud_ids[player:get_player_name()]

    -- Remove the previous text and icon elements.
    local old_ids = ids[i]
    if old_ids then
        if old_ids.text then player:hud_remove(old_ids.text) end
        if old_ids.icon then player:hud_remove(old_ids.icon) end
        ids[i] = nil
    end

    if not waypoint.active then return end

    local pos = waypoint.world_pos or vector.new()
    local hud_color = hud_colors[waypoint.color or 1]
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
        number = hud_color.rgb,
        name = name,
        text = "m",
        world_pos = pos,
    }

    ---@type HUDDef.image_waypoint
    local icon_def = {
        type = "image_waypoint",
        name = "Waypoint Icon",
        text = waypoint_icon(true, hud_color.hex),
        world_pos = pos,
        scale = { x = 2.5, y = 2.5 },
        offset = WAYPOINT_ICON_OFFSET,
    }

    -- Add both elements and track their IDs.
    ids[i] = {
        text = add_hud_element(player, hud_def),
        icon = add_hud_element(player, icon_def),
    }
end

---@param player PlayerRef
---@param waypoints WaypointsData
local function refresh_all_huds(player, waypoints)
    for i = 1, SLOT_COUNT do
        refresh_hud(player, waypoints, i)
    end
end

---Apply `change` to one slot, save it and replace its HUD elements.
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
    icon = waypoint_icon,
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
