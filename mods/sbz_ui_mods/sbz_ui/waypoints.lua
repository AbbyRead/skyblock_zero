local S = core.get_translator("sbz_ui")
local gui = flow.widgets

local SLOT_COUNT = 5

local BTN_SPACING = sbz_ui.metrics.btn_gap
local RENAME_FIELD_MIN_W = 3.5
local COORDS_MIN_W = 2.2

local FLAG_SHEET = "flag_wave.png"
local FLAG_FRAMES = 6
local FLAG_FRAME_MS = 120
local FLAG_INSET = 0.06 -- Match the button's inner image area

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

-- Shared by the icon buttons that draw their own look
local FLAT_BUTTON_STYLE = {
    bgcolor = "#00000000", -- No button outline
    bgcolor_hovered = "#00000000", -- No hover brightening
    content_offset = 0, -- No movement when pressed
}

-- Session state, created on join and dropped on leave.
-- Both are keyed by player name, then by slot index.
---@type table<string, table<integer, HUDID>>
local hud_ids = {}
---@type table<string, table<integer, true>> Slots whose name is being edited
local editing = {}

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
        name = waypoint.name or S("Waypoint @1", i)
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

---Build an on_event handler that applies `change` to one slot, saves it,
---refreshes its HUD element and redraws the page.
---@param i integer Waypoint slot index
---@param change fun(waypoint: WaypointDef, player: PlayerRef, ctx: PlayerUIState)
---@return fun(player: PlayerRef, ctx: PlayerUIState): boolean
local function modify_waypoint(i, change)
    return sbz_ui.clicking(function(player, ctx)
        local waypoints = get_waypoint_data(player)
        local waypoint = waypoints.data[i] or {}
        change(waypoint, player, ctx)
        waypoints.data[i] = waypoint
        set_waypoint_data(player, waypoints)
        refresh_hud(player, waypoints, i)
        return true
    end)
end

local ICON_SIZE = 16 -- match waypoint_icon_pure_mask.png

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

---A button whose flag waves while the waypoint is shown and coordinates are enabled.
---@param style PerPlayerStyle
---@param i integer Waypoint slot index
---@param active boolean|nil
---@param display_pos boolean|nil
---@return table widget
local function flag_button(style, i, active, display_pos)
    local size = style.btn_size
    local first_frame = FLAG_SHEET .. "^[verticalframe:" .. FLAG_FRAMES .. ":0"
    -- Hide the button's own image; the overlay below draws the flag
    local hidden = first_frame .. "^[opacity:0"

    local button = gui.ImageButton {
        w = size,
        h = size,
        texture_name = hidden,
        pressed_texture_name = hidden,
        tooltip = S("Set waypoint to current location"),
        on_event = modify_waypoint(i, function(waypoint, player)
            waypoint.world_pos = vector.round(player:get_pos())
        end),
    }

    local flag
    if active and display_pos then
        flag = gui.AnimatedImage {
            w = size,
            h = size,
            padding = FLAG_INSET,
            texture_name = FLAG_SHEET,
            frame_count = FLAG_FRAMES,
            frame_duration = FLAG_FRAME_MS,
            frame_start = 1,
        }
    else
        flag = gui.Image {
            w = size,
            h = size,
            padding = FLAG_INSET,
            texture_name = first_frame,
        }
    end

    -- Images ignore clicks, so the button underneath still works
    return gui.Stack { button, flag }
end

---One row per slot: flag, [teleport], coordinates, show/hide, color, name, edit.
---@param player PlayerRef
---@param style PerPlayerStyle
---@param i integer Waypoint slot index
---@param waypoint WaypointDef
---@param is_editing boolean|nil
---@param display_pos boolean|nil
---@return table row
local function waypoint_row(player, style, i, waypoint, is_editing, display_pos)
    local size = style.btn_size
    local hud_color = hud_colors[waypoint.color or 1]
    local display_name = waypoint.name or S("Waypoint @1", i)
    local can_teleport = core.get_player_privs(player:get_player_name()).teleport

    local rename_field = "rename_box_" .. i
    local confirm_rename = modify_waypoint(i, function(w, p, ctx)
        editing[p:get_player_name()][i] = nil
        w.name = ctx.form[rename_field]
    end)

    return gui.HBox {
        spacing = BTN_SPACING,
        align_v = "center",

        flag_button(style, i, waypoint.active, display_pos),

        can_teleport and gui.ImageButton {
            w = size,
            h = size,
            texture_name = "ui_teleport.png",
            tooltip = S("Teleport to waypoint"),
            on_event = function(p)
                local pos = (get_waypoint_data(p).data[i] or {}).world_pos
                if not pos then return false end
                core.sound_play("teleport", { to_player = p:get_player_name() })
                p:set_pos(pos)
                return false
            end,
        } or gui.Nil {},

        gui.Label {
            label = format_coords(waypoint.world_pos or vector.new()),
            min_w = COORDS_MIN_W,
        },

        gui.ImageButton {
            w = size,
            h = size,
            texture_name = waypoint.active and "toggle_on.png" or "toggle_off.png",
            pressed_texture_name = "toggle_middle.png",
            drawborder = false, -- No button-sized shade region
            style = FLAT_BUTTON_STYLE,
            on_event = modify_waypoint(i, function(w)
                w.active = not w.active
            end),
        },

        gui.ImageButton {
            w = size,
            h = size,
            texture_name = waypoint_icon(waypoint.active, hud_color.hex),
            tooltip = hud_color.name,
            drawborder = false,
            style = FLAT_BUTTON_STYLE,
            on_event = modify_waypoint(i, function(w)
                w.color = ((w.color or 1) % #hud_colors) + 1
            end),
        },

        is_editing and gui.Field {
            name = rename_field,
            default = display_name,
            min_w = RENAME_FIELD_MIN_W,
            h = size,
            expand = true,
            on_key_enter = confirm_rename,
        } or gui.Label {
            label = display_name,
            expand = true,
            align_h = "left",
        },

        gui.ImageButton {
            w = size,
            h = size,
            texture_name = is_editing and "sbz_checkmark.png" or "pencil.png",
            tooltip = is_editing and S("Finish editing") or S("Edit waypoint name"),
            on_event = is_editing and confirm_rename or sbz_ui.clicking(function(p, ctx)
                editing[p:get_player_name()][i] = true
                ctx.form[rename_field] = nil -- Start from the current name
                return true
            end),
        },
    }
end

sbz_ui.register_page("waypoints", {
    build = function(player, ctx, style)
        local waypoints = get_waypoint_data(player)
        local slot_editing = editing[player:get_player_name()]

        local rows = gui.VBox { spacing = BTN_SPACING, expand = true }
        for i = 1, SLOT_COUNT do
            rows[i] = waypoint_row(player, style, i, waypoints.data[i] or {}, slot_editing[i], waypoints.display_pos)
        end

        return gui.VBox {
            gui.Label { label = S("Waypoints") },
            rows,
            gui.Checkbox {
                name = "show_coords",
                label = S("Show Coordinates in HUD"),
                selected = waypoints.display_pos or false,
                align_h = "start",
                on_event = sbz_ui.clicking(function(p, c)
                    local data = get_waypoint_data(p)
                    data.display_pos = c.form.show_coords and true or nil
                    set_waypoint_data(p, data)
                    refresh_all_huds(p, data)
                    return true
                end),
            },
        }, { draw_inventory = false }
    end,
})

-- Inserted first so the HUD elements exist before other join callbacks run;
-- core.register_on_joinplayer has no way to request an earlier position.
table.insert(core.registered_on_joinplayers, 1, function(player)
    local player_name = player:get_player_name()
    hud_ids[player_name] = {}
    editing[player_name] = {}
    refresh_all_huds(player, get_waypoint_data(player))
end)

core.register_on_leaveplayer(function(player)
    local player_name = player:get_player_name()
    hud_ids[player_name] = nil
    editing[player_name] = nil
end)
