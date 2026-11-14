# Visible Wielditem

Shows wielded items in-world.

Hard fork of [visible_wielditem](https://github.com/appgurueu/visible_wielditem) by appgurueu, used in Skyblock Zero. See [COPYRIGHT.md](COPYRIGHT.md) for fork and license details.

## Features

Modern alternative to [`wield3d`](https://github.com/stujones11/wield3d):

* Relies less on deprecated engine APIs, doesn't aim to support older MT versions
* Supports colored items. Works well with [`epidermis`](https://github.com/appgurueu/epidermis).
* Supports glow (for environmental lighting use a wielded light mod)
* Indicates size of stacks
* Provides a proper API for mods to use
* Rotates the model instead of the texture

## Dependencies

* `modlib`

## Usage

The mod works as soon as it is enabled. Other mods can use the API, for example:

```lua
-- Hide the wielded item of a player.
visible_wielditem.set_visibility(player, false)
```

See [API.md](API.md) for the full API.

## Upstream links

* [GitHub](https://github.com/appgurueu/visible_wielditem) - sources, issue tracking, contributing
* [Discord](https://discord.gg/ysP74by) - discussion, chatting
* [Minetest Forum](https://forum.minetest.net/viewtopic.php?f=9&t=27714) - (more organized) discussion
* [ContentDB](https://content.minetest.net/packages/LMD/visible_wielditem/) - releases (downloading from GitHub is recommended)
