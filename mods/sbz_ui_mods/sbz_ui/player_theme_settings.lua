local S = core.get_translator("sbz_ui")
local gui = flow.widgets

local SLIDER_VALUE_W = 1.6 -- Room for the value label left of the scrollbar
local SLIDER_BAR_H = 0.4
local SLIDER_THUMB_DIVISOR = 20 -- Thumb spans 1/20 of the range

-- Lite mode has the inventory's fixed window size, and only the preview may scroll, so the
-- rest is laid out tighter. The description takes whatever height is left, from `desc_h` up.
-- =========================================================================
-- WORKAROUND (Flow Mono-Font Width): Explicit width floors (list_w) because
-- Flow underestimates button text width when using monospace fonts.
-- REMOVE AFTER: Flow library update supporting automatic mono-font sizing.
-- =========================================================================
local NORMAL = { spacing = 0.3, desc_h = 3, list_w = 2.8 }
local COMPACT = { spacing = 0.15, desc_h = 1.5, list_w = 2.4 }
local SETTINGS_TAB_POSITION = 1
local CONFIG_PREFIX = "config_" -- Distinguishes config widgets from the rest of ctx.form

---Drops remembered config values so widgets show the stored config again.
---@param ctx table
local function forget_config_values(ctx)
    for key in pairs(ctx.form) do
        if key:sub(1, #CONFIG_PREFIX) == CONFIG_PREFIX then ctx.form[key] = nil end
    end
end

---Applies the player's current theme. The inventory form bakes theme-dependent
---widgets in when built (icon tints, panels, slot textures), so it is rebuilt too.
---@param player PlayerRef
local function apply_theme(player)
    sbz_ui.update_theme(player)
    sbz_ui.refresh(player)
end

---Validates the config values currently held by the form and stores the ones
---that changed. Nothing is written or rebuilt when nothing changed.
---@param player PlayerRef
---@param ctx table
---@return boolean redraw
local function apply_config(player, ctx)
    local theme = sbz_ui.get_theme(player)
    local theme_id = sbz_ui.get_theme_id(player)
    local config = sbz_ui.get_theme_config(player, true)
    local changed, failed = false, false

    for setting_name, setting_def in pairs(theme.settings or {}) do
        local key = CONFIG_PREFIX .. setting_name
        local value = ctx.form[key]
        if value ~= nil then
            local checked, errmsg = sbz_ui.validate_theme_config_input(setting_def, value)
            if errmsg then
                core.chat_send_player(player:get_player_name(), S("Issue while configuring: ") .. errmsg)
                ctx.form[key] = nil -- Show the stored value again
                failed = true
            elseif config[setting_name] ~= checked then
                config[setting_name] = checked
                changed = true
            end
        end
    end

    if changed then
        player:get_meta():set_string("theme_config_" .. theme_id, core.serialize(config))
        apply_theme(player)
    end
    return changed or failed
end

---@param player PlayerRef
---@param ctx table
---@return boolean redraw
local function reset_config(player, ctx)
    local meta = player:get_meta()
    local key = "theme_config_" .. sbz_ui.get_theme_id(player)
    local had_config = meta:get_string(key) ~= ""

    forget_config_values(ctx)
    if had_config then
        -- Empty reverts to schema defaults on next read
        meta:set_string(key, "")
        apply_theme(player)
    end
    return true
end

---@param name string Theme id
---@param selected boolean
---@param pal table
---@return table widget
local function theme_button(name, selected, pal)
    local theme_def = sbz_ui.theme_data[name]
    return gui.Button({
        label = theme_def.name or name,
        style = selected and { bgcolor = pal.neutral_green } or nil,
        on_event = sbz_ui.clicking(function(p, c)
            if selected then return false end
            p:get_meta():set_string("theme_name", name)
            forget_config_values(c)
            apply_theme(p)
            return true
        end),
    })
end

---Widget used for a setting: its `widget` property when it fits, else by type.
---@param setting_def ThemeSettingDef
---@return "checkbox"|"slider"|"field"
local function widget_kind(setting_def)
    if setting_def.type == "bool" then return "checkbox" end
    local numeric = setting_def.type == "int" or setting_def.type == "float"
    if setting_def.widget == "slider" and numeric and setting_def.min and setting_def.max then return "slider" end
    return "field"
end

---One config widget for a theme setting, by its type.
---@param name string
---@param setting_def ThemeSettingDef
---@param value any
---@return table widget
local function config_widget(name, setting_def, value)
    local widget_name = CONFIG_PREFIX .. name
    local kind = widget_kind(setting_def)

    if kind == "checkbox" then
        return gui.Checkbox({
            name = widget_name,
            label = setting_def.description,
            selected = value,
            on_event = sbz_ui.clicking(apply_config),
        })
    end

    if kind == "slider" then
        local min_val, max_val = assert(setting_def.min), assert(setting_def.max)
        local current = value or setting_def.default or min_val
        return gui.VBox({
            spacing = 0.1,
            gui.Label({ label = setting_def.description }),
            gui.HBox({
                spacing = 0.2,
                gui.Label({ label = tostring(current), min_w = SLIDER_VALUE_W }),
                gui.ScrollbarOptions({
                    opts = {
                        min = min_val,
                        max = max_val,
                        smallstep = 1,
                        largestep = 10,
                        thumbsize = math.max(1, math.ceil((max_val - min_val) / SLIDER_THUMB_DIVISOR)),
                    },
                }),
                gui.Scrollbar({
                    name = widget_name,
                    orientation = "horizontal",
                    w = 1,
                    h = SLIDER_BAR_H,
                    expand = true,
                    value = current,
                    on_event = apply_config,
                }),
            }),
        })
    end

    return gui.Field({
        name = widget_name,
        label = setting_def.description,
        default = value == nil and "" or tostring(value),
        enter_after_edit = true,
        on_key_enter = apply_config,
    })
end

---Themes screen: fixed-width theme list on the left; on the right the config panel,
---generated from the selected theme's `settings` schema, above a live preview that
---takes the remaining height.
---@param player PlayerRef
---@param ctx table
---@return table widget
local function build_themes_screen(player, ctx)
    local selected_theme = sbz_ui.get_theme(player)
    local selected_name = sbz_ui.get_theme_id(player)
    local player_defaults = sbz_ui.get_theme_config(player, true)
    local pal = selected_theme.palette or sbz_ui.default_palette
    local m = sbz_ui.get_style(player).is_lite_mode and COMPACT or NORMAL

    -- The description is expanded and bottom-aligned, so it takes the slack under the buttons
    local list = gui.VBox({ spacing = m.spacing, min_w = m.list_w, gui.Label({ label = S("Themes") }) })
    for _, name in ipairs(sbz_ui.theme_order) do
        list[#list + 1] = theme_button(name, name == selected_name, pal)
    end
    list[#list + 1] = sbz_ui.hypertext(
        player,
        { w = 1, h = m.desc_h, expand = true, text = core.hypertext_escape(selected_theme.description) },
        "<global valign=bottom halign=left>%s"
    )

    local config = gui.VBox({ spacing = m.spacing, gui.Label({ label = S("Theme configuration") }) })
    local settings = selected_theme.settings
    if not settings then
        config[#config + 1] = gui.Label({ label = S("This theme cannot be configured") })
    else
        -- Sorted so the widget order is deterministic
        local ordered = {}
        for key in pairs(settings) do
            ordered[#ordered + 1] = key
        end
        table.sort(ordered)
        for _, key in ipairs(ordered) do
            config[#config + 1] = config_widget(key, settings[key], player_defaults[key])
        end

        config[#config + 1] = gui.Button({
            label = S("Reset to defaults"),
            align_h = "left",
            on_event = sbz_ui.clicking(reset_config),
        })
    end

    -- Rebuilt with the form, so the preview follows every theme and config change
    local preview = sbz_ui.panel(player, sbz_ui.theme_preview(player, ctx))
    preview.expand = true

    return gui.HBox({
        spacing = sbz_ui.metrics.column_gap,
        sbz_ui.panel(player, list),
        gui.VBox({
            expand = true,
            sbz_ui.panel(player, config),
            preview,
        }),
    })
end

-- Inserted at the front, so Themes is the first tab (and the default one)
sbz_ui.register_player_settings_screen({
    display_name = S("Themes"),
    name = "themes",
    build = build_themes_screen,
}, SETTINGS_TAB_POSITION)
