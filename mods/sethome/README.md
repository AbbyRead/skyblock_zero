# sethome

Adds the `/sethome` and `/home` chat commands so players can set a home point and teleport back to it. Both commands require the `home` privilege, which is not granted to singleplayer by default.

This is a hard fork of the Minetest Game mod [sethome](https://github.com/luanti-org/minetest_game/tree/master/mods/sethome), adapted for Skyblock Zero. See [`COPYRIGHT.md`](COPYRIGHT.md) for the fork point, authors, and license.

## Dependencies

None.

## Usage

- `/sethome`: set your home point to your current position.
- `/home`: teleport to your home point.

Home points are stored in player metadata (`sethome:home`). Entries in the legacy `<world>/homes` file are still read as a fallback.

Lua API, for other mods:

```lua
sethome.set(name, pos) -- true on success, false if the player is offline or pos is nil
sethome.get(name)      -- pos, or nil if unset; false and a message if the player is offline
sethome.go(name)       -- teleport to the home point, true on success
```
