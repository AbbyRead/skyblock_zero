# Getting Started

This page takes you from an empty mod to a form that reacts to the player. Each step builds on the last, and everything else (updating forms, styling, HUDs, ...) is covered on later pages.

## Setup

Add `flow` to the dependencies in your mod's `mod.conf`:

```ini
depends = flow
```

At the top of each Lua file that builds forms, add:

```lua
local gui = flow.widgets
```

Every element (label, button, box, ...) is a function in `gui`, and the examples in this documentation assume this line exists. See [Terms Used in This Documentation](glossary.md) if a word is unfamiliar.

## Your First Form

A *form* is a menu shown to a player. You describe it with a *build function*, which returns the elements to show, and pass that to `flow.make_gui()`. `form:show(player)` then shows it.

```lua
local gui = flow.widgets

local form = flow.make_gui(function(player, ctx)
    return gui.VBox {
        gui.Label { label = "Hello world!" },
        gui.ButtonExit { label = "Close" },
    }
end)

core.register_chatcommand("hello", {
    description = "Show the hello form",
    func = function(name)
        form:show(core.get_player_by_name(name))
    end,
})
```

![Screenshot](images/sbz/003_getting-started_your-first-form.png)

Run `/hello` in game to open it. You gave no positions or sizes: flow stacked the label above the button and sized both to fit their text.

!!! tip "Playground"
    To skip the mod setup while you experiment, use the [online playground](https://luk3yx.gitlab.io/minetest-flow-playground/). Many snippets in this documentation have a "run" button.

## The Build Function

The build function is called every time the form is drawn, with the player and a context table (`ctx`). It returns one *root element*, which holds everything else in the form. Because it runs again on every redraw, build the form from the current state rather than keeping elements around.

`ctx` belongs to one player's copy of the form. Flow keeps the same table for as long as the form is open and passes it to the build function and to every event function, so you can store anything in it. `form:show(player, ctx)` uses the table you pass as is, or a new empty one if you leave it out.

!!! warning "Do not use `form` as a `ctx` key"
    Flow stores the current values of the form's inputs in `ctx.form`. Do not use `form` as a key of your own or replace `ctx.form`: flow raises an error if you do that in the build function.

## Arranging Elements

Layout elements place the elements inside them. [`gui.VBox`](layout-elements.md#guivbox) stacks them vertically, and [`gui.HBox`](layout-elements.md#guihbox) puts them side by side. Nest them to build up a layout:

```lua
local form = flow.make_gui(function(player, ctx)
    return gui.VBox {
        gui.Label { label = "Are you sure?" },
        gui.HBox {
            gui.ButtonExit { label = "Cancel" },
            gui.ButtonExit { label = "Confirm" },
        },
    }
end)
```

![Screenshot](images/sbz/004_getting-started_arranging-elements.png)

Sizes are measured in inventory slots and are worked out for you. When you need more control, see [Layout Elements](layout-elements.md), [Padding and Spacing](padding.md), and [Common Aspects](common-aspects.md#sizes).

## Reading Input and Reacting

Give an input element a `name` and flow stores its current value in `ctx.form[name]`. Give an element an `on_event` function to run code when the player uses it. Return `true` from `on_event` to redraw the form with the new state:

```lua
local form = flow.make_gui(function(player, ctx)
    return gui.VBox {
        gui.Label {
            label = ctx.greeted
                and ("Hello, " .. ctx.greeted .. "!")
                or "Type your name and press the button.",
        },
        gui.Field { name = "username", label = "Your name" },
        gui.Button {
            label = "Greet me",
            on_event = function(player, ctx)
                if ctx.form.username ~= "" then
                    ctx.greeted = ctx.form.username
                end
                return true
            end,
        },
    }
end)
```

![Screenshot](images/sbz/005_getting-started_reading-input-and-reacting.png)

Text fields only send their text when the player presses a button or Enter, which is why the greeting appears on the button press. See [Names and Values](common-aspects.md#names-and-values) and [Events](common-aspects.md#events) for the details.

## A Complete Example

This form combines everything above, and adds a way to start with a value from outside. The three `ctx` values in it look alike but differ:

| Name in the example | What it is | Who writes it |
| --- | --- | --- |
| `ctx.value` | The starting `ctx`: whatever you passed to `form:show`. | You, before the form is shown. |
| `ctx.form.cool_dropdown` | The live value of the input named `cool_dropdown`. | Flow: it sets the initial value on the first draw and updates it when the player changes the input. |
| `ctx.picked` | Your own state. | Your `on_event` function, when the player presses the button. |

All three are in the same table.

```lua
local gui = flow.widgets
local STARTING_SELECTION = 3 -- Change and rerun to see the difference.

local function build_vbox(player_obj, ctx)
    return gui.VBox {
        gui.Label { label = "Here is a dropdown:" },
        gui.Dropdown {
            name = "cool_dropdown",
            items = { 'First item', 'Second item', 'Third item' },
            index_event = true,
            selected_idx = ctx.value or 1
        },
        gui.Button {
            label = "Get dropdown index",
            on_event = function(player, ctx)
                local idx = ctx.form.cool_dropdown or ctx.value or 1
                core.chat_send_player(player:get_player_name(),
                    ("You have selected item #%d!"):format(idx))

                -- Remember the index and redraw so the label below shows it.
                ctx.picked = idx
                return true
            end,
        },
        gui.Label {
            label = ctx.picked
                and ("You have selected item #%d!"):format(ctx.picked)
                or "Pick an item, then press the button.",
        },
    }
end

local form = flow.make_gui(build_vbox)
-- "singleplayer" is the default player name in single-player games.
local player_obj = core.get_player_by_name("singleplayer")

form:show(player_obj, { value = STARTING_SELECTION }) -- Starting ctx is optional.
```

![Screenshot](images/sbz/006_getting-started_a-complete-example.png)

Pick an item and press the button: the button's `on_event` function stores the index in `ctx.picked` and returns `true`, which redraws the form so that the label under the button changes. The same message is also sent to the chat.

The flow repository also has an [`example.lua`](https://gitlab.com/luk3yx/minetest-flow/-/blob/main/example.lua) that demonstrates layouting and [alignment](common-aspects.md#automatic-alignment) in more depth.

!!! tip "Try that example in game"
    In singleplayer, a player with the `server` privilege can run `/flow-example` to open it.

## Where to Go Next

- **Change what is on screen while a form is open:** [Updating Forms](updating-forms.md) covers `update`, `update_where`, automatic redraws, and how long `ctx` lives.
- **Learn the elements:** [Functional Elements](functional-elements.md) for labels, buttons, fields, and so on, and [Layout Elements](layout-elements.md) for boxes, scrolling, and wrapping.
- **Make it look right:** [Styling](styling.md), [Padding and Spacing](padding.md), and [Hiding Elements](hiding-elements.md).
- **Show it somewhere else:** [Inventory](inventory.md) and [HUDs](huds.md).
