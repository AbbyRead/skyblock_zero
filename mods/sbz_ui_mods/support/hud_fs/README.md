# hud_fs

A Minetest mod library to make handling formspec-like HUDs easier.

## Dependencies

- `formspec_ast` (required)
- `modlib` (optional): used to parse ColorStrings when it is available.

## Usage

``` lua
hud_fs.show_hud(player, "mymod:hud",
    "size[4,1] position[1,0] anchor[1,0] label[0.25,0.5;Hello]")
hud_fs.close_hud(player, "mymod:hud")
```

## API

- `hud_fs.show_hud(player, formname, formspec)`: Displays or updates a HUD with the specified formname and formspec.
  - `formspec` can also be a formspec_ast tree for more advanced usage.
- `hud_fs.close_hud(player, formname)`: Closes `formname`. Equivalent to `hud_fs.show_hud(player, formname, "")`.

The player parameter in the above function can either be a player object or a player name.

*If you just want to manage HUDs, that's all you need to know!* Don't worry about trying to get incremental updates or tracking HUD IDs, `hud_fs` does that for you behind-the-scenes.

### Supported formspec features

All formspecs are assumed to be version 3 and the `formspec_version` element (if any) is ignored.

The following elements are supported:

- `size`
  - While there is no background for the HUD, this does change where the coordinates start from.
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
- `style`

All valid formspec elements not listed above are ignored.

### Using normal HUD element definitions

If you want features that can't be implemented using formspecs, you can use a list of HUD elements (the tables sent to `hud_add`) instead.

## Documentation

- [API.md](API.md): supported formspec features and HUD element definitions.
- [lua_ls/init.meta.lua](lua_ls/init.meta.lua): function reference.
- [docs/FAQ.md](docs/FAQ.md)
- [docs/performance.md](docs/performance.md)
- [COPYRIGHT.md](COPYRIGHT.md): fork notice, copyright and licenses.
