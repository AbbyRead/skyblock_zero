# SBZ UI

Everything a Skyblock Zero player sees and clicks on in the inventory: the tabbed inventory window built with Flow (item browser, craft grid, crafting guide, equipment, waypoints, home), the Player Settings screen, and the player theme system. It is a combination of what was once four mods: unified_inventory, unified_inventory_plus, sbz_player_settings, and the earlier rendition of sbz_ui, which was basically just UI theme code.

See [docs/UPSTREAM.md](docs/UPSTREAM.md) for how the optional mods are used.

## Dependencies

- Required: `sbz_base`, `flow`, `flow_extras`
- Optional: `creative`, `hudbars`, `fakelib` (Craft All is hidden without it)

## Usage

Consult the [Flow documentation](https://luk3yx.gitlab.io/minetest-flow/) if you would like to try your hand at avoiding direct contact with formspec.

Other mods add their own pages and tab buttons:

```lua
sbz_ui.register_page("mypage", {
    build = function(player, ctx, style)
        return flow.widgets.Label{ label = "Hello" }
    end,
})

sbz_ui.register_button("mypage", {
    texture_name = "mymod_button.png",
    tooltip = "My page",
})
```

## Documentation

- [API.md](API.md): pages, buttons, crafts, sorting, categories, equipment
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): layers, the layer check, accepted engine integration points
- [docs/FEATURES.md](docs/FEATURES.md): what the UI offers
- [docs/SETTINGS.md](docs/SETTINGS.md): server settings and chat commands
- [docs/UPSTREAM.md](docs/UPSTREAM.md): origin of the code and why it was merged
- [COPYRIGHT.md](COPYRIGHT.md): authors, licenses, and asset credits
