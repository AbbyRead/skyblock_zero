local S = core.get_translator("sbz_ui")

sbz_ui.DEFAULT_STRING_MAX_LENGTH = 64

-- The API only has core.is_nan; this also rejects infinity.
---@param value number
---@return boolean
local function is_finite(value)
    return value == value and value ~= math.huge and value ~= -math.huge
end

function sbz_ui.validate_theme_config_input(setting_def, value)
    local t = setting_def.type
    if t == "int" or t == "float" then
        value = tonumber(value)
        if not value or not is_finite(value) then return false, S("Value needs to be a number") end
        if t == "int" and value % 1 ~= 0 then
            return false, S("Value is an integer, meaning that it can't have a decimal part")
        end
        if setting_def.max and value > setting_def.max then
            return false, S("Value too large, max value: @1", setting_def.max)
        end
        if setting_def.min and value < setting_def.min then
            return false, S("Value too small, min value: @1", setting_def.min)
        end
        return value
    elseif t == "bool" then
        if type(value) == "boolean" then return value end
        return false, S("Invalid boolean input")
    elseif t == "string" then
        if type(value) ~= "string" then return false, S("Value needs to be text") end
        local max_length = setting_def.max_length or sbz_ui.DEFAULT_STRING_MAX_LENGTH
        if #value > max_length then return false, S("Value too long, max length: @1", max_length) end
        if value:find("%c") then return false, S("Value contains invalid characters") end
        return value
    end
    return nil, S("Unknown setting type: @1", t)
end

-- Schema validation

-- Setting types each role and widget may be used with
local ROLE_TYPES = { hue = { int = true, float = true }, mono_font = { bool = true } }
local WIDGET_TYPES = {
    slider = { int = true, float = true },
    field = { int = true, float = true, string = true },
    checkbox = { bool = true },
}
-- Keys read_config adds to a config table
local RESERVED_SETTINGS = { raw = true, colors = true, protocol_version = true }
-- listcolors[] only has 2, 3 and 5 argument forms
local LIST_COLOR_COUNTS = { [2] = true, [3] = true, [5] = true }
local TEXTURE_EXTENSIONS = { png = true, jpg = true, jpeg = true, bmp = true, tga = true }
-- Provided by the engine's base texture pack
local ENGINE_TEXTURES = { ["blank.png"] = true, ["unknown_item.png"] = true, ["unknown_node.png"] = true }

---@param color any
---@return boolean
local function color_ok(color)
    return type(color) == "function" or core.colorspec_to_table(color) ~= nil
end

---@param theme ThemeDef
---@return string[][] texts { where, text } pairs of strings that may hold textures or @@KEY placeholders
local function theme_texts(theme)
    local texts = {}
    local function add(where, text)
        if type(text) == "string" then texts[#texts + 1] = { where, text } end
    end

    local button = theme.button or {}
    add("button.shared", button.shared)
    for _, group in ipairs { "states", "image_states" } do
        for state, fragment in pairs(button[group] or {}) do
            add(("button.%s.%s"):format(group, state), fragment)
        end
    end
    add("background.image", theme.background and theme.background.image)
    add("custom_formspec", theme.custom_formspec)
    return texts
end

function sbz_ui.validate_theme(theme)
    local problems = {}
    local function problem(fmt, ...)
        problems[#problems + 1] = fmt:format(...)
    end

    if type(theme.name) ~= "string" or theme.name == "" then problem("name is missing") end
    if type(theme.description) ~= "string" then problem("description is missing") end

    local settings = theme.settings or {}
    local role_owner = {}
    for name, def in pairs(settings) do
        local label = "setting " .. tostring(name)
        if type(name) ~= "string" or not name:match("^[%w_]+$") then
            problem("%s: name must match [%%w_]+", label)
        elseif RESERVED_SETTINGS[name] then
            problem("%s: name is reserved", label)
        end

        if type(def) ~= "table" then
            problem("%s: definition is not a table", label)
        elseif def.type ~= "bool" and def.type ~= "int" and def.type ~= "float" and def.type ~= "string" then
            problem("%s: unknown type %s", label, tostring(def.type))
        else
            if type(def.description) ~= "string" then problem("%s: description is missing", label) end

            local numeric = def.type == "int" or def.type == "float"
            for _, bound in ipairs { "min", "max" } do
                local value = def[bound]
                if value ~= nil and not (numeric and type(value) == "number" and is_finite(value)) then
                    problem("%s: %s must be a finite number on an int/float setting", label, bound)
                end
            end
            if numeric and type(def.min) == "number" and type(def.max) == "number" and def.min > def.max then
                problem("%s: min is above max", label)
            end
            if
                def.max_length ~= nil
                and (def.type ~= "string" or type(def.max_length) ~= "number" or def.max_length < 1)
            then
                problem("%s: max_length must be a positive number on a string setting", label)
            end
            if (def.when_true ~= nil or def.when_false ~= nil) and def.type ~= "bool" then
                problem("%s: when_true/when_false are for bool settings", label)
            end

            local _, err = sbz_ui.validate_theme_config_input(def, def.default)
            if def.default == nil or err then problem("%s: default is missing or invalid", label) end

            if def.widget ~= nil and not (WIDGET_TYPES[def.widget] and WIDGET_TYPES[def.widget][def.type]) then
                problem("%s: widget %s does not fit type %s", label, tostring(def.widget), def.type)
            end
            if def.widget == "slider" and not (type(def.min) == "number" and type(def.max) == "number") then
                problem("%s: a slider needs min and max", label)
            end

            if def.role ~= nil then
                if not (ROLE_TYPES[def.role] and ROLE_TYPES[def.role][def.type]) then
                    problem("%s: role %s does not fit type %s", label, tostring(def.role), def.type)
                elseif role_owner[def.role] then
                    problem("%s: role %s is already used by %s", label, def.role, role_owner[def.role])
                else
                    role_owner[def.role] = name
                end
                if def.role == "mono_font" and type(def.when_true) ~= "string" then
                    problem("%s: role mono_font needs a when_true fragment", label)
                end
            elseif name == "HUE" or name == "FONT" then
                problem(
                    '%s: legacy name without a role; set role = "%s"',
                    label,
                    name == "HUE" and "hue" or "mono_font"
                )
            end
        end
    end

    -- Placeholders must refer to settings
    for _, pair in ipairs(theme_texts(theme)) do
        for key in pair[2]:gmatch("@@([%w_]+)") do
            if not settings[key] then problem("%s uses @@%s but there is no such setting", pair[1], key) end
        end
    end

    if theme.list_colors then
        if not LIST_COLOR_COUNTS[#theme.list_colors] then
            problem("list_colors needs 2, 3 or 5 entries, has %d", #theme.list_colors)
        end
        for i, color in ipairs(theme.list_colors) do
            if not color_ok(color) then problem("list_colors[%d] is not a color", i) end
        end
    end

    for key, color in pairs(theme.colors or {}) do
        if not color_ok(color) then problem("colors.%s is not a color", tostring(key)) end
    end
    for _, key in ipairs { "background_color", "slot_icon_color" } do
        if theme[key] ~= nil and not color_ok(theme[key]) then problem("%s is not a color", key) end
    end
    if theme.box_border then
        if not color_ok(theme.box_border.color) then problem("box_border.color is not a color") end
        if type(theme.box_border.width) ~= "number" or not is_finite(theme.box_border.width) then
            problem("box_border.width is not a number")
        end
    end
    if theme.background and type(theme.background.image) ~= "string" then problem("background.image is missing") end

    for tag, key in pairs(theme.hypertext_tags or {}) do
        if not (theme.colors and theme.colors[key]) then
            problem("hypertext_tags.%s uses missing color %s", tag, tostring(key))
        end
    end

    return problems
end

-- Texture names found in one theme string
---@param text string
---@param found table<string, true>
local function collect_textures(text, found)
    for token in text:gmatch("[%w_%-%.]+") do
        local ext = token:match("%.(%w+)$")
        if ext and TEXTURE_EXTENSIONS[ext:lower()] then found[token] = true end
    end
end

---@type table<string, true>|nil
local known_textures

-- Collects the texture names of every loaded mod; nil when the engine API is missing.
---@return table<string, true>|nil
local function load_known_textures()
    if not (core.get_modnames and core.get_dir_list) then return nil end
    local names = core.get_modnames()
    if type(names) ~= "table" then return nil end

    local known = {}
    for _, modname in ipairs(names) do
        local path = core.get_modpath(modname)
        for _, file in ipairs(path and core.get_dir_list(path .. "/textures", false) or {}) do
            known[file] = true
        end
    end
    return known
end

function sbz_ui.find_missing_theme_textures(theme)
    known_textures = known_textures or load_known_textures()
    if not known_textures then return nil end

    local found = {}
    for _, pair in ipairs(theme_texts(theme)) do
        collect_textures(pair[2], found)
    end
    for _, key in ipairs { "list_bg_hotbar" } do
        if type(theme[key]) == "string" then collect_textures(theme[key], found) end
    end
    local list_bg = theme.list_bg
    for _, texture in ipairs(type(list_bg) == "table" and list_bg or { list_bg }) do
        if type(texture) == "string" then collect_textures(texture, found) end
    end

    local missing = {}
    for texture in pairs(found) do
        if not known_textures[texture] and not ENGINE_TEXTURES[texture] then missing[#missing + 1] = texture end
    end
    table.sort(missing)
    return missing
end
