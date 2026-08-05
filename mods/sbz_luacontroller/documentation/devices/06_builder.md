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

### Rotation
Nodes with a rotation-carrying `paramtype2` (`facedir`, `4dir`, `wallmounted`, `degrotate`,
and their `color*` variants) can be rotated on placement with the optional `rotation`
field. The valid range and meaning depend on the node's `paramtype2`:

`facedir` / `colorfacedir` (0-23): +/- XYZ axis rotation that needs a chart to understand fully (and even then...)
`4dir` / `color4dir` (0-3): Rotates horizontally in 90° steps
`wallmounted` / `colorwallmounted` (0-7): Mounts facing one of the 6 +/- x, y, or z directions (plus two extra rotated vertical states)
`degrotate` (0-239): Rotates in 1.5° increments
`colordegrotate` (0-23): Rotates in 15° increments

Any color/palette bits already set on the node (e.g. from a colored itemstack) are left
untouched. `rotation` only ever writes the rotation bits.

Nodes with any other `paramtype2` (or an out-of-range value) silently ignore `rotation`.

```lua
luacomm_send(links.builder, {
    type = 'place',
    item = 'sbz_chem:crusher_off',
    pos = pos,
    rotation = 3,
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

## Placing with Rotation
```lua
-- Line of 24 nodes cycling through every facedir orientation
local center = get_pos()
local item = 'sbz_chem:crusher_off' -- we need a better facedir example node

for rotation = 0, 23 do
    local target_pos = vector.add(center, vector.new(rotation - 11, 1, 0))

    luacomm_send(links.builder, {
        type = 'place',
        item = item,
        pos = target_pos,
        rotation = rotation, -- 0-23 facedir value
    })
end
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
        type = 'place',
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
