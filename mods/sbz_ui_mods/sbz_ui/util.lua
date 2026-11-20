-- Small helpers used across the mod: text, colors, sounds and permission checks.

local S = core.get_translator("sbz_ui")

---Return text with translation and color escapes resolved.
---Sizing or wrapping must not split an escape: the client logs an error for each.
---@param player PlayerRef
---@param text string
---@return string
function sbz_ui.plain_text(player, text)
    local info = core.get_player_information(player:get_player_name())
    local lang = info and info.lang_code
    if lang and lang ~= "" then text = core.get_translated_string(lang, text) end
    return core.strip_escapes(text)
end

---Gruvbox-derived fallback color palette
---@type Palette
sbz_ui.default_palette = {
    dark0 = "#1d1d1d",
    dark1 = "#3c3c3c",
    dark2 = "#504945",
    dark3 = "#665c54",
    dark4 = "#7c6f64",

    gray = "#928374",

    light0 = "#f9f9d9",
    light1 = "#ebebeb",
    light2 = "#d5d5d5",
    light3 = "#bdbdbd",
    light4 = "#a8a8a8",

    bright_red = "#fb4934",
    bright_green = "#D6F264",
    bright_yellow = "#FFFC40",
    bright_blue = "#9EAEFF",
    bright_purple = "#BC4A9B", -- "b-but thats not purple" yes
    bright_aqua = "#A6FCDB",
    bright_orange = "#FFD541",

    neutral_red = "#cc241d",
    neutral_green = "#98971a",
    neutral_yellow = "#d79921",
    neutral_blue = "#458588",
    neutral_purple = "#b16286",
    neutral_aqua = "#689d6a",
    neutral_orange = "#d65d0e",

    faded_red = "#9d0006",
    faded_green = "#79740e",
    faded_yellow = "#b57614",
    faded_blue = "#076678",
    faded_purple = "#8f3f71",
    faded_aqua = "#427b58",
    faded_orange = "#af3a03",
}

-- Sounds

---@param player_name string
function sbz_ui.play_click(player_name)
    core.sound_play({ name = "foley_click_generic" }, { to_player = player_name, gain = 0.1 }, true)
end

---@param player_name string
function sbz_ui.play_page_turn(player_name)
    core.sound_play({ name = "foley_page_turn", gain = 0.7, pitch = 0.8 }, { to_player = player_name })
end

---Play a low-pitched click for failures.
---@param player_name string
function sbz_ui.play_error(player_name)
    core.sound_play({ name = "ui_click", pitch = 0.6 }, { to_player = player_name, gain = 0.25 }, true)
end

---Wrap an on_event handler so it plays the click sound first.
---@param handler fun(player: PlayerRef, ctx: table, ...): boolean|nil
---@return fun(player: PlayerRef, ctx: table, ...): boolean|nil
function sbz_ui.clicking(handler)
    return function(player, ctx, ...)
        sbz_ui.play_click(player:get_player_name())
        return handler(player, ctx, ...)
    end
end

-- Permission checks

---@param player PlayerRef
---@return boolean
function sbz_ui.can_give(player)
    local name = player:get_player_name()
    return core.get_player_privs(name).give or core.is_creative_enabled(name)
end

---@param player PlayerRef
---@return boolean
function sbz_ui.can_use_trash(player)
    local name = player:get_player_name()
    return sbz_ui.trash_enabled or core.is_creative_enabled(name) or core.get_player_privs(name).give == true
end

local enable_clear_inventory = core.settings:get_bool("sbz_ui_enable_clear_inventory", true)

---Follow core.is_creative_enabled so the button matches the rest of the creative UI.
---@param player PlayerRef
---@return boolean
function sbz_ui.can_clear_inventory(player)
    return enable_clear_inventory and core.is_creative_enabled(player:get_player_name())
end

---Empty the main inventory.
---@param player PlayerRef
function sbz_ui.clear_inventory(player)
    local player_name = player:get_player_name()
    player:get_inventory():set_list("main", {})
    core.chat_send_player(player_name, S("Inventory cleared!"))
    core.sound_play("trash_all_remix", { to_player = player_name, gain = 0.5 })
end
