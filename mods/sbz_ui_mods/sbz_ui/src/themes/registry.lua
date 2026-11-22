-- Theme registry: the tables every theme file reads, and `sbz_ui.register_theme`.

sbz_ui.default_theme = "space"

---@type ThemeData
local theme_data = {}
local theme_order = {} -- Registration order, so the theme list UI is stable

sbz_ui.theme_data = theme_data
sbz_ui.theme_order = theme_order

---@type boolean
local mods_loaded = false

---@param id string
local function warn_missing_textures(id)
    for _, texture in ipairs(sbz_ui.find_missing_theme_textures(theme_data[id]) or {}) do
        core.log("warning", ("[sbz_ui] Theme '%s' uses texture '%s', which no mod provides"):format(id, texture))
    end
end

-- Problems are logged, never fatal: a flawed theme should still load.
function sbz_ui.register_theme(id, def)
    assert(type(id) == "string" and id:match("^[%w_]+$"), "sbz_ui.register_theme: id must match [%w_]+")
    assert(type(def) == "table", "sbz_ui.register_theme: def must be a table")

    if theme_data[id] then
        core.log("warning", ("[sbz_ui] Theme '%s' is already registered; ignoring the new definition"):format(id))
        return false
    end

    def.id = id
    theme_data[id] = def
    theme_order[#theme_order + 1] = id

    for _, text in ipairs(sbz_ui.validate_theme(def)) do
        core.log("warning", ("[sbz_ui] Theme '%s': %s"):format(id, text))
    end
    -- Before that, textures of later mods are not known yet
    if mods_loaded then warn_missing_textures(id) end
    return true
end

-- Runs once all mods are loaded, so every texture is known.
core.register_on_mods_loaded(function()
    mods_loaded = true
    for _, id in ipairs(theme_order) do
        warn_missing_textures(id)
    end
end)
