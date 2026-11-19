# Settings

## Server settings

Set these in `minetest.conf`. Unlisted defaults are as shown.

| Setting | Default | Effect |
| --- | --- | --- |
| `sbz_ui_trash` | `true` | Enable the trash slot |
| `sbz_ui_lite` | `false` | Server default for lite mode |
| `sbz_ui_hide_disabled_buttons` | `true` | Hide disabled buttons instead of graying them out |
| `sbz_ui_hide_uncraftable_items` | `false` | Hide items with no known recipe from the "Most Everything" category (no effect in creative mode) |
| `sbz_ui_only_names` | `true` | Show only the first line of the wielded item name on the HUD |
| `sbz_ui_max_item_name_length` | `80` | Longest wielded item name shown on the HUD |
| `sbz_ui_enable_craft_organize` | `true` | Show the pattern buttons |
| `sbz_ui_enable_craft_rotate` | `true` | Show the rotate buttons |
| `sbz_ui_enable_craft_clear` | `true` | Show the crafting grid clear button |
| `sbz_ui_enable_clear_inventory` | `true` | Show the Clear Inventory button (creative mode or `creative` privilege only) |
| `sbz_ui_enable_craft_all` | `true` | Show "Craft All" |
| `sbz_ui_craft_all_min_saturation` | `1` | "Craft All" refuses to run at or below this saturation (needs `stamina`) |
| `sbz_ui_enable_craftguide_craft` | `false` | Show the craft buttons in the crafting guide |
| `sbz_ui_enable_craftguide_give` | `false` | Show the give buttons in the crafting guide |
| `sbz_ui_drop_equipment_on_death` | `false` | Drop worn equipment, with storage contents, where the player dies |

Lite mode, hidden disabled buttons, hidden uncraftable items, and the automatically hidden groups (default `sub_block`) can also be set per player. The per-player value wins over the server value.

## Chat commands and privileges

- `/ui_lite [on|off]`: toggle lite mode for yourself
- `creative`: use the creative inventory
- `ui_full`: force the full layout when lite mode is the server default
