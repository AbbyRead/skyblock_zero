# Gamer Processing Unit (GPU)
The GPU allows you to draw stuff easier (for example to digiscreens).  
It accepts either one command or a table of multiple commands.
It was heavily inspired by the digistuff gpu.

The GPU has 8 buffers (indexed `1` thru `8`), that can be up to 128x128 in size.

## Commands
An `index` in a command is always a number between `1` and `8`, specifying the buffer that the operation will be on.  
Any colors supplied can be in a lot of formats (like `"grey"` or `0xffff33ff` (AARRGGBB) or `"#c0ffee"`). Alpha is ignored.  
They can also be nil, in that case they will default to `#000000`.  
Any positions must be inside the buffer.

```lua
{
    type = "create_buffer",
    index = 1,
    xsize = 32, -- a number between 1 and 128
    ysize = 32, -- a number between 1 and 128
    fill = "green" -- color
}

{
    -- draws a rectangle from (x1, y1) to (x2, y2)
    type = "draw_rect",
    index = 1,

    x1 = 2,
    y1 = 2,

    x2 = 10,
    y2 = 10,

    fill = "blue", -- can be nil
    edge = "pink",
}

{
    -- consider using other commands instead of spamming this one
    type = "draw_point",
    index = 1,

    x = 12,
    y = 25,
    color = "#c0ffe0",
}

{
    type = "draw_circle",
    index = 1,

    radius = 5,
    x = 12,
    y = 25,

    hollow = true,
    color = "green",
}

{
    -- has the possibility to be slow, use other things if possible
    type = "fill",
    index = 1,
    tolerance = 9, -- how similar does the color at (x, y) have to be to the color that it is about to fill, for it to get replaced with `color`
    x = 19,
    y = 97,
    color = "yellow"
}

{
    -- sends an area (x1, y1) to (x2, y2) from the buffer at `index` to the device at `pos`
    type = "export",
    index = 1,

    x1 = 5,
    y1 = 5,
    x2 = 128,
    y2 = 128,

    -- the position to send it to
    pos = links.digiscreen,

    -- can be "png", "raw" or "nested", by default it is "nested"
    -- any mention of a `pixel` is always a number in the form of 0xRRGGBB (where R/G/B are hex digits)
    -- "nested" is a table where `t[y][x] = pixel`, screens accept "nested"
    -- "png" is a base64 png of the buffer, luanti "[png:" texture modifier accepts this one
    -- "raw" is the gpu buffer, a table with `xsize`, `ysize` and where `t[(y - 1) * t.xsize + x] = pixel` (oooooo I can obfuscate information by sounding fancy!)
    export_type = "nested",
}

{
    type = "load", -- Loads `data` into the buffer at `index`
    index = 2,
    data = {0xff3322, 0x1100ff, 0xff1997, 0xff1225, ...}, -- a flat table where `t[(y - 1) * xsize + x] = 0xRRGGBB` (where R/G/B are hex digits) (oh... I actually don't know how to explain this in a less obtuse way)

    xsize = 5,
    ysize = 5,
}

{
    type = "draw_line",
    index = 7,
    x1 = 1,
    y1 = 1,

    x2 = 128,
    y2 = 128,

    color = "orange",
}

{
    -- copies a (`xsize`, `ysize`) sized area from `src` (at `srcx`, `srcy`) to `dst` (at `dstx`, `dsty`)
    type = "copy",
    src = 3, -- the source index (1-8)
    dst = 6, -- the destination index (1-8)

    xsize = 8,
    ysize = 8,
    
    dstx = 2,
    dsty = 8,

    srcx = 78,
    srcy = 49,

    transparent_color = nil,

    -- valid blend modes:
    -- "normal", "nop", "overlay", "add", "sub", "isub", "average",
    -- "and", "or", "xor", "xnor", "not", "nand", "nor",
    -- "tohsv", "rgbtohsv", "torgb", "hsvtorgb"
    blend_mode = "normal",
}

{
    type = "text",
    index = 2,
    x = 91,
    y = 51,
    text = "meowmeow :3", -- maximum 100 characters
    color = "aqua"
}

{
    -- allows you to do pretty much anything
    
    -- .... 3276800 instructions for all pixels (200 instructions per pixel if 128x128), but consider that you cannot actually do much with this
    -- Code must not have strings, it must not have the characters that can create strings (so no quotes in comments, or [[ ]])
    -- Creating new tables is discouraged, functionality for that might be removed if needed

    -- You should declare all your functions like:
    -- if not init then function a() end; init = true end

    -- Environment:
    -- math.* - all math functions except randomseed
    -- local r, g, b = get_pixel(x, y)
    --
    -- r - red value of the current pixel
    -- g - green value of the current pixel
    -- b - blue value of the current pixel

    -- The code returns r, g, b

    -- If code is unsuccessful, it will send a message to its sender, that is in the form of:
    -- {
    --    type = "shader_error",
    --    err = <errmsg>
    -- }

    type = "shader",
    index = 1,
    shader = [[
        local red = math.random()*255
        local green = math.random()*255
        local blue = math.random()*255
        return red, green, blue
    ]]
}

{
    -- allows you to rotate and do cool stuff !!
    type = "transform",
    index = 8,

    x1 = 0,
    y1 = 5,
    x2 = 5,
    y2 = 5,

    transparent_color = "gold",

    -- the center of the transform (for example center of a rotation)
    -- can be outside of the buffer
    origin_x = 4,
    origin_y = 4,

    -- check out https://en.wikipedia.org/wiki/Affine_transformation#Image_transformation
    -- have fun!
    matrix = {
        {1,     0, 0},
        {0,     1, 0},
        {0.001, 0, 1} -- modifying the bottom values has fun perspective effects, try it!
    },

    -- matrix can also be 2x2
}

{
    type = "convolution_matrix",
    index = 3,

    x1 = 4,
    y1 = 4,
    x2 = 64,
    y2 = 64,

    -- can be a 5x5 or a 3x3 convolution matrix
    -- have fun with this
    -- https://en.wikipedia.org/wiki/Kernel_(image_processing)
    matrix = {
        {0, -1, 0},
        {-1, 4, -1},
        {0, -1, 0},
    }
}

<this does not make sense to apply to your luacontroller>
```

### Examples

These examples assume `links.gpu` is a gpu and `links.screen` is a screen:
```lua
-- Example: A very very interesting entity meowing

local intensity = 1/9
local i = intensity

luacomm_send(links.gpu, {
    {
        type = "create_buffer",
        index = 1,
        xsize = 32,
        ysize = 32,
        fill = "black"
    },
    {
       type = "text",
       index = 1,
       x = 4,
       y = 10,
       text = "MEOW", color = "white",
    },
    {
        type = "convolution_matrix",
        index = 1,
        x1 = 1, y1 = 1, x2 = 32, y2 = 32,
        matrix = {
           {i, i, i},
           {i, 1, i},
           {i, i, i},
        }
    },
    { type = "export", index = 1, x1 = 1, y1 = 1, x2 = 32, y2 = 32, pos = links.screen },
})
```

```lua
-- Example: rotating cyan bloomy square

local intensity_1 = 1 / 8
local intensity_2 = 1 / 16

local I1, I2 = intensity_1, intensity_2

local rotation = 0
local rotation_speed = -0.3
local delay = 0.1

local function rotate(t)
    return {
        { math.cos(t), -math.sin(t) },
        { math.sin(t),  math.cos(t) },
    }
end

while true do
    rotation = rotation + rotation_speed

    luacomm_send(links.gpu, {
        {
            type = "create_buffer",
            index = 1,
            xsize = 32,
            ysize = 32,
            fill = 0,
        },
        {
            type = "draw_rect",
            index = 1,

            x1 = 8,
            y1 = 8,
            x2 = 32 - 8,
            y2 = 32 - 8,
            edge = "cyan",
        },
        {
            type = "transform",
            index = 1,
            x1 = 1,
            y1 = 1,
            x2 = 32,
            y2 = 32,
            matrix = rotate(rotation),
            origin_x = 16,
            origin_y = 16,
        },
        {
            type = "convolution_matrix",
            index = 1,
            x1 = 1,
            y1 = 1,
            x2 = 32,
            y2 = 32,
            matrix = { -- could likely be improved
                { I2, I2, I2, I2, I2 },
                { I2, I1, I1, I1, I2 },
                { I2, I1, 1 , I1, I2 },
                { I2, I1, I1, I1, I2 },
                { I2, I2, I2, I2, I2 },
            },
        },

        { type = "export", index = 1, x1 = 1, y1 = 1, x2 = 32, y2 = 32, pos = links.screen },
    })

    wait(delay)
end
```

