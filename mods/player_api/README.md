# Player API

Provides an API to allow multiple mods to set player models and textures. Also sets the default model, texture, and player flags. This mod is only for content related to the Player API and the player object.

This is a hard fork of the `player_api` mod from [Minetest Game](https://github.com/luanti-org/minetest_game/tree/master/mods/player_api), forked at commit `ae78e652aa51abffea0a179ba03dd1c13b973f6b`. See [COPYRIGHT.md](COPYRIGHT.md) for copyright and license info.

## Dependencies

None.

## Usage

Register a model, then apply it to a player:

```lua
player_api.register_model("my_model.b3d", {
	textures = {"my_model.png"},
	animations = {stand = {x = 0, y = 79}},
})
player_api.set_model(player, "my_model.b3d")
```

The function bodies are in [api.lua](api.lua), and the default model is registered in [init.lua](init.lua).
