# Skyblock: Zero Forked Mod

Currently closest to commit 57e8befb2b8c8cf9d94b34682066be1167bd1ebf of the upstream mod: <https://github.com/minetest-mods/unified_inventory>. Many things have been modified, removed, or added to suit our needs.

See `COPYRIGHT.md` for up-to-date copyright information. README contents below is preserved from the original mod.

## Unified Inventory

Unified Inventory replaces the default survival and creative inventory.

## Features

* Node, item and tool browser
* Crafting guide
  * Can copy the recipe to the crafting grid
  * Recipe search function by ingredients
* Up to four bags with up to 24 slots each
* Home function to teleport
* Trash slot and refill slot for creative
* Waypoints to keep track of important locations
* Lite mode: reduces the item browser width
  * `minetest.conf` setting `unified_inventory_lite = true`
  * Alternatively, use the mod `playersettings`.
* Mod API for modders: see [mod_api.txt](doc/mod_api.txt)
* Setting-determinated features: see [settingtypes.txt](settingtypes.txt)

## Dependencies

* Luanti 5.4.0+

### Optional dependencies

* Player-specific settings: [`playersettings`](https://cheapiesystems.com/git/playersettings/)

## Licenses

### Upstream mod

* Copyright (C) 2012-2014 Maciej Kasatkin (RealBadAngel)
* Copyright (C) 2012-? Various minetest-mods contributors
* Code: LGPL 2.1+

### Resources

* Textures: See COPYRIGHT.md
* Sounds: See COPYRIGHT.md

For license information, see [LICENSE.txt](LICENSE.txt)
