# sbz_ui Context Document

Orientation guide to every file in the `sbz_ui` archive (150 files). Purpose
statements come from reading each file's header, definitions and registrations;
see `README.md`, `API.md` and `docs/` for authoritative detail.

## Overview

`sbz_ui` is the Skyblock Zero (SBZ) player-facing inventory UI for Luanti. It
merges four former mods: `unified_inventory`, `unified_inventory_plus`,
`sbz_player_settings` and the older theme-only `sbz_ui`. All screens are built
with the Flow library (`flow`, `flow_extras`); raw formspec is used only for the
theme's `formspec_prepend[]` string.

- `mod.conf`: name `sbz_ui`; depends `sbz_base`, `flow`, `flow_extras`;
  optional `creative`, `hudbars`, `fakelib`, `stamina`.
- Everything lives on the global `sbz_ui` table; `unified_inventory` is aliased
  to it for older mods.
- Entry point is `init.lua`, which `dofile`s the files below in a fixed order.
  Later files rely on tables and functions registered by earlier ones.

## Load order at a glance

1. Foundations: metrics, icons, util, formspec_elements
2. Theming: theme_data, player_theme
3. Shared widgets and registries: formspecs, registry
4. Recipe and category data: crafting, categories, group_items,
   category_defs, category_rules
5. State, settings and the browser: context, settings, item_filter,
   browser_panel, item_browser
6. Pages and features: lookup_refill, craft_page, equipment, craftguide_page,
   waypoints, player_settings, theme_preview, player_theme_settings, home,
   misc, hud

## Lua files loaded by init.lua (in load order)

| File | Purpose |
| --- | --- |
| `init.lua` | Creates the `sbz_ui` table, then loads every file below via a `dofile` loop. |
| `metrics.lua` | Shared layout constants (slot gap/pitch, button gap, inventory size) and helpers `span()` / `slots()`; defines `sbz_ui.metrics` and `page_w`. |
| `icons.lua` | Textures used by several files (prev/next/first/last arrows, trash, dim modifier) and `icons.dimmed()`. |
| `util.lua` | `plain_text()` (resolve translation and color escapes), `strip_escapes` alias, and `sbz_ui.default_palette` (gruvbox-like color table). |
| `formspec_elements.lua` | `sbz_ui.fs`: builders for the few raw formspec elements still needed (`listcolors`, etc.) for the theme prepend string. |
| `theme_data.lua` | Theme registry (`register_theme`) plus four built-in themes: `space` (default), `utilitarian`, `tilde`, `gruvbox`. Each declares settings (hue, font, ...), colors and images. |
| `player_theme.lua` | Resolves a player's theme and config (with caching), rotates hues, composes the `formspec_prepend[]` string, backgrounds, slot icon textures; migrates old theme names. |
| `formspecs.lua` | Shared Flow widgets: `list`, `main_inventory`, `icon_slot`, `trash_slot`, `panel`, `themed_field`, `labeled`, `hypertext`, `notice_banner`, `grid`, `solid_texture`. |
| `registry.lua` | Registries and register functions: pages, tab buttons, player settings screens, craft types, crafting tools, plus on-initialized and on-craft-registered callbacks. |
| `crafting_store.lua` | Recipe store: shared constants, canonical tagging, `register_craft`, recipe/usage getters. Holds private state in `sbz_ui._crafting`. |
| `crafting_hook.lua` | Overrides `core.register_craft` to accept `canonical = true`. |
| `crafting_sort.lua` | Item sort weights and recipe-list ordering. |
| `crafting_types.lua` | Built-in craft types and their display layouts. |
| `crafting_match.lua` | Item/group matching and inventory moves for "craft this" actions. |
| `crafting_index.lua` | Imports engine recipes and builds the usage index. |
| `categories.lua` | Category registry and API: register/remove/set fields, per-player visibility, item tagging (`tag_item`, `tag_category`, `add_category_item`), sorted lists, lookup. |
| `group_items.lua` | Resolves `group:a,b` ingredient specs to matching items and picks a representative item to display. |
| `category_defs.lua` | Definition list of the built-in categories: order, symbol item, label, description, visibility condition. |
| `category_rules.lua` | Ordered rules and facts deciding every item's categories after all mods load. Precedence: `ui_category` on the item, then tags, then rules. Registers the `/uicat` debug command. |
| `context.lua` | Per-player UI state (`PlayerUIState`): current page, filter, category, scroll, alternates; `sbz_ui.get_context()`. |
| `settings.lua` | Server and per-player settings (lite mode, hidden buttons, uncraftable filter, hidden groups, ...), `get_setting`/`set_setting`, and the `/ui_lite` command. |
| `item_filter.lua` | Builds the filtered item list from search text, category and settings; builds the "most" and "all" lists; `is_itemdef_listable`, `hidden_group_home`. |
| `browser_panel.lua` | Flow widgets for the right-hand browser column: tab buttons, category buttons, item grid, status row, search/sort/paging controls; `sbz_ui.browser`. |
| `item_browser.lua` | Assembles the whole inventory window: full/lite style tables, page column, body and browser column; creates `sbz_ui.form`. |
| `lookup_refill.lua` | Per-player detached inventories for the lookup slot (drop an item to open its recipes) and the creative refill slot. |
| `craft_page.lua` | "craft" page: 3x3 grid, output, Craft All, pattern/rotate/clear buttons, lookup and trash slots. Includes code derived from unified_inventory_plus. |
| `equipment.lua` | Equipment system: four slots in a per-player detached inventory, `register_equipment`, Portable Storinator storage and utility gear with hooks, death/respawn handling, per-bag pages. Based on upstream `bags.lua`. |
| `craftguide_page.lua` | "craftguide" page: recipes and usages for an item, alternates paging, craft-to-grid and give-me actions. |
| `waypoints.lua` | "waypoints" page: five HUD waypoints per player (name, color, set, show/hide, teleport). |
| `player_settings.lua` | Player Settings window: sidebar of registered screens, HUD/inventory options, background music volume; `show_settings_formspec`. |
| `theme_preview.lua` | Live sample widgets, slots and colors in the player's theme, shown beside the theme list. |
| `player_theme_settings.lua` | The Themes screen of Player Settings: theme list, description, per-theme config widgets, preview. |
| `home.lua` | Home position storage (plain-text file in the world dir), `set_home`, `go_home`, and the two home buttons. |
| `misc.lua` | Registers `creative` and `ui_full` privileges, day/night buttons, settings/equipment/waypoints tab buttons, sound helpers, `clicking()` wrapper, permission helpers, trash-all. |
| `hud.lua` | Floating wielded-item-name HUD text above the hotbar, with a fade-out and hudbars-aware offset. |

## Documentation and project config

| File | Purpose |
| --- | --- |
| `README.md` | Short intro, dependencies, example of registering a page and button, doc links. |
| `API.md` | Public API: pages and buttons, crafts, sorting, canonical recipes, categories, equipment. |
| `COPYRIGHT.md` | Authors, licenses (GPL-3 for SBZ code, LGPL for upstream forks), fork commits, asset credits. |
| `docs/FEATURES.md` | Feature list. |
| `docs/SETTINGS.md` | Server settings table, chat commands and privileges. |
| `docs/UPSTREAM.md` | Why the mods were merged, what was removed, and the Flow rewrite. |
| `.luarc.json` | Lua language server config (LuaJIT, global names, library path). |
| `.luacheckrc` | Luacheck config (LuaJIT std, allowed globals, unused args allowed). |
| `stylua.toml` | StyLua formatter config. |

## Type annotations (`lua_ls/`)

LuaLS `---@meta` files declaring classes, fields and function signatures for
editor tooling. They carry no runtime code. One file per module of the same
name: `browser_panel`, `categories`, `context`, `crafting`, `equipment`,
`formspec_elements`, `formspecs`, `home`, `icons`, `item_browser`,
`item_filter`, `lookup_refill`, `metrics`, `misc`, `player_settings`,
`player_theme`, `registry`, `settings`, `theme_data` (largest; theme
definitions), `theme_preview`, `util`, `waypoints`. Each `*.meta.lua` file is
the signature reference for its matching `*.lua` file.

## Assets

### `sounds/` (9 .ogg files)

- `ui_click.ogg`: click sound played by `sbz_ui.play_click`.
- `trash.ogg`, `trash_all.ogg`, `trash_remix.ogg`, `trash_all_remix.ogg`,
  `trash_aggressive.ogg`: trash slot and clear-inventory sounds
  (`misc.lua` plays `trash_all_remix`; the others look like variants, with no
  direct reference found).
- `paperflip1.ogg`, `paperflip2.ogg`: page-turn sounds.
- `electricity.ogg`: played by the creative refill slot.

Note: `misc.lua` also plays `ui_morning`, `ui_owl`, `foley_click_generic` and
`foley_page_turn`, which are not in this archive and presumably come from
another SBZ mod.

### `textures/` (about 80 .png files)

Grouped by role (file names only; usage is inferred from names and code):

- Tab and action icons: `ui_craft_icon`, `ui_craftguide_icon`,
  `ui_craftgrid_icon`, `equipment_icon`, `waypoint_icon`,
  `waypoint_icon_neutral`, `ui_home_icon`, `ui_sethome_icon`,
  `ui_gohome_icon`, `ui_teleport`, `ui_sun_icon`, `ui_moon_icon`,
  `ui_search_icon`, `ui_reset_icon`, `ui_theme`, `ui_ok_icon`, `ui_no`.
- Navigation and sorting: `ui_dir_icon`, `ui_skip_icon`, `sbz_az_sort_icon`,
  `sbz_id_sort_icon`, `ui_double_icon`, `ui_1_icon` to `ui_5_icon`
  (arrow/step icons).
- Trash, lookup and slots: `ui_trash_icon`, `ui_trash_slot_icon`,
  `sbz_lookup_slot_icon`, `ui_single_slot`, `ui_single_slot_bright`,
  `ui_blank_image`.
- Crafting display: `ui_crafting_arrow`, `ui_crafting_long_arrow`,
  `ui_craft_mapgen_ore`, `sbz_color_rotate`, `sbz_xyz`.
- Craft-grid patterns: `pattern_1`, `pattern_3`, `pattern_3b`, `pattern_4`
  through `pattern_10` (including `6b`, `6c`), `pattern_rotate`,
  `pattern_rotate2`, `pattern_clear`.
- Backgrounds and panels: `ui_formbg_9_sliced`, `ui_smallbg_9_sliced`,
  `theme_utilitarian_bg`, `ui_red_icon_background`,
  `ui_blue_icon_background`, `ui_green_icon_background`.
- Portable Storinator item art: `portable_storinator_small`, `_medium`,
  `_large`, `_luggage`.
- Misc: `toggle_on`, `toggle_off`, `pencil`, `flag_wave`.

Some textures have no literal name match in the Lua files (for example
`ui_1_icon`..`ui_5_icon`, `ui_formbg_9_sliced`, `portable_storinator_luggage`).
They may be built from dynamic names, used by other mods, or leftovers; verify
before deleting.

## Runtime concepts worth knowing

- Pages are registered with `register_page(name, {build, on_enter, on_leave})`;
  `build` returns a Flow widget for the left column. Tab buttons are separate
  registrations (`register_button`).
- The window is one Flow form (`sbz_ui.form`): page on the left, item browser
  on the right, tab buttons along the bottom.
- Lite mode is a compact layout (server default, per-player, `/ui_lite`; the
  `ui_full` privilege overrides it).
- Item categorization and recipe indexing run once in
  `register_on_initialized`, after every mod has loaded.
- Per-player detached inventories exist for equipment, the lookup and refill
  slots, and the theme preview demo slots.
