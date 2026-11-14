# Controls [controls]

Utility library for control press/hold/release events.

This is a hard fork of [mt-mods/controls](https://github.com/mt-mods/controls), forked at commit `61376a365dbada466c8f5dbca0613d9463f7b276`. That is a rewritten and maintained version of [Arcelmi/minetest-controls](https://github.com/Arcelmi/minetest-controls). See [COPYRIGHT.md](COPYRIGHT.md) for copyright and license info.

## Usage

Callbacks are supported for all keys in `player:get_player_control()`.

```lua
controls.register_on_press(function(player, key)
	core.chat_send_player(player:get_player_name(), "pressed " .. key)
end)
```

`register_on_hold` and `register_on_release` work the same way and also receive the hold time in seconds. The full API is documented in [lua_ls/init.meta.lua](lua_ls/init.meta.lua).

Setting `controls_enable_debug` runs [debug/tests.lua](debug/tests.lua), which reports control events in chat.
