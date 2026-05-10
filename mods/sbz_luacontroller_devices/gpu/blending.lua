-- explodebits and implodebits from digistuff
-- inspired heavily by digistuff actually, https://github.com/mt-mods/digistuff/blob/master/gpu.lua
-- digistuff is licensed under LGPLv3 or later, so i believe i can use their code here

local function explodebits(input, count)
    local output = {}
    count = count or 8
    for i = 0, count - 1 do
        output[i] = input % (2 ^ (i + 1)) >= 2 ^ i
    end
    return output
end

local function implodebits(input, count)
    local output = 0
    count = count or 8
    for i = 0, count - 1 do
        output = output + (input[i] and 2 ^ i or 0)
    end
    return output
end

local function rgbtohsv(r, g, b)
    r = r / 255
    g = g / 255
    b = b / 255
    local max = math.max(r, g, b)
    local min = math.min(r, g, b)
    local delta = max - min
    local hue = 0
    if delta > 0 then
        if max == r then
            hue = (g - b) / delta
            hue = (hue % 6) * 60
        elseif max == g then
            hue = (b - r) / delta
            hue = 60 * (hue + 2)
        elseif max == b then
            hue = (r - g) / delta
            hue = 60 * (hue + 4)
        end
        hue = hue / 360
    end
    local sat = 0
    if max > 0 then sat = delta / max end
    return math.floor(hue * 255), math.floor(sat * 255), math.floor(max * 255)
end

local function hsvtorgb(h, s, v)
    h = h / 255 * 360
    s = s / 255
    v = v / 255
    local c = s * v
    local x = (h / 60) % 2
    x = 1 - math.abs(x - 1)
    x = x * c
    local m = v - c
    local r = 0
    local g = 0
    local b = 0
    if h < 60 then
        r = c
        g = x
    elseif h < 120 then
        r = x
        g = c
    elseif h < 180 then
        g = c
        b = x
    elseif h < 240 then
        g = x
        b = c
    elseif h < 300 then
        r = x
        b = c
    else
        r = c
        b = x
    end
    r = r + m
    g = g + m
    b = b + m
    return math.floor(r * 255), math.floor(g * 255), math.floor(b * 255)
end

local function bitwiseblend(srcr, dstr, srcg, dstg, srcb, dstb, mode)
    local srbits = explodebits(srcr)
    local sgbits = explodebits(srcg)
    local sbbits = explodebits(srcb)
    local drbits = explodebits(dstr)
    local dgbits = explodebits(dstg)
    local dbbits = explodebits(dstb)
    for i = 0, 7 do
        if mode == "and" then
            drbits[i] = srbits[i] and drbits[i]
            dgbits[i] = sgbits[i] and dgbits[i]
            dbbits[i] = sbbits[i] and dbbits[i]
        elseif mode == "or" then
            drbits[i] = srbits[i] or drbits[i]
            dgbits[i] = sgbits[i] or dgbits[i]
            dbbits[i] = sbbits[i] or dbbits[i]
        elseif mode == "xor" then
            drbits[i] = srbits[i] ~= drbits[i]
            dgbits[i] = sgbits[i] ~= dgbits[i]
            dbbits[i] = sbbits[i] ~= dbbits[i]
        elseif mode == "xnor" then
            drbits[i] = srbits[i] == drbits[i]
            dgbits[i] = sgbits[i] == dgbits[i]
            dbbits[i] = sbbits[i] == dbbits[i]
        elseif mode == "not" then
            drbits[i] = not srbits[i]
            dgbits[i] = not sgbits[i]
            dbbits[i] = not sbbits[i]
        elseif mode == "nand" then
            drbits[i] = not (srbits[i] and drbits[i])
            dgbits[i] = not (sgbits[i] and dgbits[i])
            dbbits[i] = not (sbbits[i] and dbbits[i])
        elseif mode == "nor" then
            drbits[i] = not (srbits[i] or drbits[i])
            dgbits[i] = not (sgbits[i] or dgbits[i])
            dbbits[i] = not (sbbits[i] or dbbits[i])
        end
    end
    return implodebits(drbits), implodebits(dgbits), implodebits(dbbits)
end

-- s<r|g|b> - source colors
-- d<r|g|b> - destination colors
-- t<r|g|b> - transparent colors (optional)
local function blend(sr, sg, sb, dr, dg, db, mode, tr, tg, tb)
    local op = "normal"
    if type(mode) == "string" then op = string.lower(mode) end
    if op == "normal" then
        return sr, sg, sb
    elseif op == "nop" then
        return dr, dg, db
    elseif op == "overlay" then
        if tr then
            if sr == tr and sg == tg and sb == tb then return dr, dg, db end
        end
        return sr, sg, sb
    elseif op == "add" then
        local r = math.min(255, sr + dr)
        local g = math.min(255, sg + dg)
        local b = math.min(255, sb + db)
        return r, g, b
    elseif op == "sub" then
        local r = math.max(0, dr - sr)
        local g = math.max(0, dg - sg)
        local b = math.max(0, db - sb)
        return r, g, b
    elseif op == "isub" then
        local r = math.max(0, sr - dr)
        local g = math.max(0, sg - dg)
        local b = math.max(0, sb - db)
        return r, g, b
    elseif op == "average" then
        local r = math.min(255, (sr + dr) / 2)
        local g = math.min(255, (sg + dg) / 2)
        local b = math.min(255, (sb + db) / 2)
        return r, g, b
    elseif op == "and" or op == "or" or op == "xor" or op == "xnor" or op == "not" or op == "nand" or op == "nor" then
        return bitwiseblend(sr, dr, sg, dg, sb, db, op)
    elseif op == "tohsv" or op == "rgbtohsv" then
        return rgbtohsv(sr, sg, sb)
    elseif op == "torgb" or op == "hsvtorgb" then
        return hsvtorgb(sr, sg, sb)
    end

    return sr, sg, sb
end

return blend
