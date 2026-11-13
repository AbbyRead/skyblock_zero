-- Alias kept so other files do not depend on where the function comes from
sbz_ui.strip_escapes = core.strip_escapes

---Plain text of a possibly translated string, with translation and color escapes
---resolved. Wrapping or sizing must not split those escapes: the client logs an
---error for each one.
---@param player PlayerRef
---@param text string
---@return string
function sbz_ui.plain_text(player, text)
    local info = core.get_player_information(player:get_player_name())
    local lang = info and info.lang_code
    if lang and lang ~= "" and core.get_translated_string then
        text = core.get_translated_string(lang, text)
    end
    return sbz_ui.strip_escapes(text)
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
