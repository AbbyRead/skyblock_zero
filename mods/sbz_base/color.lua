---@class sbz.color
---@field rgb2hsl fun(rgb: sbz.rgb|core.ColorSpec.tablefmt.full): sbz.hsl
---@field hsl2rgb fun(hsl: sbz.hsl): sbz.rgba
---@field rotate_hue_rgb fun(rgb: sbz.rgba|core.ColorSpec.tablefmt.full, degrees: number): sbz.rgba
---@field rotate_hue_colorstring fun(color: core.ColorSpec, degrees: number|nil): core.ColorString?

---@class sbz.rgb: core.ColorSpec.tablefmt # Unperformant
---@field r integer # 0-255
---@field g integer # 0-255
---@field b integer # 0-255

---@class sbz.rgba: sbz.rgb
---@field a integer|nil # 0-255

---@class sbz.hsl # Unperformant
---@field h number # 0-360
---@field s number # 0-1
---@field l number # 0-1

-- RGB/HSL conversions referenced from https://en.wikipedia.org/wiki/HSL_and_HSV

---@param rgb sbz.rgb|core.ColorSpec.tablefmt.full
---@return sbz.hsl hsl
local function rgb2hsl(rgb)
    local r, g, b = rgb.r / 255, rgb.g / 255, rgb.b / 255
    local V = math.max(r, g, b)
    local Xmin = math.min(r, g, b)

    local C = V - Xmin
    local L = V - (C / 2)

    local H
    if C == 0 then
        H = 0
    elseif V == r then
        H = 60 * (((g - b) / C) % 6)
    elseif V == g then
        H = 60 * (((b - r) / C) + 2)
    elseif V == b then
        H = 60 * (((r - g) / C) + 4)
    end

    local S = 0
    if L ~= 0 and L ~= 1 then S = (V - L) / math.min(L, 1 - L) end

    return { h = H, s = S, l = L }
end

local abs = math.abs

---@param hsl sbz.hsl
---@return sbz.rgba rgba
local function hsl2rgb(hsl)
    local h, s, l = hsl.h % 360, hsl.s, hsl.l
    local C = (1 - abs(2 * l - 1)) * s
    local hp = h / 60
    local X = C * (1 - abs((hp % 2) - 1))

    local r1, g1, b1
    if hp >= 0 and hp < 1 then
        r1, g1, b1 = C, X, 0
    elseif hp >= 1 and hp < 2 then
        r1, g1, b1 = X, C, 0
    elseif hp >= 2 and hp < 3 then
        r1, g1, b1 = 0, C, X
    elseif hp >= 3 and hp < 4 then
        r1, g1, b1 = 0, X, C
    elseif hp >= 4 and hp < 5 then
        r1, g1, b1 = X, 0, C
    elseif hp >= 5 and hp < 6 then
        r1, g1, b1 = C, 0, X
    end

    local m = l - (C / 2)
    local r, g, b = r1 + m, g1 + m, b1 + m
    return {
        r = math.round(r * 255),
        g = math.round(g * 255),
        b = math.round(b * 255),
    }
end

---@param rgb sbz.rgba|core.ColorSpec.tablefmt.full
---@param degrees number # Degrees to rotate the hue by
---@return sbz.rgba result
local function rotate_hue_rgb(rgb, degrees)
    local hsl = rgb2hsl(rgb)
    hsl.h = (hsl.h + degrees) % 360

    ---@type sbz.rgba
    local result = hsl2rgb(hsl)

    result.a = rgb.a
    return result
end

-- Rotate colorspec by hue in degrees
---@param color core.ColorSpec # can be a { a, r, g, b } table, a binary value, or a ColorString
---@param degrees number?
---@return core.ColorString? colorstring # nil if `color` is not a valid ColorSpec
local function rotate_hue_colorstring(color, degrees)
    local colorstring = core.colorspec_to_colorstring(color) -- Sanitize input to a ColorString
    if not colorstring then return nil end
    if not degrees then return colorstring end

    local rgb = core.colorspec_to_table(colorstring) -- Prep for hue rotation
    if not rgb then return colorstring end

    local rotated = rotate_hue_rgb(rgb, degrees)
    return core.colorspec_to_colorstring(rotated) -- Sanitize back to a ColorString
end

---@type sbz.color
sbz_api.color = {
    rgb2hsl = rgb2hsl,
    hsl2rgb = hsl2rgb,
    rotate_hue_rgb = rotate_hue_rgb,
    rotate_hue_colorstring = rotate_hue_colorstring,
}
