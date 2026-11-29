# Settings

## Server settings

Set these in `minetest.conf`. Unlisted defaults are as shown. The server reads them once at startup, so a change needs a restart.

| Setting | Default | Effect |
| --- | --- | --- |
| `sbz_ui_lite` | `false` | Server default for lite mode |
| `sbz_ui_hide_disabled_buttons` | `true` | Hide disabled buttons instead of graying them out |
| `sbz_ui_hide_uncraftable_items` | `false` | Hide items with no known recipe from the "Most Everything" category (no effect in creative mode) |
| `sbz_ui_only_names` | `true` | Show only the first line of the wielded item name on the HUD |
| `sbz_ui_max_item_name_length` | `80` | Longest wielded item name shown on the HUD, in characters |
| `sbz_ui_enable_craft_organize` | `true` | Show the pattern buttons |
| `sbz_ui_enable_craft_rotate` | `true` | Show the rotate buttons |
| `sbz_ui_enable_craft_clear` | `true` | Show the crafting grid clear button |
| `sbz_ui_enable_clear_inventory` | `true` | Show the Clear Inventory button (creative mode or `creative` privilege only) |
| `sbz_ui_enable_craft_all` | `true` | Show "Craft All" |
| `sbz_ui_enable_craftguide_craft` | `true` | Show the craft buttons in the crafting guide |
| `sbz_ui_enable_craftguide_give` | `false` | Show the give buttons in the crafting guide |
| `sbz_ui_enable_trash_slot` | `true` | Show the trash slot in the crafting grid screen |
| `sbz_ui_enable_home_set_go_buttons` | `false` | Show the Set Home and Go Home buttons |
| `sbz_ui_require_creative_home_set_go` | `false` | Only show the home buttons in creative mode (no effect while `sbz_ui_enable_home_set_go_buttons` is `false`) |
| `sbz_ui_drop_equipment_on_death` | `false` | Drop worn equipment, with storage contents, where the player dies |
| `sbz_ui_fullbright_enabled` | `true` | Allow the Fullbright toggle (button and `/fullbright`) at all; `false` disables it for everyone |
| `sbz_ui_fullbright_require_server_or_creative` | `true` | Only allow Fullbright in creative mode or with the `server` privilege (no effect while `sbz_ui_fullbright_enabled` is `false`) |

Lite mode, hidden disabled buttons, hidden uncraftable items, and the automatically hidden groups (default `sub_block`) can also be set per player. The per-player value wins over the server value.

## Chat commands and privileges

- `/ui_lite [on|off]`: toggle lite mode for yourself
- `creative`: use the creative inventory
- `server`: use Fullbright without creative mode, if `sbz_ui_fullbright_require_server_or_creative` is enabled
- `ui_full`: force the full layout when lite mode is the server default
