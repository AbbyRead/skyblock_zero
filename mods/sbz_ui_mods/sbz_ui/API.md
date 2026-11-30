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

Tab buttons are registered with `sbz_ui.register_button(name, def)`. `def` is a `gui.ImageButton` definition (`texture_name`, `tooltip`, `on_event`, `style`, `drawborder`, `pressed_texture_name`, ...); the tab strip sets `w` and `h`. A click opens the page with the same name, unless `def.on_event(player, ctx)` is set, in which case that function runs instead and returns true to redraw the window. `texture_name` and `tooltip` may be functions of the player, for buttons that show a state. Three fields are not Flow's: `condition` hides the button when it returns false (it is greyed out instead when the player has "hide disabled buttons" off), `hide_lite` hides it in lite mode unless the player has the `ui_full` privilege, and `order` is a number that places it in the strip (ascending; buttons with equal `order` keep registration order; default `sbz_ui.button_order.default`, 100). `sbz_ui.button_order` lists the keys of the built-in buttons (`crafting_grid` 10, `recipe_page` 20, `home_pos_set`, `home_pos_go`, `fullbright`, `player_settings`, `equipment`, `waypoints` 80 and `clear_inventory` 90; the Teleport to Core button, `to_core`, is always last), so a mod can place its button relative to them, for example `order = sbz_ui.button_order.recipe_page + 1`. `sbz_ui.override_button` works like `override_page`; passing `order` moves the button. The old `image` and `action` fields are now `texture_name` and `on_event`; registering with the old names raises an error.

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

- `sbz_ui.register_on_craft_registered(fn(item_name, craft))` runs each time a craft is registered, before the usage index checks ingredients, so it also runs for recipes purged there later. Engine recipes that the import skips because an ingredient is unknown or hidden (`not_in_craft_guide`) are never registered and never reach it. If the recipes phase fails and is retried, it rolls back and runs again, so callbacks can see the same recipe twice and must be idempotent.
- `sbz_ui.register_on_initialized(fn())` runs once, a short `core.after` delay after startup, when every mod has loaded and the recipe and category data is built. Startup runs as ordered phases (recipes, then categories) and these callbacks run last. A callback registered after startup finished is not run.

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

Categories organize the item browser. An item can be in several. The built-in set, in button order, is the list in `src/categories/defs.lua`; a category's index is its position there unless it sets one. Creative Only and All Items are only shown in creative mode, and Uncategorized only while it has items. Hovering a category button shows its label and `description`.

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

Untagged items go through the ordered rules in `src/categories/rules.lua`, which is the authoritative list; the first match wins. In short: drawer upgrades, sub-blocks, chemical formula in the description (an item in the `chem_element` group whose first description line ends in a formula: one element symbol = Elements, several = Compounds; without the group the formula is ignored), tubes and cables (powered tubes and pipes land in both), armor and registered equipment (Wearables), consumables (`eat` group, or a craftitem with `on_use` and no `tool_capabilities`; edible plants are also Flora), wieldable non-consumables (Tools), plants, storage (`storinator`, `drawer`, `smartshop_storage` or `bagslots` group, or "storinator" in the name), machine groups, craftitems (Parts), nodes. Use `ui_category` or a tag to override a consumable/tool guess. Weird is tag-only (non-mechanical, mysterious, high-sci-fi/fantasy items): it is never derived, so put `"weird"` in `ui_category` or a tag. At startup the log lists untagged items that look like Weird candidates (strange group or no recipe) as an audit aid.

Items with an empty name (shaped-variant legacy nodes such as half, inner and outer stairs) are never listed, whatever tags or rules say, except in All Items, where the item ID is shown in place of the name (`sbz_ui.get_item_description(name)`). The name is the item's `short_description`, else the first line of its `description`: other mods (sbz_base) append info lines to `description`, so the whole string is never empty. A name of only whitespace or formatting/translation escapes counts as empty. All Items also ignores the `hide_groups_ifempty` setting.

Sub-blocks are hidden from every category by the `hide_groups_ifempty` setting while the search box is empty, except in their own category. The group-to-category map is `sbz_ui.hidden_group_home`.

Uncategorized lists anything no tag or rule placed, and the server log warns with the names at startup. Anything there is a gap to fix with a tag or rule.

Categorization runs once during startup initialization (the category phase, before any `sbz_ui.register_on_initialized` callback), after all mods registered their items. Before categorization runs, `add_category_item(s)` is the same as `tag_item`; after it, the item is added to the category directly. Prefer `ui_category` or `tag_item`.

Debugging: `/uicat [item]` (defaults to the wielded item) or `sbz_ui.explain_categories(name)` lists each category and what put the item there.

A rule may return several categories. Other functions: `get_visible_categories(player)`, `is_category_visible(name, player)`, `set_category_symbol`, `set_category_label`, `set_category_description`, `set_category_index`, `add_category_item(s)`, `remove_category_item`, `remove_category`, `find_category(item)` and `find_categories(item)`. "Most Everything" (`most`) and "All Items" (`all`, hidden items too; `sbz_ui.all_items_list`) are computed lists, not stored sets.

## Equipment

Worn gear lives in a per-player detached inventory with four single-item slots. Any slot takes any equipment item. Declare an item with `sbz_ui.register_equipment(name, def)`. If `def.item` is set, the item is registered as a tool as well. There are two kinds:

- `storage`: Portable Storinators. Each worn item carries an id in its stack meta, and its contents live in the player's own persistent inventory list named `sbz_ui_bag_` followed by that id, so contents follow the item, not the slot. Items from other mods in the `bagslots` group count as storage. A storage item needs `capacity`.
- `utility`: NOT FULLY IMPLEMENTED. Gear with effects, such as a jetpack or oxygen tank. The player toggles it on and off unless `toggleable = false`.

Hooks, all optional and run through `pcall` so one bad item cannot break the slots: `can_equip`, `on_equip`, `on_unequip`, and `on_step` (worn, switched-on items only). Hooks receive an `EquipmentInfo` table that says why they ran: joined, left, died, respawned, toggled, or removed.

The logic lives in `src/equipment/` (registry and hooks, storage and persistence, inventory callbacks, items) and the Flow pages in `src/equipment/page.lua`. `sbz_ui.equipment` holds helpers shared between those files; it is internal and may change.

`sbz_ui.collect_equipment(player)` removes every worn item and returns the stacks, each with its contents packed into its meta. Use it for death handling. By default worn gear is kept on death; set `sbz_ui_drop_equipment_on_death` to drop it (see Server configuration).

## Server configuration

`sbz_ui.config` holds the server flags from `minetest.conf` as plain fields, read once at startup. A change to `minetest.conf` needs a restart. Treat the table as read-only. Fields and the setting each one comes from are in `lua_ls/config.d.lua`; the settings themselves are in `docs/SETTINGS.md`.

- `enable_craft_organize`, `enable_craft_rotate`, `enable_craft_clear`, `enable_craft_all`: show the craft page buttons.
- `enable_craftguide_craft`, `enable_craftguide_give`: show the craft and give buttons in the craft guide.
- `enable_clear_inventory`: show the Clear Inventory button (creative players only).
- `enable_trash_slot`: show the trash slot for you to drop item stacks into.
- `drop_equipment_on_death`: drop worn equipment where the player dies.
- `max_item_name_length`: longest wielded item name on the HUD; 0 or less means no limit.

## Themes

A theme sets the look of every inventory and settings window: button images, background, slot colors and text colors. Players pick one in Player Settings, under Themes; the choice is stored in the player meta keys `theme_name` (the theme id) and `theme_config_<id>` (that theme's settings, serialized). A player whose theme is not registered gets `sbz_ui.default_theme` (`"space"`). Field lists of everything below are in `lua_ls/themes.d.lua` (`ThemeDef`, `ThemeSettingDef`, `ThemeConfig`).

Register a theme with `sbz_ui.register_theme(id, def)` while your mod loads, from a mod that depends on `sbz_ui`. `id` must match `[%w_]+` and must stay the same for good, because it is saved in player data. It returns `false` and logs a warning if the id is taken, and raises an error for a malformed `id` or `def`. A flawed `def` is not fatal: `sbz_ui.validate_theme(def)` lists the schema problems, and they are logged as warnings. Themes show up in the Themes list in registration order (`sbz_ui.theme_order`).

```lua
sbz_ui.register_theme("mytheme", {
    name = S("My Theme"),                 -- required, shown on the list button
    description = S("Warm and dark."),    -- required, shown under the list
    settings = {                          -- optional, see Settings
        HUE = { type = "int", default = 0, min = -180, max = 180,
                description = S("Hue Offset (in Degrees)"), role = "hue", widget = "slider" },
        FONT = { type = "bool", default = false, description = S("Force mono font"),
                 when_true = ";font=mono", when_false = "", role = "mono_font" },
    },
    button = {
        shared = "bgimg_middle=10;padding=-7,-7@@FONT",
        states = {
            normal = ";bgimg=mytheme_button.png^[hsl:@@HUE",
            hovered = ";bgimg=mytheme_button_hover.png^[hsl:@@HUE",
        },
    },
    background = { image = "mytheme_bg.png^[hsl:@@HUE:0:5", middle = 16 },
    background_color = "#00000050",
    list_colors = { "#11111169", "#5A5A5A", "#242430", "#030d19", "#ede5ff" },
    colors = {
        text = "#ede5ff", button_text = "#fcf8ff", box = "#181721",
        highlight_bg = "#382E4A", highlight_fg = "#d6c8ff", title = "#BC4A9B", mono = "#5DAF8D",
    },
    box_border = { color = "#403353", width = -2 },
    slot_icon_color = "#c8bfe7",
    hypertext_tags = { global = "text", big = "title", bigger = "title", mono = "mono" },
})
```

Only `name` and `description` are required. The built-in themes in `src/themes/builtin.lua` are complete examples.

### What a theme defines

- `colors`: named colors. A value is a colorspec or `function(config)` returning one; the function gets the raw config (bool settings stay booleans). sbz_ui reads `text`, `button_text`, `box`, `field_bg`, `field_border` (optional, used by `sbz_ui.themed_field`), `highlight_bg`, `highlight_fg`, `title` and `mono`. Other keys are free for your own use and come back through `sbz_ui.get_theme_color`. Missing keys just skip that styling.
- `list_colors`: the `listcolors[]` values: 2, 3 or 5 entries (slot background, slot hover, slot border, tooltip background, tooltip text).
- `list_bg`: texture(s) drawn behind every inventory slot, a string or a list in slot order (it loops; `false` skips a slot). `list_bg_hotbar` replaces it for the main inventory slots on the hotbar. The engine draws the slot color over the texture, so `list_colors[1]` must be translucent or the texture is hidden (a warning is logged once).
- `button`: `shared` is a `style_type[]` fragment applied to every state; each entry of `states` is appended to it for that state (`normal`, `hovered`, `focused`, `pressed`) and applied to `button` and `button_exit`. `image_states` does the same for `image_button` and `item_image_button` and falls back to `states`.
- `background`: `image` and `middle` (a number or a table of `background9[]` middle values), drawn over the whole formspec. `background_color` is the `bgcolor[]` color.
- `box_border`: border of `box[]` elements; a negative `width` is in pixels. It only applies when `colors.box` is set.
- `slot_icon_color`: tint for the icons drawn over empty slots. Leave it out to keep the textures as they are.
- `hypertext_tags`: maps the `global`, `big`, `bigger` and `mono` hypertext tags to keys of `colors`. Every key must exist in `colors`.
- `custom_formspec`: a raw formspec fragment added last, so it can override anything above. `@@KEY` placeholders work in it.
- `palette`: optional. Player Settings reads `neutral_green` from it to highlight selected buttons; without it `sbz_ui.default_palette` is used.

All colors except `palette` are shifted by the theme's hue setting, if it has one (below). Textures are not: put `^[hsl:@@HUE` in the texture strings that should follow it.

### Settings

`settings` maps a name to a definition and gives the player options on the Themes screen, which builds its widgets from it. Names match `[%w_]+` and cannot be `raw`, `colors` or `protocol_version`. Each definition needs `type` (`"bool"`, `"int"`, `"float"` or `"string"`), `default` and `description`. Values are checked on every read; an invalid or missing saved value falls back to `default`.

- `int` and `float` take `min` and `max`, and `widget = "slider"` (needs both) or `"field"`. `string` takes `max_length` (default `sbz_ui.DEFAULT_STRING_MAX_LENGTH`, 64) and does not allow control characters. `bool` is always a checkbox.
- `role = "hue"` (int or float): the value is the number of degrees all of the theme's colors are rotated by. `role = "mono_font"` (bool, needs `when_true`): when true, that font fragment is applied to every text element and hypertext. Each role can be used once per theme. (Older themes with settings named `HUE` or `FONT` and no `role` still work but log a warning.)
- `@@NAME` in `button.shared`, `button.states`, `button.image_states`, `background.image` and `custom_formspec` is replaced by the setting's value: numbers as they are, strings formspec-escaped, a bool with `when_true` by that fragment when true and by `when_false` (empty if unset) when false. A bool without `when_true` is written as `true` or `false`. A placeholder without a setting is left as written and logged once.

### Textures

Texture names in a theme must come from some loaded mod's `textures/` folder, not necessarily yours. Once all mods have loaded, the log lists the ones nobody provides (`sbz_ui.find_missing_theme_textures(def)` returns them as a sorted list). `blank.png`, `unknown_item.png` and `unknown_node.png` count as present.

### Reading a player's theme

- `sbz_ui.get_theme(player)` and `sbz_ui.get_theme_id(player)`: the theme in use and its id. `sbz_ui.theme_data[id]` and `sbz_ui.theme_order` are the registry.
- `sbz_ui.get_theme_colors(player)`: the resolved colors (hue applied, functions called) as a private copy. `sbz_ui.get_theme_color(player, key)` returns one without copying. Use these to match your own UI to the player's theme.
- `sbz_ui.get_theme_list_colors(player)` and `sbz_ui.get_theme_box_border(player)`: the resolved `list_colors` and `box_border`.
- `sbz_ui.get_theme_config(player, raw_config)`: the player's setting values, validated. With `raw_config` true you get just the values; otherwise bool settings are already their fragments and `colors`, `raw` and `protocol_version` are added.
- `sbz_ui.get_hypertext_prepend(player)`: the theme's tags for a standalone `hypertext[]`, which does not inherit the formspec prepend.
- `sbz_ui.get_slot_icon_texture(player, texture)`: `texture` tinted with `slot_icon_color`.
- `sbz_ui.prepend_from_theme(theme, config)` builds the `formspec_prepend[]` string for any theme and config.

Results are cached per player and notice changes to the stored name and config on their own. If you change a registered theme table in place, call `sbz_ui.invalidate_theme_cache(player)` for the players concerned, then `sbz_ui.update_theme(player)` to send the new prepend and `sbz_ui.refresh(player)` to rebuild their inventory window, which bakes in some theme values when it is built.
