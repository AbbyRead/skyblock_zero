# SBZ UI API

Signatures and field lists are in the type annotations under `lua_ls/`. All functions live on the global `sbz_ui` table.

## Pages and buttons

A page is the content shown to the left of the item browser. Register one with `sbz_ui.register_page(name, def)`:

```lua
sbz_ui.register_page("mypage", {
    build = function(player, ctx, style)
        -- Return a Flow widget, and optionally a table of page options.
        return gui.Label{ label = "Hello" }, { draw_inventory = false }
    end,
    on_enter = function(player, ctx, from) end, -- optional
    on_leave = function(player, ctx, to) end,   -- optional
})
```

- `ctx` is the player's `PlayerUIState`, created on first `sbz_ui.get_context(player)`.
- `style` holds the leaf sizes (button size, item grid dimensions) and `is_lite_mode`; the window size follows from Flow's layout. The page column is `sbz_ui.metrics.page_w` wide (the main inventory's width) and the shell expands the body into the room the main inventory and tab strip leave, so build it from nested `VBox`/`HBox` and let `expand = true` share out the rest. A page wider than the column grows the window.
- `draw_inventory = false` omits the main inventory below the page.
- `sbz_ui.metrics` holds the shared spacing and slot constants (`slots(n)` is the extent of `n` list slots), `sbz_ui.grid` lays buttons out in fixed columns, and `sbz_ui.icons` the textures several pages use.
- `on_enter` and `on_leave` must not redraw. `on_enter` is not run for the page a context starts on.
- Change pages with `sbz_ui.change_page` inside an `on_event` handler that returns true, or `sbz_ui.set_page` anywhere else. Wrap handlers in `sbz_ui.clicking` to play the click sound.
- `sbz_ui.override_page(name, fields)` merges fields into a registered page.

Tab buttons are registered with `sbz_ui.register_button(name, def)`. A click opens the page with the same name, unless `def.action` is set, in which case that function runs instead. `def.condition` hides the button when it returns false, and `hide_lite` hides it in lite mode unless the player has the `ui_full` privilege. `sbz_ui.override_button` works like `override_page`.

Player Settings tabs are registered with `sbz_ui.register_player_settings_screen(def, pos)`. Their `build` function returns the screen body. The returned widget fills the screen panel: use `expand = true` on what should take the spare room. The window follows the player's lite mode setting.

## Crafts

Register a craft type to describe how a kind of recipe is displayed:

```lua
sbz_ui.register_craft_type("mytype", {
    description = "Sample Craft", -- text below the arrow
    icon = "dummy.png",           -- image above the arrow
    width = 3,                    -- largest input grid
    height = 3,
    uses_crafting_grid = true,    -- allow copying the recipe to the craft grid
    dynamic_display_size = function(craft)
        -- Optional: return { width, height, items? } to override the size for one recipe.
    end,
})
```

Then register recipes of that type:

```lua
sbz_ui.register_craft({
    type = "mytype",
    output = "mymod:thing",
    items = { "mymod:a", "group:wood" },
    width = 0,    -- like core.register_craft; 0 means shapeless
    priority = 10, -- optional, see Sorting
    canonical = true, -- optional: main way to get the output, see Canonical recipes
})
```

Recipes from the engine's own registry are imported automatically. Use `sbz_ui.register_crafting_tool(type_name, item_name)` to list a tool that performs a craft type.

Read recipe data through the functions below, not the internal tables. Lists are already sorted for display.

- `sbz_ui.get_recipe_list(output)`: recipes producing an item, or `nil` if it has none (never an empty list once initialized). As in unified_inventory's `get_recipe_list2`, `recipe.output` is a list of `ItemStack`s (possibly empty), never an itemstring
- `sbz_ui.get_usage_list(item)`: recipes using an item as an ingredient, or `nil` if it has none. A recipe appears once per item, even if it has several outputs
- `sbz_ui.get_registered_outputs()`: names of all items with at least one recipe

Callbacks:

- `sbz_ui.register_on_craft_registered(fn(item_name, craft))` runs each time a craft is registered, before any ingredient checks. It also runs for recipes purged later.
- `sbz_ui.register_on_initialized(fn())` runs once, a short `core.after` delay after startup, when every mod has loaded and the recipe and category data is built.

## Sorting

Items can carry sort weights in their definition, set at registration or through `core.override_item` before mods finish loading. Weights are cached once after loading, so later changes are ignored.

- `ui_sort_browser`: weight in the item browser grid. Lower first. Defaults to `ui_sort_order`.
- `ui_sort_recipe`: weight used when sorting recipe and usage alternates. Lower first. Defaults to `ui_sort_order`.
- `ui_sort_order`: fallback for both. Defaults to 0.

How they apply:

- Item browser: by `ui_sort_browser`, then alphabetically (by display name when the player has A-Z sorting on, otherwise by item name).
- Recipe list: by `canonical` (canonical first), then recipe `priority` (higher first), then by the `ui_sort_recipe` weight of the first input item, then by registration order.
- Usage list: by `priority`, then by the `ui_sort_recipe` weight of the first output item, then by registration order.

`canonical` and `priority` always win over item weights. Group ingredients have no weight of their own and count as 0.

## Canonical recipes

Mark the main way(s) to get an output with `canonical = true`. Canonical recipes sort first in the craft guide's recipe list (not the usage list) and their arrow tooltip says "Main recipe". The field works on `core.register_craft`, `sbz_api.recipe.register_craft` and `sbz_ui.register_craft`. For engine recipes sbz_ui wraps `core.register_craft` and strips the field before the engine sees it, so the mod must load after sbz_ui.

For recipes you cannot edit, call `sbz_ui.tag_canonical_craft{ output = ..., recipe = ... }` (or `items = ...`); call it before the recipe is registered (e.g. at load time in the mod that owns the recipe). Matching uses the output stack and the ingredient names, ignoring their arrangement, so two shaped recipes with the same ingredients are indistinguishable.

## Categories

Categories organize the item browser. An item can be in several. The built-in set, in button order, is the list in `category_defs.lua`; a category's index is its position there unless it sets one. Creative Only and All Items are only shown in creative mode, and Uncategorized only while it has items. Hovering a category button shows its label and `description`.

```lua
sbz_ui.register_category("mycategory", {
    symbol = "mymod:item",    -- item name or texture shown as the button icon
    label = "My Category",    -- defaults to the name
    description = "What goes in here", -- second line of the tooltip
    index = 5,                -- lower first; defaults to 100, ties sort by name
    condition = function(player) return true end, -- optional; false hides the button for that player
    items = { "mymod:item" },
})
```

### Tagging items

Put the category on the item when registering it. This beats every automatic rule:

```lua
core.register_node("mymod:gizmo", {
    description = "Gizmo",
    ui_category = "machines",           -- or a list: { "machines", "weird" }
})
```

For items you cannot edit, call `sbz_ui.tag_item(name, categories)`, `sbz_ui.tag_items{ [name] = categories }` or `sbz_ui.tag_category(category, names)`. This is safe at load time, before the item is registered.

A tag replaces the rules for that item, so list every category it should be in. These stay derived whatever the tag says: `reciped` (a crafting-style recipe exists), `creative_only` (creative group, admin or creative item) and `chemicals` (everything in Elements or Compounds).

### Automatic fallback

Untagged items go through the ordered rules in `category_rules.lua`, which is the authoritative list; the first match wins. In short: drawer upgrades, sub-blocks, chemical formula in the description (one element symbol = Elements, several = Compounds), tubes and cables (powered tubes and pipes land in both), armor and registered equipment (Wearables), consumables (`eat` group, or a craftitem with `on_use` and no `tool_capabilities`; edible plants are also Flora), wieldable non-consumables (Tools), plants, storage (`storinator`, `drawer`, `smartshop_storage` or `bagslots` group, or "storinator" in the name), machine groups, craftitems (Parts), nodes. Use `ui_category` or a tag to override a consumable/tool guess. Weird is tag-only (non-mechanical, mysterious, high-sci-fi/fantasy items): it is never derived, so put `"weird"` in `ui_category` or a tag. At startup the log lists untagged items that look like Weird candidates (strange group or no recipe) as an audit aid.

Items with an empty name (shaped-variant legacy nodes such as half, inner and outer stairs) are never listed, whatever tags or rules say, except in All Items, where the item ID is shown in place of the name (`sbz_ui.get_item_description(name)`). The name is the item's `short_description`, else the first line of its `description`: other mods (sbz_base) append info lines to `description`, so the whole string is never empty. A name of only whitespace or formatting/translation escapes counts as empty. All Items also ignores the `hide_groups_ifempty` setting.

Sub-blocks are hidden from every category by the `hide_groups_ifempty` setting while the search box is empty, except in their own category. The group-to-category map is `sbz_ui.hidden_group_home`.

Uncategorized lists anything no tag or rule placed, and the server log warns with the names at startup. Anything there is a gap to fix with a tag or rule.

Categorization runs once in `sbz_ui.register_on_initialized`, after all mods registered their items. Before categorization runs, `add_category_item(s)` is the same as `tag_item`; after it, the item is added to the category directly. Prefer `ui_category` or `tag_item`.

Debugging: `/uicat [item]` (defaults to the wielded item) or `sbz_ui.explain_categories(name)` lists each category and what put the item there.

A rule may return several categories. Other functions: `get_visible_categories(player)`, `is_category_visible(name, player)`, `set_category_symbol`, `set_category_label`, `set_category_description`, `set_category_index`, `add_category_item(s)`, `remove_category_item`, `remove_category`, `find_category(item)` and `find_categories(item)`. "Most Everything" (`most`) and "All Items" (`all`, hidden items too; `sbz_ui.all_items_list`) are computed lists, not stored sets.

## Equipment

Worn gear lives in a per-player detached inventory with four single-item slots. Any slot takes any equipment item. Declare an item with `sbz_ui.register_equipment(name, def)`. If `def.item` is set, the item is registered as a tool as well. There are two kinds:

- `storage`: Portable Storinators. Each worn item carries an id in its stack meta, and its contents live in the player's own persistent inventory list named `sbz_ui_bag_` followed by that id, so contents follow the item, not the slot. Items from other mods in the `bagslots` group count as storage. A storage item needs `capacity`.
- `utility`: NOT FULLY IMPLEMENTED. Gear with effects, such as a jetpack or oxygen tank. The player toggles it on and off unless `toggleable = false`.

Hooks, all optional and run through `pcall` so one bad item cannot break the slots: `can_equip`, `on_equip`, `on_unequip`, and `on_step` (worn, switched-on items only). Hooks receive an `EquipmentInfo` table that says why they ran: joined, left, died, respawned, toggled, or removed.

The logic lives in `equipment/` (registry and hooks, storage and persistence, inventory callbacks, items) and the Flow pages in `equipment_page.lua`. `sbz_ui.equipment` holds helpers shared between those files; it is internal and may change.

`sbz_ui.collect_equipment(player)` removes every worn item and returns the stacks, each with its contents packed into its meta. Use it for death handling. By default worn gear is kept on death; set `sbz_ui_drop_equipment_on_death` to drop it.
