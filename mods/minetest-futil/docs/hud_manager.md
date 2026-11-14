# HUD Manager

Usage example for `futil.define_hud` (`minetest/hud_manager.lua`), moved here from the header comment of that file. [API.md](../API.md) also covers this API, but does not mention `get_hud_data`.

```lua
local my_hud = futil.define_hud("my_mod:my_hud", {
    period = 1,
    catchup = nil,  -- not currently supported
    name_field = nil,  -- in case you want to override the id field
    enabled_by_default = nil,  -- set to true to enable by default
    get_hud_data = function()
        -- get data that's identical for all players
        -- passed to get_hud_def
    end,
    get_hud_def = function(player, data)
        return {}
    end,
})

my_hud:toggle_enabled(player)
```
