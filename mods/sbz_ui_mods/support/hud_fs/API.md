# hud_fs API

Function signatures and behavior are documented in [`lua_ls/init.meta.lua`](lua_ls/init.meta.lua). `hud_fs.show_hud` and `hud_fs.close_hud` are all you need to manage HUDs: incremental updates and HUD IDs are tracked internally. This file covers what the annotations cannot.

## Supported formspec features

All formspecs are assumed to be version 3 and the `formspec_version` element (if any) is ignored.

The following elements are supported:

- `size`
  - While there is no background for the HUD, this does change where the co-ordinates start from.
- `position`, `anchor`
  - **You need to use these to set the position of the HUD!**
  - See [the Minetest API documentation](https://minetest.gitlab.io/minetest/formspec/#positionxy) for more info.
  - You probably want `anchor` to have the same value as `position`.
- `padding`
  - When set, hud_fs attempts to calculate the form size in the same way that the client does.
  - Use `padding[0.05,0.05]` to make the HUD use roughly the same scaling as formspecs.
- `container`
- `label`
  - Because of HUD limitations, `core.colorize()` only works at the start of the label.
- `image`
- `box`
- `textarea`
  - If the name is non-empty a background is drawn behind the text.
  - Text will overflow vertically outside the specified height.
- `item_image`
  - Only works with some nodes, should work with all craftitems.
- `button`, `button_exit`, `image_button`, `image_button_exit`, `item_image_button`
  - Buttons become a grey box with a label in the middle.
  - The label has the same limitations as the `label` element.
  - The `noclip` option is ignored.
  - Item image buttons have the same limitations as `item_image`.
- `style`, `style_type`
  - See "Supported style properties" below.

All valid formspec elements not listed above are ignored.

### Supported style properties

| Property | Elements | Notes |
|----------|----------|-------|
| `textcolor` | `label`, buttons | A ColorString. A `core.colorize()` prefix on the label takes priority. |
| `font` | `label`, buttons, `textarea` | Comma-separated list of `bold`, `italic`, `mono`. |
| `font_size` | `label`, buttons, `textarea` | Absolute size, `+N` or `*N`. Converted approximately to a HUD text multiplier. |
| `border` | buttons, `textarea` | `false` removes the background box. For `textarea` the box only exists if the name is non-empty. |
| `bgimg` | buttons | Texture drawn behind the label. |

`label` has no name, so it only uses `style_type[label;...]` styles.

## Using normal HUD element definitions

If you want features that can't be implemented using formspecs, you can use a list of HUD elements (the tables sent to `hud_add`) instead. Example:

```lua
hud_fs.show_hud(player, "waypoints", {
    {
        type = "waypoint",
        world_pos = {x = 0, y = 0, z = 0},
        name = "Waypoint 1"
    },
    {
        type = "waypoint",
        world_pos = {x = 1, y = 2, z = 3},
        name = "Waypoint 2"
    }
})
```

The `type` field shown above is introduced in MT 5.9-dev. hud_fs will automatically convert this to `hud_elem_type` on older servers.
