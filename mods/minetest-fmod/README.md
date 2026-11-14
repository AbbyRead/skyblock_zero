# fmod

flux's mod boilerplate: a small shared API that reads a mod's metadata from `mod.conf` and its settings from `settingtypes.txt`, and makes them available as plain fields.

This is a hard fork of [fluxionary/luanti-fmod](https://github.com/fluxionary/luanti-fmod), forked at commit `b414049bbb6356bc8d21740899225b3dfb328efe`. See [COPYRIGHT.md](COPYRIGHT.md) for copyright and license info.

## Dependencies

None.

## Usage

```lua
local mymod = fmod.create()

fmod.check_version({ year = 2024, month = 4, day = 2 }, "it needs the settings parser")

mymod.log("action", "loaded %s", mymod.title)
mymod.dofile("api") -- runs <modpath>/api.lua
```

The full API is documented in [lua_ls/init.meta.lua](lua_ls/init.meta.lua). More notes are in [docs/](docs), including text from the upstream README in [docs/upstream_notes.md](docs/upstream_notes.md).
