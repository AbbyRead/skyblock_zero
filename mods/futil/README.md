# futil

flux's utility mod: a library of simple Lua routines and data structures that other mods build on. It does not change any behavior or add any features itself.

This is a hard fork of [fluxionary/luanti-futil](https://github.com/fluxionary/luanti-futil), forked at commit `b7ed1ebbb7e5ab5bd77706479e905571855583b7`. See [COPYRIGHT.md](COPYRIGHT.md) for copyright and license info.

## Dependencies

- `fmod` (required)

## Usage

Add `futil` to the `depends` of your mod, then use the `futil` table:

```lua
local default_table = futil.DefaultTable(function(key) return {} end)
default_table.foo.bar = 100 -- foo is created as a table on first access
```

## Further reading

- [API.md](API.md): API notes. Upstream marks them as very out of date.
- [docs/box_formats.md](docs/box_formats.md): node box and object box formats.
- [docs/globalstep.md](docs/globalstep.md): usage notes for `futil.register_globalstep`.
- [docs/hud_manager.md](docs/hud_manager.md): usage example for `futil.define_hud`.
- [docs/point_search_tree.md](docs/point_search_tree.md): design and performance notes for the point search tree.
- [docs/TODO.md](docs/TODO.md): unfinished work and open ideas.
- [COPYRIGHT.md](COPYRIGHT.md): fork notice, copyright, and licensing.
