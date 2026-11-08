# Flow Extras

An experimental collection of extra widgets for [flow](https://github.com/luk3yx/minetest-flow).

> Not officially associated with flow

Hard fork of [flow-extras](https://github.com/Lazerbeak12345/flow-extras) for Skyblock Zero. Upstream is also on [ContentDB](https://content.minetest.net/packages/lazerbeak12345/flow_extras/) and the [Minetest forums](https://forum.minetest.net/viewtopic.php?t=29766).

## Dependencies

`flow` and `formspec_ast` (see `mod.conf`).

## Usage

``` lua
local gui = flow.widgets

local form = flow.make_gui(function ()
    return gui.VBox{
        flow_extras.List{
            inventory_location = "current_player",
            list_name = "main",
            w = 5, h = 4,
            remainder = 4,
            remainder_v = true
        }
    }
end)
```

## Docs

- [`API.md`](API.md): usage patterns beyond the annotations.
- API types: LuaCATS annotations in `lua_ls/` (one stub per source file). IDEs using the `lua_ls` language server show them automatically. The busted tests in `spec/` double as usage examples.
- [`demo/init.lua`](demo/init.lua): runnable example form.
- [`docs/RULES.md`](docs/RULES.md): rules new widgets must follow.
- [`docs/DEVELOPMENT.md`](docs/DEVELOPMENT.md): running tests and release tooling.
- [`docs/TODO.md`](docs/TODO.md): planned work.
- [`COPYRIGHT.md`](COPYRIGHT.md): fork notice, licenses, asset credits.

## Textures

- `flow_extras_list_bg.png` is the default background for all list slots rendered by `flow_extras.List`.
- `flow_extras_list_inactive.png` is available for situations (like craft recipes) that need a deactivated list.
