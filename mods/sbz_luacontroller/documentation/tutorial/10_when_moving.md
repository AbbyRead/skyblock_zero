# Moving
You will have to keep a few things in mind when you intent for the luacontroller to be moved (and not turn off during the move).

The `links` table automatically updates when the luacontroller is moved, but if you do `local my_link = links.my_link` then that won't update. Example:
```lua
luacomm_send(links.my_link, "w") -- links.my_link will update when the luacontroller is moved

local my_link = links.my_link
luacomm_send(my_link, "w") -- my_link won't update when the luacontroller is moved, resulting in issues
```

`get_pos()` will also update when the luacontroller is moved, but `pos = get_pos()` won't. Example:
```lua
luacomm_send(get_pos(), "_") -- will update when it gets moved

local pos = get_pos()
luacomm_send(pos, "_") -- won't
```

You will also have to re-send any `subscribe` messages you sent to the devices.
