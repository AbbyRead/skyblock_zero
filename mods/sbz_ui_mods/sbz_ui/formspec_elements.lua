-- Builders for the few raw formspec elements still needed: the theme code
-- composes a formspec_prepend[] string (see player_theme.lua), which has to be
-- plain formspec text. Everything shown to players is built with Flow.
--
-- API reference: https://api.luanti.org/formspec/

---@diagnostic disable-next-line: missing-fields
sbz_ui.fs = {}
local fs = sbz_ui.fs

--- Accepts either a pre-joined string (used as-is) or a list table (joined
--- with sep).
---@param value FsList
---@param sep string
---@return string
local function join_list(value, sep)
    if type(value) == "table" then return table.concat(value, sep) end
    return value
end

function fs.listcolors(slot_bg_normal, slot_bg_hover, slot_border, tooltip_bgcolor, tooltip_fontcolor)
    -- Only 2, 3, or 5 argument forms are valid
    if slot_border == nil then
        return ("listcolors[%s;%s]"):format(slot_bg_normal, slot_bg_hover)
    end
    if tooltip_bgcolor == nil then
        return ("listcolors[%s;%s;%s]"):format(slot_bg_normal, slot_bg_hover, slot_border)
    end
    return ("listcolors[%s;%s;%s;%s;%s]"):format(
        slot_bg_normal, slot_bg_hover, slot_border, tooltip_bgcolor, tooltip_fontcolor
    )
end

function fs.bgcolor(bgcolor, fullscreen, fbgcolor)
    if fullscreen == nil then return ("bgcolor[%s]"):format(bgcolor) end
    if fbgcolor == nil then return ("bgcolor[%s;%s]"):format(bgcolor, tostring(fullscreen)) end
    return ("bgcolor[%s;%s;%s]"):format(bgcolor, tostring(fullscreen), fbgcolor)
end

function fs.background9(x, y, w, h, texture_name, auto_clip, middle)
    local middle_str
    if type(middle) == "table" then
        middle_str = table.concat(middle, ",")
    elseif middle ~= nil then
        middle_str = tostring(middle)
    end

    if middle_str == nil then
        return ("background9[%s,%s;%s,%s;%s;%s]"):format(x, y, w, h, texture_name, tostring(auto_clip))
    end
    return ("background9[%s,%s;%s,%s;%s;%s;%s]"):format(x, y, w, h, texture_name, tostring(auto_clip), middle_str)
end

function fs.tableoptions(opts)
    return ("tableoptions[%s]"):format(join_list(opts, ";"))
end

function fs.style(selectors, props)
    return ("style[%s;%s]"):format(join_list(selectors, ","), join_list(props, ";"))
end

function fs.style_type(selectors, props)
    return ("style_type[%s;%s]"):format(join_list(selectors, ","), join_list(props, ";"))
end
