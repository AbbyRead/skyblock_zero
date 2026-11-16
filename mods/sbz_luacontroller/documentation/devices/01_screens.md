# Screens
They allow you to display a 32x32 (or smaller) image.

To send an image, you have to send a nested table like this:
```lua
-- == Colors ==
-- The format for colors is 0xRRGGBB (where R/G/B is a number from 0 to F, I think you know how this works)
-- The somewhat unknown "0x" syntax in lua just specifies a number
-- ... So colors are actually just regular numbers

local G = 0x00FF00 -- Green
local B = 0x000000 -- Black

-- == The actual image == --

-- The amount of rows and columns needs to be equal
local my_image = {
    {B, B, B, B, B},
    {B, G, G, G, B},
    {B, G, B, G, B},
    {B, G, G, G, B},
    {B, G, B, G, B},
}

luacomm_send(links.screen, my_image)
```

## Example
The screen can also send events every time a player punches it, the luacontroller just needs to subscribe to it.
We can make a little paint program with that:
```lua
local screen = {}

for y = 1, 16 do
    screen[y] = {}
    for x = 1, 16 do
        screen[y][x] = 0x000000
    end
end

luacomm_send(links.screen, screen)
luacomm_send(links.screen, 'subscribe') -- This lets us receive events from the screen

while true do
    local e = get_event()
    if e.type == "luacomm" and vector.equals(e.from_pos, links.screen) then
        -- The message has:
        -- msg.x - the punched x coordinate on the screen
        -- msg.y - the punched y coordinate on the screen
        -- msg.player - the player that punched, **by default everyone can punch**
        local msg = e.msg

        screen[msg.y][msg.x] = math.abs(0xffffff - screen[msg.y][msg.x])
        luacomm_send(links.screen, screen)
    end
end
```

If you punch the screen, it should turn pixels you punch from black to white, and from white to black.
