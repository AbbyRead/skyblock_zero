# hud_fs FAQ

## Why not implement this mod in the Minetest engine?

This mod (or anything similar) won't be implemented, a proposal to do so was rejected in https://github.com/minetest/minetest/issues/10135.

## Why formspecs?

- There isn't a complicated new API to learn, if you write MT mods you probably know how to use formspecs already.
- There is a [web-based formspec editor](https://git.minetest.land/luk3yx/formspec-editor) which can be used to design HUDs for use with this mod.
- You don't need any knowledge of Minetest's HUD API to use this mod.
- As this mod parses formspecs server-side, the lack of differential updates is for the most part a non-issue.

## But I hate formspecs and don't want to touch them

The API provided by this mod accepts a list of HUD elements in place of a formspec, see [API.md](../API.md). Alternatively, there are other HUD library mods around such as [hudlib](https://github.com/octacian/hudlib) and [panel_lib](https://gitlab.com/zughy-friends-minetest/panel_lib).
