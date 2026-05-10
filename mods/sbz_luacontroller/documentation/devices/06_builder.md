# Luacontroller builder
It allows the luacontroller to place, dig and punch nodes.

## Digging
```lua
luacomm_send(links.builder, {
    type = 'dig',
    item = 'sbz_resources:matter_annihilator', -- an itemstack in form of a string, must be in the inventory
    pos = pos, -- Absolute position, must be in range
    dir = vector.zero(), -- Optional, by default vector.zero(), must be north, south, west, east, up, or down, no other direction is allowed
})
```

## Placing
```lua
luacomm_send(links.builder, {
    type = 'place',
    item = 'sbz_resources:matter_blob',
    pos = pos,
    dir = vector.zero(),
})
```

## Punching
```lua
luacomm_send(links.builder, {
    type = 'punch',
    item = '', -- Empty item means the hand
    pos = pos,
    dir = vector.zero(),
})
```


## Example

A sphere around the builder (you will need lots of items for this):
```lua
local rad_min = 9
local rad_max = 11
local center = get_pos()
local item = 'sbz_resources:stone'

local count = 0
local function call_builder(pos)
    count = count + 1

    luacomm_send(links.builder, {
        type = 'build',
        item = item,
        pos = pos,
    })

    -- the builder has a limit, this is there because of that limit
    if count >= 45 then
        wait(0.25)
        count = 0
    end
end

for x = -rad_max, rad_max do
    for y = -rad_max, rad_max do
        for z = -rad_max, rad_max do
            local pos = vector.add(center, vector.new(x, y, z))
            local dist = vector.distance(pos, center)
            if dist <= rad_max and dist >= rad_min then call_builder(pos) end
        end
    end
end
```

# Limits
- 50 actions per 0.25 seconds (200 actions per second)
- **250 power per any action**, if you don't have power it won't do anything
- 41x41x41 area around the builder, punch to view the limit
