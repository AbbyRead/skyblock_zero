-- Small helpers used across the mod: text, colors, sounds and permission checks.

local S = core.get_translator("sbz_ui")

function sbz_ui.plain_text(player, text)
    local info = core.get_player_information(player:get_player_name())
    local lang = info and info.lang_code
    if lang and lang ~= "" then text = core.get_translated_string(lang, text) end
    return core.strip_escapes(text)
end

---Length in UTF-8 characters. Continuation bytes (10xxxxxx) do not start one.
---@param text string
---@return integer
function sbz_ui.text_length(text)
    local _, continuation = text:gsub("[\128-\191]", "")
    return #text - continuation
end

---First `count` UTF-8 characters of `text`, never cutting a character in half.
---@param text string
---@param count integer
---@return string
function sbz_ui.text_prefix(text, count)
    if count <= 0 then return "" end
    local seen = 0
    for pos = 1, #text do
        local byte = text:byte(pos)
        if byte < 0x80 or byte >= 0xC0 then
            seen = seen + 1
            if seen > count then return text:sub(1, pos - 1) end
        end
    end
    return text
end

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

function sbz_ui.play_click(player_name)
    core.sound_play({ name = "foley_click_generic" }, { to_player = player_name, gain = 0.1 }, true)
end

function sbz_ui.play_page_turn(player_name)
    core.sound_play({ name = "foley_page_turn", gain = 0.7, pitch = 0.8 }, { to_player = player_name })
end

function sbz_ui.play_error(player_name)
    core.sound_play({ name = "ui_click", pitch = 0.6 }, { to_player = player_name, gain = 0.25 }, true)
end

function sbz_ui.clicking(handler)
    return function(player, ctx, ...)
        sbz_ui.play_click(player:get_player_name())
        return handler(player, ctx, ...)
    end
end

-- Permission checks

function sbz_ui.can_give(player)
    local name = player:get_player_name()
    return core.get_player_privs(name).give or core.is_creative_enabled(name)
end

function sbz_ui.can_use_trash(player)
    local name = player:get_player_name()
    return sbz_ui.config.enable_trash_slot or core.is_creative_enabled(name) or core.get_player_privs(name).give == true
end

function sbz_ui.can_clear_inventory(player)
    return sbz_ui.config.enable_clear_inventory and core.is_creative_enabled(player:get_player_name())
end

function sbz_ui.clear_inventory(player)
    local player_name = player:get_player_name()
    player:get_inventory():set_list("main", {})
    core.chat_send_player(player_name, S("Inventory cleared!"))
    core.sound_play("trash_all_remix", { to_player = player_name, gain = 0.5 })
end

function sbz_ui.can_use_home_buttons(player)
    if not player then return false end
    if not sbz_ui.config.enable_home_set_go_buttons then return false end
    if sbz_ui.config.require_creative_home_set_go then
        return core.is_creative_enabled(player:get_player_name())
    end
    return true
end
