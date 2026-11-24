# SBZ UI Copyright Info

## Fork Notice

sbz_ui combines Skyblock Zero original code with two hard forks. Each fork is independent of its upstream and is not kept in sync with it.

- Hard fork of [unified_inventory](https://github.com/minetest-mods/unified_inventory), closest to upstream commit `57e8befb2b8c8cf9d94b34682066be1167bd1ebf`. Heavily modified: converted to the Flow API, trimmed to what Skyblock Zero needs.
- Hard fork of [unified_inventory_plus](https://github.com/mt-mods/unified_inventory_plus), forked at commit `836ebf5a172e752d5f17865874f5b04d60da3319`. Merged in as the craft-grid buttons ("Craft All", pattern organize, rotate, clear). Code derived from it in `crafting/actions.lua`, `crafting/page.lua` and `crafting/guide.lua` is marked with `[uip: ...]` comments.

## Skyblock Zero Code

Copyright (C) 2025-2026 TheEt1234, AbbyRead, and Skyblock Zero contributors. GNU General Public License, version 3 only.

Original features prior to merging UI mods are the player settings and UI theme application. That was previously what `sbz_ui` and `sbz_player_settings` were for. But it became a butt pain to read through the UI code when it was all over the place like that. So those, along with `unified_inventory` and `unified_inventory_plus` are now just `sbz_ui`.

The files in `equipment/` are based off of `bags.lua` from `unified_inventory` but has since been modified and expanded.

This new `sbz_ui` uses Flow in place of raw formspecs to build out UI elements in a way that is more dynamic, readable, debuggable, and less prone to error.

## Upstream Code: Unified Inventory

- Copyright (C) 2012-2018 Maciej Kasatkin (RealBadAngel). GNU Library General Public License, version 2 or later.
- Copyright (C) 2012-2024 Various minetest-mods contributors. See the upstream git history for authors. GNU Library General Public License, version 2 or later.

The upstream license file labels its code license "LGPL 2.1+", while the notice text it contains says version 2 or later. This file follows the notice text.

## Upstream Code: Unified Inventory Plus

- Copyright (C) 2017 Bousket. CC0 1.0 Universal.
- Copyright (C) 2022 fluxionary. GNU Lesser General Public License, version 3. Media: CC0 1.0 Universal.
- Additional authors: shivajiva101 (Skyblock integration), NatureFreshMilk, Panquesito7. See the upstream git history for further attribution.

## Skyblock Zero Modifications

- Copyright (C) 2024-2026 TheEt1234. Same license as the upstream code each change builds on: LGPL-2.0-or-later for Unified Inventory, LGPL-3.0 for Unified Inventory Plus.
- Copyright (C) 2026 AbbyRead. Same license as above.

Earlier history of the Unified Inventory modifications: https://github.com/ChefZander/skyblock_zero/tree/master/mods/unified_inventory.

## License Disclaimers

### Skyblock Zero Code (GPL 3.0)

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, version 3 of the License.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.

You should have received a copy of the GNU General Public License along with this program. If not, see https://www.gnu.org/licenses/.

### Unified Inventory Code (LGPL 2.0 or later)

This library is free software; you can redistribute it and/or modify it under the terms of the GNU Library General Public License as published by the Free Software Foundation; either version 2 of the License, or (at your option) any later version.

This library is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU Library General Public License for more details.

You should have received a copy of the GNU Library General Public License along with this library; if not, write to the Free Software Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA 02110-1301 USA.

### Unified Inventory Plus Code (LGPL 3.0)

This program is free software: you can redistribute it and/or modify it under the terms of the GNU Lesser General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU Lesser General Public License for more details.

You should have received a copy of the GNU Lesser General Public License along with this program. If not, see https://www.gnu.org/licenses/.

## License Text

Copies of the full license texts can be found in the game root's `docs/` directory as `GPL-3.0.md`, `LGPL-2.0.txt`, and `LGPL-3.0.txt`.

## Assets

### Images and Textures

You may find each of these inside `textures/` or a subfolder thereof.

`core_icon.png` Copyright (C) AbbyRead. CC BY-SA 4.0. 
Uses `the_core.png` Copyright (C) 2024 ChefZander. CC BY-SA 4.0.

`core_icon_hover.png` Copyright (C) AbbyRead. CC BY-SA 4.0. 
Uses `the_core.png` Copyright (C) 2024 ChefZander. CC BY-SA 4.0.
Uses `teleport.svg` Copyright (C) Lorc. CC BY 3.0: https://game-icons.net/1x1/lorc/teleport.html

`core_icon_pressed.png` Copyright (C) AbbyRead. CC BY-SA 4.0.
Uses `the_core.png` Copyright (C) 2024 ChefZander. CC BY-SA 4.0.
Uses `teleport.svg` Copyright (C) Lorc. CC BY 3.0: https://game-icons.net/1x1/lorc/teleport.html

`equipment_icon.png` Copyright (C) RealBadAngel. CC BY 4.0.

`flag_wave.png` Copyright (C) 2026 AbbyRead. CC0. Hand-animated.

`pattern_1.png` Merged in from Unified Inventory Plus. Copyright (C) 2017 Bousket and (C) 2022 fluxionary. CC0 1.0 Universal.

`pattern_10.png` Merged in from Unified Inventory Plus. Copyright (C) 2017 Bousket and (C) 2022 fluxionary. CC0 1.0 Universal.

`pattern_3.png` Merged in from Unified Inventory Plus. Copyright (C) 2017 Bousket and (C) 2022 fluxionary. CC0 1.0 Universal.

`pattern_3b.png` Merged in from Unified Inventory Plus. Copyright (C) 2017 Bousket and (C) 2022 fluxionary. CC0 1.0 Universal.

`pattern_4.png` Merged in from Unified Inventory Plus. Copyright (C) 2017 Bousket and (C) 2022 fluxionary. CC0 1.0 Universal.

`pattern_5.png` Merged in from Unified Inventory Plus. Copyright (C) 2017 Bousket and (C) 2022 fluxionary. CC0 1.0 Universal.

`pattern_6.png` Merged in from Unified Inventory Plus. Copyright (C) 2017 Bousket and (C) 2022 fluxionary. CC0 1.0 Universal.

`pattern_6b.png` Merged in from Unified Inventory Plus. Copyright (C) 2017 Bousket and (C) 2022 fluxionary. CC0 1.0 Universal.

`pattern_6c.png` Merged in from Unified Inventory Plus. Copyright (C) 2017 Bousket and (C) 2022 fluxionary. CC0 1.0 Universal.

`pattern_7.png` Merged in from Unified Inventory Plus. Copyright (C) 2017 Bousket and (C) 2022 fluxionary. CC0 1.0 Universal.

`pattern_8.png` Merged in from Unified Inventory Plus. Copyright (C) 2017 Bousket and (C) 2022 fluxionary. CC0 1.0 Universal.

`pattern_9.png` Merged in from Unified Inventory Plus. Copyright (C) 2017 Bousket and (C) 2022 fluxionary. CC0 1.0 Universal.

`pattern_clear.png` Merged in from Unified Inventory Plus. Copyright (C) 2017 Bousket and (C) 2022 fluxionary. CC0 1.0 Universal.

`pattern_rotate.png` Merged in from Unified Inventory Plus. Copyright (C) 2017 Bousket and (C) 2022 fluxionary. CC0 1.0 Universal.

`pattern_rotate2.png` Merged in from Unified Inventory Plus. Copyright (C) 2017 Bousket and (C) 2022 fluxionary. CC0 1.0 Universal.

`pencil.png` Copyright (C) 2026 AbbyRead. CC0. Hand-drawn.

`portable_storinator_large.png` Copyright (C) 2026 AbbyRead. CC0.

`portable_storinator_luggage.png` Copyright (C) 2026 AbbyRead. CC0.

`portable_storinator_medium.png` Copyright (C) 2026 AbbyRead. CC0.

`portable_storinator_small.png` Copyright (C) 2026 AbbyRead. CC0.

`sbz_az_sort_icon.png` Copyright (C) 2026 AbbyRead. CC0.

`sbz_checkmark.png` Copyright (C) 2026 AbbyRead. CC0. Hand-drawn.

`sbz_color_rotate.png` Copyright (C) 2026 AbbyRead. CC0.

`sbz_go_home_icon.png` Copyright (C) 2026 AbbyRead. CC0. Hand-drawn.

`sbz_home_icon.png` Copyright (C) 2026 AbbyRead. CC0. Hand-drawn.

`sbz_id_sort_icon.png` Copyright (C) 2026 AbbyRead. CC0.

`sbz_lookup_slot_icon.png` Copyright (C) 2026 AbbyRead. CC0.

`sbz_set_home_icon.png` Copyright (C) 2026 AbbyRead. CC0. Hand-drawn.

`sbz_xyz.png` Copyright (C) 2026 AbbyRead. CC0.

`sun_off.png` Copyright (C) 2026 AbbyRead. CC0.

`sun_on.png` Copyright (C) 2026 AbbyRead. CC0.

`teleport_icon.png` Copyright (C) 2026 AbbyRead. CC0.

`theme_utilitarian_bg.png` Copyright (C) 2026 AbbyRead. CC0.

`toggle_middle.png` Copyright (C) 2026 AbbyRead. CC0. Hand-drawn.

`toggle_off.png` Copyright (C) 2026 AbbyRead. CC0. Hand-drawn.

`toggle_on.png` Copyright (C) 2026 AbbyRead. CC0. Hand-drawn.

`toggle_overlay.png` Copyright (C) 2026 AbbyRead. CC0. Hand-drawn.

`toggle_overlay_middle.png` Copyright (C) 2026 AbbyRead. CC0. Hand-drawn.

`toggle_overlay_semi-transparent.png` Copyright (C) 2026 AbbyRead. CC0. Hand-drawn.

`toggle_overlay_semi-transparent_middle.png` Copyright (C) 2026 AbbyRead. CC0. Hand-drawn.

`ui_craft_icon.png` Copyright (C) 2024 TheEt1234. CC BY-SA 4.0. Replaces the original mod asset.

`ui_craft_mapgen_ore.png` Copyright (C) Krock. CC BY-SA 4.0. Derived from "default_stone.png" (celeron55) and "default_tin_lump.png" (paramat).

`ui_craftgrid_icon.png` Copyright (C) corpserot. CC0. Replaces the original mod asset.

`ui_craftguide_icon.png` Copyright (C) 2024 TheEt1234. CC BY-SA 4.0. Replaces the original mod asset.

`ui_crafting_arrow.png` Copyright (C) 2021 Vanessa Ezekowitz. CC BY-SA 4.0.

`ui_crafting_long_arrow.png` Merged in from Unified Inventory Plus. Copyright (C) 2017 Bousket and (C) 2022 fluxionary. CC0 1.0 Universal.

`ui_dir_icon.png` Copyright (C) 2024 TheEt1234. CC BY-SA 4.0.

`ui_double_icon.png` Copyright (C) 2024 TheEt1234. CC BY-SA 4.0.

`ui_formbg_9_sliced.png` Copyright (C) RealBadAngel. CC BY 4.0.

`ui_moon_icon.png` Copyright (C) Gregory H. Revera. CC BY-SA 3.0. http://commons.wikimedia.org/wiki/File:FullMoon2010.jpg

`ui_no.png` Copyright (C) the4codeblocks. CC0. Replaces the original mod asset.

`ui_reset_icon.png` Copyright (C) 2024 TheEt1234. CC BY-SA 4.0. Replaces the original mod asset.

`ui_search_icon.png` Copyright (C) 2024 TheEt1234. CC BY-SA 4.0. Replaces the original mod asset.

`ui_single_slot.png` Copyright (C) RealBadAngel. CC BY 4.0.

`ui_single_slot_bright.png` Copyright (C) RealBadAngel. CC BY 4.0.

`ui_skip_icon.png` Copyright (C) 2024 TheEt1234. CC BY-SA 4.0.

`ui_smallbg_9_sliced.png` Copyright (C) RealBadAngel. CC BY 4.0.

`ui_sun_icon.png` Copyright (C) Thomas Bresson. CC BY 3.0. http://commons.wikimedia.org/wiki/File:2012-10-13_15-29-35-sun.jpg

`ui_teleport.png` From svgrepo.com. CC BY. https://www.svgrepo.com/svg/321565/teleport

`ui_theme.png` Copyright (C) TheEt1234. CC0.

`ui_trash_icon.png` Copyright (C) 2024 TheEt1234. CC BY-SA 4.0. Replaces the original mod asset.

`ui_trash_slot_icon.png` Copyright (C) 2024 TheEt1234. CC BY-SA 4.0. Replaces the original mod asset. Copyright (C) 2026 corpserot. CC BY-SA 4.0.

`waypoint_icon.png` Copyright (C) 2026 AbbyRead. CC0.

`waypoint_icon_compositing_mask.png` Copyright (C) 2026 AbbyRead. CC0.

`waypoint_icon_overlay_dark.png` Copyright (C) 2026 AbbyRead. CC0.

`waypoint_icon_overlay_bright.png` Copyright (C) 2026 AbbyRead. CC0.

### Audio and SFX

You may find each of these inside `sounds/` or a subfolder thereof.

`electricity.ogg` "JacobsLadderSingle1.flac", Copyright (C) 2006 Halleck. CC BY 4.0. https://freesound.org/s/19486/

`paperflip1.ogg` "flip_script_pages.wav", Copyright (C) 2007 themfish. CC BY 4.0. https://freesound.org/s/45823/

`paperflip2.ogg` "flip_script_pages.wav", Copyright (C) 2007 themfish. CC BY 4.0. https://freesound.org/s/45823/

`trash.ogg` "Crumpling Paper", Copyright (C) OwlStorm. CC0. https://freesound.org/s/151231/

`trash_aggressive.ogg` "crumpling.wav", Copyright (C) 2009 abel_K. CC Sampling+ 1.0. https://freesound.org/s/68280/ Cut and resampled by AbbyRead. CC Sampling+ 1.0.

`trash_all.ogg` "crumpling.wav", Copyright (C) 2009 abel_K. CC Sampling+ 1.0. https://freesound.org/s/68280/

`trash_all_remix.ogg` "crumpling.wav", Copyright (C) 2009 abel_K. CC Sampling+ 1.0. https://freesound.org/s/68280/ Cut and resampled by AbbyRead. CC Sampling+ 1.0.

`trash_remix.ogg` "Crumpling Paper", Copyright (C) OwlStorm. CC0. https://freesound.org/s/151231/ Cut and resampled by AbbyRead. CC Sampling+ 1.0.

`ui_click.ogg` "simple clicks.wav", Copyright (C) lartti. CC0. https://freesound.org/s/527569/
