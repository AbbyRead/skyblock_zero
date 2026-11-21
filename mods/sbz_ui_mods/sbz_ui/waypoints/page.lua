local S = core.get_translator("sbz_ui")
local gui = flow.widgets
local model = sbz_ui.waypoints

local BTN_SPACING = sbz_ui.metrics.btn_gap
local RENAME_FIELD_MIN_W = 3.5
local COORDS_MIN_W = 2.2

local FLAG_SHEET = "flag_wave.png"
local FLAG_FRAMES = 6
local FLAG_FRAME_MS = 120
local FLAG_INSET = 0.06 -- Match the button's inner image area

-- Shared by the icon buttons that draw their own look
local FLAT_BUTTON_STYLE = {
    bgcolor = "#00000000", -- No button outline
    bgcolor_hovered = "#00000000", -- No hover brightening
    content_offset = 0, -- No movement when pressed
}

-- Session state, created on join and dropped on leave.
---@type table<string, table<integer, true>> Player name -> slots whose name is being edited
local editing = {}

---Build an on_event handler that applies `change` to one slot, saves it,
---refreshes its HUD element and redraws the page.
---@param i integer Waypoint slot index
---@param change fun(waypoint: WaypointDef, player: PlayerRef, ctx: PlayerUIState)
---@return fun(player: PlayerRef, ctx: PlayerUIState): boolean
local function modify_waypoint(i, change)
    return sbz_ui.clicking(function(player, ctx)
        model.update_slot(player, i, function(waypoint)
            change(waypoint, player, ctx)
        end)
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
    local hud_color = model.hud_colors[waypoint.color or 1]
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
                local pos = (model.get_data(p).data[i] or {}).world_pos
                if not pos then return false end
                core.sound_play("teleport", { to_player = p:get_player_name() })
                p:set_pos(pos)
                return false
            end,
        } or gui.Nil {},

        gui.Label {
            label = model.format_coords(waypoint.world_pos or vector.new()),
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
                w.color = ((w.color or 1) % #model.hud_colors) + 1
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
        local waypoints = model.get_data(player)
        local slot_editing = editing[player:get_player_name()]

        local rows = gui.VBox { spacing = BTN_SPACING, expand = true }
        for i = 1, model.SLOT_COUNT do
            rows[i] = waypoint_row(player, style, i, waypoints.data[i] or {}, slot_editing[i], waypoints.display_pos)
        end

        local body = gui.VBox {
            gui.Label { label = S("Waypoints") },
            rows,
            gui.Checkbox {
                name = "show_coords",
                label = S("Show Coordinates in HUD"),
                selected = waypoints.display_pos or false,
                align_h = "start",
                on_event = sbz_ui.clicking(function(p, c)
                    model.set_display_pos(p, c.form.show_coords)
                    return true
                end),
            },
        }
        return body, { draw_inventory = false }
    end,
})

-- Inserted first, like the model's callback, so the state exists before any other join callback can build the page.
table.insert(core.registered_on_joinplayers, 1, function(player)
    editing[player:get_player_name()] = {}
end)

core.register_on_leaveplayer(function(player)
    editing[player:get_player_name()] = nil
end)
