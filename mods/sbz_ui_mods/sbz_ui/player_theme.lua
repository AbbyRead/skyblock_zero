-- Resolves themes (see theme_data.lua) into per-player state and the raw
-- formspec_prepend[] string. The prepend is plain formspec text, so it is built
-- with string.format. API reference: https://api.luanti.org/formspec/

local rotate_hue_colorstring = sbz_api.color.rotate_hue_colorstring

local DEFAULT_HUE = 0
local PROTOCOL_MIN_TABLE_FONT = 48
local FONT_SIZE_BIG = 24
local FONT_SIZE_BIGGER = 36

-- Legacy setting names, used when a theme sets no `role`
local LEGACY_HUE_SETTING = "HUE"
local LEGACY_FONT_SETTING = "FONT"

-- Colors may be given as a literal colorspec or a function(config) -> colorspec;
-- this resolves either form down to a plain ColorSpec. Functions always get the
-- raw config (bools stay booleans), whichever config the caller holds.
---@param value ThemeColorValue
---@param config ThemeConfig
---@return ColorString
local function resolve_color_value(value, config)
    if type(value) == "function" then return value(config.raw or config) end
    return value
end

-- Name of the setting with `role`; the first by name if several share it.
---@param theme ThemeDef
---@param role string
---@return string|nil
local function role_setting(theme, role)
    local found
    for name, def in pairs(theme.settings or {}) do
        if def.role == role and (not found or name < found) then found = name end
    end
    return found
end

---@param theme ThemeDef
---@param config ThemeConfig
---@return number
local function theme_hue(theme, config)
    local name = role_setting(theme, "hue")
    if not name and theme.hue_shiftable then name = LEGACY_HUE_SETTING end
    return name and tonumber(config[name]) or DEFAULT_HUE
end

-- Skips rotation at hue 0, so themes that never shift can use any ColorSpec form.
local function rotate(color, hue)
    if hue == 0 then return color end
    return rotate_hue_colorstring(color, hue)
end

-- Resolves a theme's colors table to plain color strings, applying hue rotation.
---@param theme ThemeDef
---@param config ThemeConfig
---@return table<string, ColorString>
local function resolve_colors(theme, config)
    if not theme.colors then return {} end

    local hue = theme_hue(theme, config)
    local resolved = {}

    for key, value in pairs(theme.colors) do
        resolved[key] = rotate(resolve_color_value(value, config), hue)
    end

    return resolved
end

---@param theme ThemeDef
---@param config ThemeConfig
---@return string[]
local function resolve_list_colors(theme, config)
    local hue = theme_hue(theme, config)
    local resolved = {}

    for i, color in ipairs(theme.list_colors or {}) do
        resolved[i] = rotate(resolve_color_value(color, config), hue)
    end

    return resolved
end

---@param theme ThemeDef
---@param config ThemeConfig
---@return { width: number, color: string }|nil
local function resolve_box_border(theme, config)
    local value = theme.box_border
    if not value then return nil end

    return {
        width = value.width,
        color = rotate(resolve_color_value(value.color, config), theme_hue(theme, config)),
    }
end

---@param theme ThemeDef
---@param config ThemeConfig
---@return string|nil color Nil when the theme has no slot icon tint
local function resolve_slot_icon_color(theme, config)
    if not theme.slot_icon_color then return nil end
    return rotate(resolve_color_value(theme.slot_icon_color, config), theme_hue(theme, config))
end

-- The ";font=..." fragment the config applies, if any (see expand_config).
---@param theme ThemeDef
---@param config ThemeConfig
---@return string|nil
local function font_fragment(theme, config)
    local fragment = config[role_setting(theme, "mono_font") or LEGACY_FONT_SETTING]
    if type(fragment) == "string" and fragment ~= "" then return fragment end
end

-- Name used in log messages; themes passed to prepend_from_theme may be ad hoc.
---@param theme ThemeDef
---@return string
local function theme_label(theme)
    return theme.id or theme.name or "?"
end

-- (theme, placeholder) pairs already warned about by substitute
local warned_placeholders = {}

-- Replaces @@KEY placeholders with values from `variables`. An unknown key
-- stays in the text as written, and is logged once per theme.
---@param text string
---@param variables table
---@param theme ThemeDef
---@return string
local function substitute(text, variables, theme)
    return (
        text:gsub("@@([%w_]+)", function(key)
            local value = variables[key]
            local kind = type(value)

            if kind == "string" or kind == "number" then return value end
            -- Bool settings without when_true/when_false stay plain booleans
            if kind == "boolean" then return tostring(value) end

            local label = theme_label(theme)
            local warned_key = label .. "@@" .. key
            if not warned_placeholders[warned_key] then
                warned_placeholders[warned_key] = true
                core.log("warning", ("[sbz_ui] Theme '%s' uses @@%s but has no such setting"):format(label, key))
            end
        end)
    )
end

-- Themes already warned about by warn_if_list_bg_hidden
local warned_list_bg = {}

-- The engine draws slot_bg_normal over a list_bg texture, so an opaque
-- first listcolors entry hides it. Warn once per theme.
---@param theme ThemeDef
---@param resolved string[]|nil Resolved list_colors, if the theme has any
local function warn_if_list_bg_hidden(theme, resolved)
    local id = theme_label(theme)
    if not theme.list_bg or warned_list_bg[id] then return end

    local color = resolved and resolved[1]
    local rgba = color and core.colorspec_to_table(color)
    -- An unparseable color is skipped rather than guessed at
    if color and not rgba then return end

    if not rgba or (rgba.a or 255) == 255 then
        warned_list_bg[id] = true
        core.log(
            "warning",
            ("[sbz_ui] Theme '%s' sets list_bg but list_colors[1] is %s; slot textures will be hidden"):format(
                id,
                color and "opaque" or "missing"
            )
        )
    end
end

-- Settings-style state names with their style_type[] selector suffixes, in output order.
local STATE_SUFFIXES = {
    { "normal", "" },
    { "hovered", ":hovered" },
    { "focused", ":focused" },
    { "pressed", ":pressed" },
}

local TEXT_BUTTON_TYPES = { "button", "button_exit" }
local IMAGE_BUTTON_TYPES = { "image_button", "item_image_button" }
local BUTTONLIKE_TYPES = { "button", "image_button", "item_image_button", "button_exit" }
local FONT_TYPES = {
    "label",
    "vertlabel",
    "button",
    "button_exit",
    "image_button",
    "item_image_button",
    "field",
    "pwdfield",
    "textarea",
    "tabheader",
    "textlist",
}

---Raw stored theme name; "" when unset (use `get_theme_id` for the theme actually in use)
---@param player PlayerRef
---@return string
function sbz_ui.get_theme_name(player)
    return player:get_meta():get_string("theme_name")
end

---Registered id of the theme in use: the stored name, or `default_theme` when unset or no longer registered
---@param player PlayerRef
---@return string
function sbz_ui.get_theme_id(player)
    local name = sbz_ui.get_theme_name(player)

    if sbz_ui.theme_data[name] then return name end

    return sbz_ui.default_theme
end

---Chosen theme, or the default when unset or no longer registered
---@param player PlayerRef
---@return ThemeDef
function sbz_ui.get_theme(player)
    return sbz_ui.theme_data[sbz_ui.get_theme_id(player)]
end

-- Config handling

-- Parses a saved config and keeps only valid values of the theme's own settings;
-- anything else (corrupt, stale or out of range) falls back to the default.
---@param theme ThemeDef
---@param saved string
---@return ThemeConfig
local function parse_config(theme, saved)
    local stored = saved ~= "" and core.deserialize(saved, true) --[[@as ThemeConfig?]] or nil
    if type(stored) ~= "table" then stored = {} end

    local config = {}
    for name, setting in pairs(theme.settings or {}) do
        local value = stored[name]
        if value ~= nil then
            local checked, err = sbz_ui.validate_theme_config_input(setting, value)
            if err == nil then
                value = checked
            else
                value = nil
            end
        end
        if value == nil then value = setting.default end
        config[name] = value
    end

    return config
end

-- Turns a parsed config into the full form get_theme_config returns: raw copy,
-- resolved colors, protocol version, and formspec-ready setting values.
---@param theme ThemeDef
---@param raw ThemeConfig
---@param protocol_version integer
---@return ThemeConfig
local function expand_config(theme, raw, protocol_version)
    local config = table.copy(raw)

    -- Bool settings are about to become fragments; keep the original values
    -- for color functions (see resolve_color_value)
    config.raw = table.copy(raw)

    if theme.colors then config.colors = resolve_colors(theme, config) end

    config.protocol_version = protocol_version

    -- Settings become the formspec text @@KEY substitution splices in
    for name, setting in pairs(theme.settings or {}) do
        if setting.type == "bool" and setting.when_true then
            if config[name] then
                config[name] = setting.when_true
            else
                config[name] = setting.when_false or ""
            end
        elseif setting.type == "string" then
            config[name] = core.formspec_escape(tostring(config[name] or ""))
        end
    end

    return config
end

-- Protocol versions never change during a session
---@type table<string, integer>
local protocol_versions = {}

---@param player PlayerRef
---@return integer
local function protocol_version(player)
    local player_name = player:get_player_name()
    local cached = protocol_versions[player_name]
    if cached then return cached end

    local info = core.get_player_information(player_name)
    if not info then return 0 end

    protocol_versions[player_name] = info.protocol_version or 0
    return protocol_versions[player_name]
end

-- Per-player cache of resolved theme state (see ThemeSnapshot in lua_ls/player_theme.d.lua)
---@type table<string, ThemeSnapshot>
local snapshots = {}

---@param player PlayerRef
---@return ThemeSnapshot
local function snapshot(player)
    local meta = player:get_meta()
    local name_raw = meta:get_string("theme_name")
    local id = sbz_ui.theme_data[name_raw] and name_raw or sbz_ui.default_theme
    local theme = sbz_ui.theme_data[id]
    local config_raw = meta:get_string("theme_config_" .. id)

    local player_name = player:get_player_name()
    local snap = snapshots[player_name]
    if
        snap
        and snap.theme == theme
        and snap.id == id
        and snap.name_raw == name_raw
        and snap.config_raw == config_raw
    then
        return snap
    end

    local raw = parse_config(theme, config_raw)
    local config = expand_config(theme, raw, protocol_version(player))
    snap = {
        theme = theme,
        id = id,
        name_raw = name_raw,
        config_raw = config_raw,
        raw = raw,
        config = config,
        colors = resolve_colors(theme, raw),
        list_colors = resolve_list_colors(theme, raw),
        box_border = resolve_box_border(theme, raw),
        slot_icon_color = resolve_slot_icon_color(theme, raw) or false,
    }
    snapshots[player_name] = snap
    return snap
end

---Drops the cached theme state of a player. Needed only after changing a theme table in place; stored theme name/config changes are detected on their own and leaving players are cleared automatically
---@param player PlayerRef
function sbz_ui.invalidate_theme_cache(player)
    local player_name = player:get_player_name()
    snapshots[player_name] = nil
    protocol_versions[player_name] = nil
end

core.register_on_leaveplayer(function(player)
    sbz_ui.invalidate_theme_cache(player)
end)

---@param t table
---@return table
local function shallow_copy(t)
    local copy = {}
    for key, value in pairs(t) do
        copy[key] = value
    end
    return copy
end

---Saved config validated against the theme's settings (invalid, stale or unknown entries fall back to defaults); a private copy. `raw_config` skips resolving colors, protocol_version and setting fragments
---@param player PlayerRef
---@param raw_config? boolean
---@return ThemeConfig
function sbz_ui.get_theme_config(player, raw_config)
    local snap = snapshot(player)
    return table.copy(raw_config and snap.raw or snap.config)
end

---A private copy
---@param player PlayerRef
---@return table<string, ColorString>
function sbz_ui.get_theme_colors(player)
    return shallow_copy(snapshot(player).colors)
end

---One resolved theme color without copying the table
---@param player PlayerRef
---@param key string
---@return ColorString|nil
function sbz_ui.get_theme_color(player, key)
    return snapshot(player).colors[key]
end

---A private copy of the theme's `list_colors` as plain color strings (hue applied); empty when the theme has none
---@param player PlayerRef
---@return string[]
function sbz_ui.get_theme_list_colors(player)
    return shallow_copy(snapshot(player).list_colors)
end

---@param player PlayerRef
---@return ThemeBoxBorder|nil
function sbz_ui.get_theme_box_border(player)
    local border = snapshot(player).box_border
    return border and shallow_copy(border)
end

-- Add one style_type[] element per state that has a fragment.
---@param prepend string[]
---@param types string[]
---@param shared string
---@param states ThemeButtonStateFragments
---@param variables table
---@param theme ThemeDef
local function add_button_styles(prepend, types, shared, states, variables, theme)
    for _, button_type in ipairs(types) do
        for _, state in ipairs(STATE_SUFFIXES) do
            local fragment = states[state[1]]

            if fragment then
                local style = shared .. substitute(fragment, variables, theme)

                prepend[#prepend + 1] = ("style_type[%s;%s]"):format(button_type .. state[2], style)
            end
        end
    end
end

---Builds the full formspec_prepend[] string for a theme and config (`config` may be nil)
---@param theme ThemeDef
---@param config ThemeConfig
---@return string
function sbz_ui.prepend_from_theme(theme, config)
    config = config or {}

    local prepend = {}
    -- Read-only below, so the config can be used as is
    local variables = config
    local font = font_fragment(theme, config)

    if theme.button then
        -- Substitute @@KEY placeholders in the shared style fragment
        local shared = substitute(theme.button.shared or "", variables, theme)
        local states = theme.button.states or {}
        local image_states = theme.button.image_states or states

        add_button_styles(prepend, TEXT_BUTTON_TYPES, shared, states, variables, theme)
        add_button_styles(prepend, IMAGE_BUTTON_TYPES, shared, image_states, variables, theme)
    end

    if font then
        local types = FONT_TYPES

        -- table[] only supports font styling on newer client protocol versions
        if (config.protocol_version or 0) > PROTOCOL_MIN_TABLE_FONT then
            types = { unpack(FONT_TYPES) }
            types[#types + 1] = "table"
        end

        -- The fragment starts with ";", which style_type does not want
        prepend[#prepend + 1] = ("style_type[%s;%s]"):format(table.concat(types, ","), (font:gsub("^;", "")))
    end

    if theme.background then
        local image = substitute(theme.background.image, variables, theme)
        local middle = theme.background.middle
        if type(middle) == "table" then middle = table.concat(middle, ",") end

        -- With auto_clip (true), x/y are offsets and w/h are ignored: the image covers the whole formspec
        prepend[#prepend + 1] = ("background9[0,0;0,0;%s;true%s]"):format(image, middle and ";" .. middle or "")
    end

    local hue = theme_hue(theme, config)

    if theme.list_colors then
        local resolved = resolve_list_colors(theme, config)

        -- 2, 3 or 5 colors: slot, slot hover, slot border, tooltip background, tooltip text
        prepend[#prepend + 1] = ("listcolors[%s]"):format(table.concat(resolved, ";"))
        warn_if_list_bg_hidden(theme, resolved)
    else
        warn_if_list_bg_hidden(theme, nil)
    end

    if theme.background_color then
        local bg_color = rotate(resolve_color_value(theme.background_color, config), hue)
        prepend[#prepend + 1] = ("bgcolor[%s;true]"):format(tostring(bg_color))
    end

    local colors = resolve_colors(theme, config)

    if colors.text then prepend[#prepend + 1] = ("style_type[*;textcolor=%s]"):format(colors.text) end

    if colors.button_text then
        prepend[#prepend + 1] =
            ("style_type[%s;textcolor=%s]"):format(table.concat(BUTTONLIKE_TYPES, ","), colors.button_text)
    end

    if colors.box then
        prepend[#prepend + 1] = ("style_type[box;colors=%s]"):format(colors.box)

        local box_border = resolve_box_border(theme, config)
        if box_border then
            prepend[#prepend + 1] =
                ("style_type[box;bordercolors=%s;borderwidths=%s]"):format(box_border.color, box_border.width)
        end

        -- table[]/textlist[] styling piggybacks on the box colors above
        prepend[#prepend + 1] = ("tableoptions[border=false;color=%s;background=%s]"):format(
            colors.button_text or colors.text or "",
            colors.box
        )

        if colors.highlight_fg then
            prepend[#prepend + 1] = ("tableoptions[highlight_text=%s]"):format(colors.highlight_fg)
        end

        if colors.highlight_bg then prepend[#prepend + 1] = ("tableoptions[highlight=%s]"):format(colors.highlight_bg) end
    end

    -- Last, so it can override anything above
    if theme.custom_formspec then prepend[#prepend + 1] = substitute(theme.custom_formspec, variables, theme) end

    return table.concat(prepend)
end

---Rebuilds and applies the player's formspec_prepend[]; returns it
---@param player PlayerRef
---@return string
function sbz_ui.update_theme(player)
    local snap = snapshot(player)
    local prepend = sbz_ui.prepend_from_theme(snap.theme, snap.config)

    player:set_formspec_prepend(prepend)

    return prepend
end

---Background image path with `@@KEY` substituted. Themes without a background fall back to the default theme, then to the first theme that has one (with that theme's own config); "" if none has
---@param player PlayerRef
---@return string
function sbz_ui.get_theme_background(player)
    local snap = snapshot(player)

    if snap.theme.background then
        snap.background = snap.background or substitute(snap.theme.background.image, snap.config, snap.theme)
        return snap.background
    end

    -- Fall back to the default theme, then to the first theme that has a background
    for _, id in ipairs { sbz_ui.default_theme, unpack(sbz_ui.theme_order) } do
        local candidate = sbz_ui.theme_data[id]

        if candidate and candidate.background then
            -- Substitute with the config of the theme the image belongs to
            local saved = player:get_meta():get_string("theme_config_" .. id)
            local config = expand_config(candidate, parse_config(candidate, saved), protocol_version(player))

            return substitute(candidate.background.image, config, candidate)
        end
    end

    return ""
end

---`texture` tinted with the theme's `slot_icon_color`; unchanged when the theme has none
---@param player PlayerRef
---@param texture string
---@return string
function sbz_ui.get_slot_icon_texture(player, texture)
    local color = snapshot(player).slot_icon_color

    if not color then return texture end

    -- ":alpha" recolors the glyph and keeps its own transparency
    return ("%s^[colorize:%s:alpha"):format(texture, color)
end

---@param theme ThemeDef
---@param config ThemeConfig
---@return string
local function build_hypertext_prepend(theme, config)
    local tags = theme.hypertext_tags

    if not tags then return "" end

    local colors = resolve_colors(theme, config)
    local result = ""

    if tags.global then
        local font = font_fragment(theme, config) and "font=mono " or ""
        --cspell:disable-next-line
        result = result .. ("<global %scolor=%s>"):format(font, colors[tags.global] or "")
    end

    if tags.big then
        result = result .. ("<tag name=big color=%s size=%d>"):format(colors[tags.big] or "", FONT_SIZE_BIG)
    end
    if tags.bigger then
        result = result .. ("<tag name=bigger color=%s size=%d>"):format(colors[tags.bigger] or "", FONT_SIZE_BIGGER)
    end
    if tags.mono then result = result .. ("<tag name=mono color=%s font=mono>"):format(colors[tags.mono] or "") end

    return result
end

-- hypertext[] does not inherit anything from formspec_prepend[], so this is
-- the only place theme tags are applied. Without `theme` and `config`, uses the
-- player's own (cached).
---Theme tags for standalone hypertext[] strings; with neither `theme` nor `config`, uses the player's own theme (cached)
---@param player PlayerRef
---@param theme? ThemeDef
---@param config? ThemeConfig
---@return string
function sbz_ui.get_hypertext_prepend(player, theme, config)
    if theme == nil and config == nil then
        local snap = snapshot(player)
        local hypertext = snap.hypertext or build_hypertext_prepend(snap.theme, snap.config)
        snap.hypertext = hypertext
        return hypertext
    end

    return build_hypertext_prepend(theme or sbz_ui.get_theme(player), config or sbz_ui.get_theme_config(player))
end

-- Actions

-- Theme ids that were renamed: old id -> current id
local renamed_themes = { builtin = "utilitarian" }

---Moves a saved theme choice and its settings from renamed theme ids to the current ids (see `renamed_themes` in player_theme.lua); idempotent, runs on join
---@param player PlayerRef
function sbz_ui.migrate_theme_names(player)
    local meta = player:get_meta()

    for old, new in pairs(renamed_themes) do
        if meta:get_string("theme_name") == old then meta:set_string("theme_name", new) end

        local old_key, new_key = "theme_config_" .. old, "theme_config_" .. new
        local saved = meta:get_string(old_key)

        if saved ~= "" then
            -- Settings already saved under the new id win
            if meta:get_string(new_key) == "" then meta:set_string(new_key, saved) end
            meta:set_string(old_key, "")
        end
    end
end

-- Callback errors are fatal in the engine, so a broken theme must not abort the join.
core.register_on_joinplayer(function(player)
    local ok, err = pcall(function()
        sbz_ui.migrate_theme_names(player)
        sbz_ui.update_theme(player)
    end)
    if ok then return end

    core.log("error", ("[sbz_ui] Applying the theme of %s failed: %s"):format(player:get_player_name(), err))
    player:set_formspec_prepend("")
end)
