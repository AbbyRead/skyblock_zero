# Hotbar Switching

Switch your hotbar to another row of your inventory. Inspired by [Better Than Adventure](https://www.betterthanadventure.net/), where pressing `tab` changes the hotbar like this mod, but without changing your inventory.

This is a fork of [TheEt1234/hotbar_switching](https://github.com/TheEt1234/hotbar_switching), forked at commit `5bb3910bd9c1b3cb715bc400dea723c391b82211`. See [COPYRIGHT.md](COPYRIGHT.md) for copyright and license info.

## Dependencies

- `controls` (required, see [docs/design_notes.md](docs/design_notes.md))

## Default controls

- `sneak` + `aux1` + `left mouse button`: cycle
- `sneak` + `aux1` + `right mouse button`: cycle backwards

Set `hotbar_switching.default_controls = false` to disable them.

## Usage

Restrict who may switch by wrapping `can_player_switch`:

```lua
local old_can_player_switch = hotbar_switching.can_player_switch
function hotbar_switching.can_player_switch(player)
	if player:get_player_name() == "guest" then return false end
	return old_can_player_switch(player)
end
```

The full API is documented in [lua_ls/init.meta.lua](lua_ls/init.meta.lua). More notes are in [docs/](docs).
