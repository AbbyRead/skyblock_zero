# fakelib

A code library for creating fake userdata (players, inventories and metadata), replicating their functionality as closely as possible.

This is a hard fork of [fakelib](https://github.com/OgelGames/fakelib) by OgelGames, included in Skyblock: Zero. See [COPYRIGHT.md](COPYRIGHT.md) for fork and license details.

## Dependencies

None.

## Usage

Add `fakelib` to your mod's dependencies, then call the API functions:

```lua
local player = fakelib.create_player({name = "fake_player"})
local inv = fakelib.create_inventory({main = 32})
```

See [API.md](API.md) for the full API.

## Further reading

- [API.md](API.md): API reference.
- [COPYRIGHT.md](COPYRIGHT.md): fork notice, copyright, and licensing.
