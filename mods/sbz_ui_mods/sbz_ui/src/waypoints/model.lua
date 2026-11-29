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

-- Session state: HUD element ids by slot index, dropped on leave by the player store.
---@type fun(player: PlayerRef|string): table<integer, { text: HUDID?, icon: HUDID? }>
local hud_ids_of = sbz_ui.player_store.register("waypoints.hud_ids", function()
    return {}
end)

---@param pos vector
---@return string
local function format_coords(pos)
    return string.format("(%2d, %2d, %2d)", pos.x, pos.y, pos.z)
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

---@param pos any
---@return boolean
local function is_position(pos)
    return type(pos) == "table" and type(pos.x) == "number" and type(pos.y) == "number" and type(pos.z) == "number"
end

---Last unreadable metadata string warned about, per player name
---@type table<string, string>
local reported_unreadable = {}

---Parse silently (the engine logs 3 lines per failure) and warn once per bad string.
---@param player PlayerRef
---@param raw string|nil
---@return any
local function parse_saved(player, raw)
    if not raw then return nil end
    local parsed, err = core.parse_json(raw, nil, true)
    local name = player:get_player_name()
    if parsed == nil and err then
        if reported_unreadable[name] ~= raw then
            reported_unreadable[name] = raw
            core.log("warning", ("[sbz_ui] Ignoring unreadable waypoints of %s: %s"):format(name, err))
        end
    else
        reported_unreadable[name] = nil
    end
    return parsed
end

---Load the saved waypoints. Hand-edited or damaged metadata is repaired in memory
---(not saved until the next change) because a bad value would crash the join callback.
---@param player PlayerRef
---@return WaypointsData
local function get_waypoint_data(player)
    local raw = player:get_meta():get("ui_waypoints")
    local waypoints = parse_saved(player, raw)
    if type(waypoints) ~= "table" then waypoints = {} end
    if type(waypoints.data) ~= "table" then waypoints.data = {} end

    for i = 1, SLOT_COUNT do
        local waypoint = waypoints.data[i]
        if type(waypoint) ~= "table" then
            waypoints.data[i] = nil
        else
            if not hud_colors[waypoint.color] then waypoint.color = nil end
            if not is_position(waypoint.world_pos) then waypoint.world_pos = nil end
            if type(waypoint.name) ~= "string" then waypoint.name = nil end
        end
    end

    return waypoints --[[@as WaypointsData]]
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

    local ids = hud_ids_of(player)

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
        name = waypoint.name or S("Waypoint @1", i)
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

---Create the HUD elements of a joining player. The engine adapter (engine/join_order.lua) runs
---this before any other join callback, wired by init.lua.
---@param player PlayerRef
local function setup_player(player)
    refresh_all_huds(player, get_waypoint_data(player))
end

sbz_ui.waypoints = {
    SLOT_COUNT = SLOT_COUNT,
    hud_colors = hud_colors,
    icon = waypoint_icon,
    format_coords = format_coords,
    get_data = get_waypoint_data,
    update_slot = update_slot,
    set_display_pos = set_display_pos,
    setup_player = setup_player,
}
