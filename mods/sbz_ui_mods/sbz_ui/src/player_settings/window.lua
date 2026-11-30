local S = core.get_translator("sbz_ui")
local gui = flow.widgets

local window = {}

---Set by the composition root: reopens the inventory, which this window must not know about.
---@type fun(player: PlayerRef)|nil
local show_inventory

---@param opts { show_inventory: fun(player: PlayerRef) }
function window.wire(opts)
    show_inventory = opts.show_inventory
end

local ROW_SPACING = 0.5
local SIDEBAR_BTN_MIN_W = 3
local CLOSE_BTN_SIZE = 0.6

local FIELD_MIN_W = 5
local VOL_MIN = 0
local VOL_MAX = 100
local VOL_FADE_STEP = 4

-- =========================================================================
-- WORKAROUND (Engine Sound Fade): +0.001 offset prevents sound handle deletion
-- at zero volume in older Luanti engine versions.
-- REMOVE AFTER: Luanti engine update fixing zero-volume sound_fade handling.
-- =========================================================================
local VOL_FADE_HACK = 0.001

local HOTBAR_SLOTS_MIN = 1
local HOTBAR_SLOTS_MAX = 32
local HOTBAR_ROW_SIZE = 22 -- Slots in one hotbar row
local HUDBARS_INIT_DELAY = 0.5

-- Notify the (optional) hudbars integration about the shown hotbar rows.
---@param player PlayerRef
---@param rows integer
local function update_positions(player, rows)
    if type(update_hudbar_positions) == "function" then update_hudbar_positions(player, rows * HOTBAR_ROW_SIZE) end
end

-- HUD / inventory screen

---@param player PlayerRef
---@param ctx table
---@return table widget
local function hud_screen(player, ctx)
    local meta = player:get_meta()

    ---@param rows integer
    local function set_rows(rows)
        meta:set_int("hotbar_rows", rows)
        update_positions(player, rows)
    end

    -- Lite mode has no room beside the field for the checkbox, so it goes underneath
    local lite = sbz_ui.get_style(player).is_lite_mode
    local hotbar_row = lite and gui.VBox or gui.HBox

    return gui.VBox {
        spacing = ROW_SPACING,
        gui.Checkbox {
            name = "autohide_hp",
            label = S("Autohide HP"),
            selected = meta:get_int("no_autohide_hp") ~= 1,
            on_event = sbz_ui.clicking(function(p, c)
                p:get_meta():set_int("no_autohide_hp", c.form.autohide_hp and 0 or 1)
            end),
        },
        hotbar_row {
            gui.Field {
                name = "hotbar_size",
                label = S("Hotbar Slots"),
                default = tostring(player:hud_get_hotbar_itemcount()),
                min_w = FIELD_MIN_W,
                enter_after_edit = true,
                on_key_enter = function(p, c)
                    local size = tonumber(c.form.hotbar_size)
                    if not size then return false end
                    size = math.floor(sbz_api.clamp(size, HOTBAR_SLOTS_MIN, HOTBAR_SLOTS_MAX))
                    p:get_meta():set_int("hotbar_size", size)
                    p:hud_set_hotbar_itemcount(size)
                    -- Guess the row count from the slot count
                    local rows = size > HOTBAR_ROW_SIZE and 2 or 1
                    c.form.hotbar_size = tostring(size)
                    c.form.cb_double_row = rows == 2
                    set_rows(rows)
                    return true
                end,
            },
            -- The server can't see the client's hotbar rows, so the player states them
            gui.Checkbox {
                name = "cb_double_row",
                label = S("Raise Damage/Breath Bars"),
                selected = meta:get_int("hotbar_rows") == 2,
                align_v = "bottom",
                on_event = sbz_ui.clicking(function(_, c)
                    set_rows(c.form.cb_double_row and 2 or 1)
                end),
            },
        },
        gui.Field {
            name = "zoom_fov",
            label = S("Zoom FOV"),
            default = tostring(player:get_properties().zoom_fov),
            enter_after_edit = true,
            on_key_enter = function(p, c)
                local zoom = tonumber(c.form.zoom_fov)
                if not zoom then return false end
                p:get_meta():set_float("zoom_fov", zoom)
                p:set_properties { zoom_fov = zoom }
                return false
            end,
        },
        -- Also available as /ui_lite
        gui.Checkbox {
            name = "cb_lite_mode",
            label = S("Lite mode (compact inventory)"),
            selected = sbz_ui.get_setting(player, "lite") == true,
            on_event = sbz_ui.clicking(function(p, c)
                sbz_ui.set_setting(p, "lite", c.form.cb_lite_mode)
                return true -- Redraw at the new window size
            end),
        },
    }
end

-- BGM volume screen

---@param player PlayerRef
---@param ctx table
---@return table widget
local function bgm_screen(player, ctx)
    local pmeta = player:get_meta()
    local volume = VOL_MAX -- Anything above only adjusts fade length
    if pmeta:get_int("has_set_volume") == 1 then volume = math.min(VOL_MAX, pmeta:get_int("bgm_volume")) end
    volume = ctx.form.bgm_slider or volume

    local scroll_container_h = 0.6

    -- The scroll children shall rise.
    local scroll_children = {
        h = scroll_container_h,
        scrollbar_name = "bgm_slider",
        orientation = "vertical",
        scroll_factor = 1,
    }
    -- A scroll container with 101 labels tied to bgm_slider prevents the scrollbar
    -- nubbin from getting dropped when the formspec is re-rendered continuously during dragging.
    for i = 0, 100 do
        local label_spec = {
            type = "label",
            y = i + 0.25,
            align_h = "center",
            label = tostring(i) .. "%",
            style = { font_size = "*1.5" },
        }
        table.insert(scroll_children, label_spec)
    end

    return gui.VBox {
        spacing = 0,
        sbz_ui.hypertext(
            player,
            { w = 1, h = 1.2, text = S("Adjust BGM Volume") },
            "<mono><big><center>%s</center></big></mono>"
        ),
        gui.VBox {
            spacing = 0,
            -- Magic trick to make it seem like the percent indicator updates while dragging
            gui.Stack {
                align_h = "center",
                gui.ScrollContainer(scroll_children),
            },
            gui.ScrollbarOptions {
                opts = { min = VOL_MIN, max = VOL_MAX, smallstep = 1, largestep = 10, thumbsize = 5 },
            },
            gui.Scrollbar {
                name = "bgm_slider",
                orientation = "horizontal",
                h = 0.8,
                padding = 0.3,
                value = volume,
                on_event = function(p, c)
                    if type(c.form.bgm_slider) ~= "number" then return false end
                    local value = math.min(VOL_MAX, math.max(VOL_MIN, c.form.bgm_slider))
                    c.form.bgm_slider = value -- Keep the slider and label in range too
                    local meta = p:get_meta()
                    meta:set_int("bgm_volume", value)
                    meta:set_int("has_set_volume", 1) -- Distinguishes "set to 0" from "never touched"

                    local handle = sbz_api.bgm_handles[p:get_player_name()]
                    if handle then core.sound_fade(handle, VOL_FADE_STEP, (value / VOL_MAX) + VOL_FADE_HACK) end
                    return false -- returning false prevents formspec re-rendering from dropping the nubbin
                end,
            },
        },
    }
end

-- Chat message settings

local CHAT_MESSAGE_MODES = {
    { value = "default", label = S("Default") },
    { value = "show_always", label = S("Always") },
    { value = "show_never", label = S("Never") },
}

---Build a row with three selectable options.
---@param player PlayerRef
---@param title string
---@param meta_key string
local function chat_message_mode_row(player, title, meta_key)
    local current = player:get_meta():get_string(meta_key)
    if current == "" then current = "default" end

    local pal = sbz_ui.get_theme(player).palette or sbz_ui.default_palette
    local buttons = {
        spacing = ROW_SPACING,
    }

    for _, mode in ipairs(CHAT_MESSAGE_MODES) do
        -- Capture this iteration's value for the event callback.
        local mode_value = mode.value
        buttons[#buttons + 1] = gui.Button {
            label = mode.label,
            min_w = 2.5,
            style = current == mode_value and { bgcolor = pal.neutral_green } or nil,

            on_event = function(p)
                p:get_meta():set_string(meta_key, mode_value == "default" and "" or mode_value)

                sbz_ui.play_click(p:get_player_name())
                return true
            end,
        }
    end

    return gui.VBox {
        spacing = 0,
        sbz_ui.hypertext(player, { w = 1, h = 0.7, text = title }, "<b>%s</b>"),
        gui.HBox(buttons),
    }
end

---@param player PlayerRef
---@param ctx table
local function login_messages_screen(player, ctx)
    local children = {
        spacing = ROW_SPACING,
    }

    -- Version message
    children[#children + 1] = chat_message_mode_row(player, S("Show Game Version"), "sbz_chat_version_mode")
    children[#children + 1] = gui.Spacer { h = 0.01 }

    -- Individual Messages
    for _, reminder in ipairs(sbz_api.chat_message_reminders) do
        children[#children + 1] = chat_message_mode_row(player, reminder.label, "sbz_chat_reminder_" .. reminder.key)
        children[#children + 1] = gui.Spacer { h = 0.01 }
    end

    return gui.VBox(children)
end

sbz_ui.register_player_settings_screen {
    display_name = S("HUD/Inventory"),
    name = "hud",
    build = hud_screen,
}
sbz_ui.register_player_settings_screen {
    display_name = S("BGM volume"),
    name = "bgm",
    build = bgm_screen,
}
sbz_ui.register_player_settings_screen {
    display_name = S("Login Messages"),
    name = "login_messages",
    build = login_messages_screen,
}

-- Shell: sidebar with one button per screen, selected screen on the right

---@type fun(player: PlayerRef|string): { selected: string|nil } Last viewed screen, kept until leave
local window_session_of = sbz_ui.player_store.register("player_settings.window", function()
    return {}
end)

---Flow form of the Player Settings screen
---@type flow.Form
sbz_ui.settings_form = flow.make_gui(function(player, ctx)
    local min = sbz_ui.window_min_size(sbz_ui.get_style(player))
    local pal = sbz_ui.get_theme(player).palette or sbz_ui.default_palette
    local selected = sbz_ui.settings_screens[1]
    for _, screen in ipairs(sbz_ui.settings_screens) do
        if screen.name == ctx.selected then selected = screen end
    end

    local sidebar = gui.VBox {
        sbz_ui.big_hypertext(player, { w = 1, h = 1.5, text = S("Player Settings") }),
    }
    for _, screen in ipairs(sbz_ui.settings_screens) do
        sidebar[#sidebar + 1] = gui.Button {
            label = screen.display_name,
            min_w = SIDEBAR_BTN_MIN_W,
            style = screen == selected and { bgcolor = pal.neutral_green } or nil,
            on_event = function(p, c)
                if c.selected == screen.name then return false end
                sbz_ui.play_click(p:get_player_name())
                c.selected = screen.name
                window_session_of(p).selected = screen.name
                return true
            end,
        }
    end

    -- The screen fills its panel; the panel fills the window beside the sidebar
    local screen = selected.build(player, ctx)
    screen.expand = true
    local content = sbz_ui.panel(player, gui.VBox { screen })
    content.expand = true

    -- Overlaid on the window's top-right corner, so it takes no layout room
    local close = gui.Button {
        label = "X",
        w = CLOSE_BTN_SIZE,
        h = CLOSE_BTN_SIZE,
        align_h = "right",
        align_v = "top",
        tooltip = S("Back to inventory"),
        on_event = sbz_ui.clicking(function(p)
            if show_inventory then show_inventory(p) end
            return false
        end),
    }
    return gui.Stack {
        gui.HBox {
            spacing = sbz_ui.metrics.column_gap,
            min_w = min.w,
            min_h = min.h,
            sbz_ui.panel(player, sidebar),
            content,
        },
        close,
    }
end)

---Redraw the settings window of one player, if it is open. Handed to screens through the window context.
---@param player_name string
local function request_redraw(player_name)
    sbz_ui.settings_form:update_where(function(p)
        return p:get_player_name() == player_name
    end)
end

---Opens the settings form on the last viewed screen
---@param player PlayerRef
function sbz_ui.show_settings_formspec(player)
    sbz_ui.settings_form:show(player, {
        selected = window_session_of(player).selected,
        -- Lets children ask for a redraw without knowing the form (see theme_preview)
        request_redraw = request_redraw,
    })
end

-- Re-apply persisted HUD settings whenever the player (re)joins
core.register_on_joinplayer(function(player)
    local pm = player:get_meta()
    local size = pm:get_int("hotbar_size")
    if size > 0 then player:hud_set_hotbar_itemcount(size) end

    local zoom = pm:get_float("zoom_fov")
    if zoom > 0 then player:set_properties { zoom_fov = zoom } end

    local rows = pm:get_int("hotbar_rows")
    if rows > 0 then
        local player_name = player:get_player_name()
        -- Delayed so hudbars (if present) has finished its own on_joinplayer setup first
        core.after(HUDBARS_INIT_DELAY, function()
            local current = core.get_player_by_name(player_name)
            if current then update_positions(current, rows) end
        end)
    end
end)

return window
