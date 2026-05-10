# Teleport Tubes
```lua
-- there are two ways to use them:

-- 1) sending a string
luacomm_send(links.teleport_tube, "my_channel") -- Changes the channel of the teleport tube

-- 2) sending a table
luacomm_send(links.teleport_tube, {
    channel = "my_channel", -- changes channel, optional
    can_receive = true, -- decides if the tube can receive stuff, optional
})

-- This works for teleport instatubes and teleport pipeworks tubes, their luacomm support is the same.
```
