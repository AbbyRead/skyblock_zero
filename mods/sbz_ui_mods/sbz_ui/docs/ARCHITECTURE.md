# Architecture

## Layers

Dependencies point down. A file may use anything in its own layer or a lower one, and nothing above it.

1. Foundation: `shared/`, `themes/`, `bootstrap/`, `engine/`, `ui/registry`, `ui/formspecs`, `ui/layout`.
2. Domain: `recipes/`, `categories/`, `equipment/{registry,storage,inventory,items}`, `waypoints/model`. No Flow.
3. Application: `inventory/*`.
4. Pages and entry points: `crafting/*`, `equipment/page`, `waypoints/page`, `player_settings/*`, `misc/*`.

Where a lower layer has to cause something in a higher one, the higher layer hands it a function. `engine/craft_hook` receives the tagging function, the inventory controller receives the redraw function, and the settings window receives the way back to the inventory.

All modules share the `sbz_ui` table and resolve `sbz_ui.<name>` at call time, so a wrong-way use works at runtime and only a check finds it. Run `python3 tools/layer_check.py <mod dir>` to list every `sbz_ui.<name>` use that points up a layer, and any Flow use in domain files. `tools/dependency_xref.py <mod dir>` is a different check: it finds uses of a symbol in a file that loads before the file defining it.

## Accepted integration points

These touch things outside the mod on purpose.

- `engine/craft_hook` replaces `core.register_craft`, because the engine has no extension point for recipe fields and this is the only way `canonical = true` can work on the engine's own call.
- `engine/join_order` inserts the waypoint HUD setup at the front of `core.registered_on_joinplayers`, because `core.register_on_joinplayer` cannot ask for an earlier slot and the HUD must exist before any other join callback runs.
- `engine/creative_compat` replaces `creative.set_creative_formspec` (and the older `creative_inventory` global), because the optional creative mod would otherwise draw its own inventory over this one.
- `categories/defs` names 21 items of other SBZ mods as category button icons, because a category button shows the item's own image, so each name must match an item registered by those mods. (`equipment/items` names two more in its recipes.)
- `themes/builtin` uses 14 `theme_*.png` textures that live in other mods, because that art is shipped by other mods of the game, not by this one; `sbz_ui.find_missing_theme_textures` audits them after all mods load, and `blank.png` comes from the engine.
