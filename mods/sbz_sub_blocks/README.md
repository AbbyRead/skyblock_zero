# SBZ Sub-Blocks Mod

Originally synchronized with commit 03177f158469c7601cf98c742956824cb62cc116 from mtg stairs: https://github.com/luanti-org/minetest_game/tree/master/mods/stairs. But it has since changed so much that there is actually no remaining code from the stairs mod left in it.

Authors of the stairs mod source code: Originally by Kahrl <kahrl@gmx.net> (LGPLv2.1+) and celeron55, Perttu Ahola <celeron55@gmail.com> (LGPLv2.1+) Various Luanti developers and contributors (LGPLv2.1+)

## SBZ Sub-Blocks Author's Note

We appreciate having used the stairs code for so long, but strncat needed to pare it down, and I (AbbyRead) needed to expand on it in just about every way to implement all possible 2x2x2 shapes instead of just the original four stair types. And that alone took a lot of extra code as well as modifications of existing code. I've since added many more features on top of that, and it just got to the point that it made more sense to have this mod be its own thing and to ditch the stairs name in favor of something more accurate to the expanded purpose. Much love to the stairs mod authors, but this is different now.

See `COPYRIGHT.md` for license information.

## Documentation

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): module map, load order, the octant/merge model, placement and rotation pipelines, and a checklist for adding shapes.
- [docs/API.md](docs/API.md): `sbz_sub_blocks.register` options, `place_shape_direct`, public tables, submodule reference, groups, and recipes.

## Quick Start

```lua
-- Register the full node, then derive its 21 shapes.
sbz_sub_blocks.register("cool_mod:some_block")
```
