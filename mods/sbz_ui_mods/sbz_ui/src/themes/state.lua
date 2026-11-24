-- Per-player theme state: the stored name and config, the snapshot cache, and applying the
-- prepend on join. Resolving is in themes/resolve.lua.

local resolve = sbz_ui.theme_resolve
local build_snapshot = resolve.build_snapshot
local config_from_saved = resolve.config_from_saved
local substitute = resolve.substitute
local build_hypertext_prepend = resolve.build_hypertext_prepend

function sbz_ui.get_theme_id(player)
    local name = player:get_meta():get_string("theme_name")

    if sbz_ui.theme_data[name] then return name end

    return sbz_ui.default_theme
end

function sbz_ui.get_theme(player)
    return sbz_ui.theme_data[sbz_ui.get_theme_id(player)]
end

-- Per-player cache: the client protocol version (never changes during a session) and the
-- resolved theme state (see ThemeSnapshot in lua_ls/themes.d.lua).
---@type fun(player: PlayerRef|string): { protocol_version: integer|nil, snapshot: ThemeSnapshot|nil }
local cache_of = sbz_ui.player_store.register("themes.cache", function()
    return {}
end)

---@param player PlayerRef
---@return integer
local function protocol_version(player)
    local cache = cache_of(player)
    if cache.protocol_version then return cache.protocol_version end

    local info = core.get_player_information(player:get_player_name())
    if not info then return 0 end

    cache.protocol_version = info.protocol_version or 0
    return cache.protocol_version
end

---@param player PlayerRef
---@return ThemeSnapshot
local function snapshot(player)
    local meta = player:get_meta()
    local name_raw = meta:get_string("theme_name")
    local id = sbz_ui.theme_data[name_raw] and name_raw or sbz_ui.default_theme
    local theme = sbz_ui.theme_data[id]
    local config_raw = meta:get_string("theme_config_" .. id)

    local cache = cache_of(player)
    local snap = cache.snapshot
    if
        snap
        and snap.theme == theme
        and snap.id == id
        and snap.name_raw == name_raw
        and snap.config_raw == config_raw
    then
        return snap
    end

    snap = build_snapshot(theme, id, name_raw, config_raw, protocol_version(player))
    cache.snapshot = snap
    return snap
end

function sbz_ui.invalidate_theme_cache(player)
    local cache = cache_of(player)
    cache.snapshot = nil
    cache.protocol_version = nil
end

---@param t table
---@return table
local function shallow_copy(t)
    local copy = {}
    for key, value in pairs(t) do
        copy[key] = value
    end
    return copy
end

function sbz_ui.get_theme_config(player, raw_config)
    local snap = snapshot(player)
    return table.copy(raw_config and snap.raw or snap.config)
end

function sbz_ui.get_theme_colors(player)
    return shallow_copy(snapshot(player).colors)
end

function sbz_ui.get_theme_color(player, key)
    return snapshot(player).colors[key]
end

function sbz_ui.get_theme_list_colors(player)
    return shallow_copy(snapshot(player).list_colors)
end

function sbz_ui.get_theme_box_border(player)
    local border = snapshot(player).box_border
    return border and shallow_copy(border)
end

function sbz_ui.update_theme(player)
    local snap = snapshot(player)
    local prepend = sbz_ui.prepend_from_theme(snap.theme, snap.config)

    player:set_formspec_prepend(prepend)

    return prepend
end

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
            local config = config_from_saved(candidate, saved, protocol_version(player))

            return substitute(candidate.background.image, config, candidate)
        end
    end

    return ""
end

function sbz_ui.get_slot_icon_texture(player, texture)
    local color = snapshot(player).slot_icon_color

    if not color then return texture end

    -- ":alpha" recolors the glyph and keeps its own transparency
    return ("%s^[colorize:%s:alpha"):format(texture, color)
end

-- hypertext[] does not inherit anything from formspec_prepend[], so this is
-- the only place theme tags are applied. Without `theme` and `config`, uses the
-- player's own (cached).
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
