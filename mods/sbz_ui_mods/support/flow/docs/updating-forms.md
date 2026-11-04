# Updating Forms

A form is drawn once when you show it, and drawn again whenever something tells flow to redraw it. This page covers every way to trigger a redraw, how `ctx` survives them, and how long `ctx` lives. It assumes you have read [Getting Started](getting-started.md).

## Updating From Your Code

If some data displayed inside a form changes (for example a timer or progress indicator), you can use `my_gui:update(player)` or `my_gui:update_where(func)` (see the example below) to update the form without resetting `ctx` or showing the form again if the player has closed it.

Luanti has no way to change a form that is already open, so flow has to show the whole form again.

!!! warning "Updates can discard typed text"
    Because the whole form is shown again, players may lose text typed into fields that hasn't been sent to the server (which happens when they press a button or Enter) when the form is updated. See [Names and Values](common-aspects.md#names-and-values).

Here is a form with one button for each way to update it. The counter is a plain variable, not something stored in `ctx`, so flow cannot notice when it changes. Each button adds 1 to it and then redraws the forms that should show the new number.

```lua
local gui = flow.widgets
local counter = 0 -- External state; flow cannot track its changes.
local my_gui

local function add_button(label, update)
    return gui.Button {
        label = label,
        on_event = function(player, ctx)
            counter = counter + 1
            update(player, ctx)
        end,
    }
end

my_gui = flow.make_gui(function(player, ctx)
    ctx.test = 123 -- Used by update_where() below.
    return gui.VBox {
        gui.Label { label = "Counter: " .. counter },
        add_button("Add 1 and update my form", function(p)
            my_gui:update(p)
        end),
        add_button("Add 1 and update forms with ctx.test == 123", function()
            my_gui:update_where(function(_, c) return c.test == 123 end)
        end),
        add_button("Add 1 and update forms of admins", function()
            my_gui:update_where(function(p)
                return core.check_player_privs(p:get_player_name(), "server")
            end)
        end),
        add_button("Add 1 and update everyone's form", function()
            my_gui:update_where(function() return true end)
        end),
    }
end)
```

![Screenshot](images/sbz/007_updating-forms_updating-from-your-code.png)

Inside an [`on_event` handler](common-aspects.md#events), you can `return true` instead of calling `my_gui:update(player)`, as the click counter example below does.

!!! note "HUDs and inventories"
    If you're using a form as a HUD, you must call `my_gui:show_hud(player)` to update it. See [HUDs](huds.md) for how to show and close one. Inventory forms are updated with `set_as_inventory_for`, see [Inventory](inventory.md). The table in [Ways to Redraw a Form](#ways-to-redraw-a-form) compares all of them.

## Updating Keeps `ctx`

Updating a form does not reset `ctx`. In this example a timer redraws every open copy of the form each second, while the click counter stored in `ctx` survives every redraw:

```lua
local gui = flow.widgets
local seconds = 0 -- Shared by every open copy of the form.

local form = flow.make_gui(function(player, ctx)
    return gui.VBox {
        gui.Label { label = ("Form drawn after %d seconds"):format(seconds) },
        gui.Label { label = ("Clicks (kept in ctx): %d"):format(ctx.clicks or 0) },
        gui.Button {
            label = "Click me",
            on_event = function(player, ctx)
                ctx.clicks = (ctx.clicks or 0) + 1
                return true -- redraw this form
            end,
        },
    }
end)

local function tick()
    seconds = seconds + 1
    form:update_where(function() return true end)
    core.after(1, tick)
end
core.after(1, tick)

form:show(core.get_player_by_name("current_player"))
```

![Screenshot](images/sbz/008_updating-forms_updating-keeps-ctx.png)

## Redrawing When a Value Changes

You often do not need `return true`. If your build function reads the value of a named input from `ctx.form`, flow notices and redraws the form by itself whenever the player changes that value.

```lua
local form = flow.make_gui(function(player, ctx)
    return gui.VBox {
        gui.Checkbox { name = "advanced", label = "Show advanced options", selected = true },

        -- Reading ctx.form.advanced here makes flow redraw the form
        -- whenever the checkbox changes.
        ctx.form.advanced and gui.Label { label = "Advanced options" }
            or gui.Nil {},
    }
end)
```

![Screenshot](images/sbz/009_updating-forms_redrawing-when-a-value-changes.png)

The rules are:

- Only reads while the build function runs count, including reads in helper functions that it calls. Reading `ctx.form` inside an `on_event` function does not.
- The form is only redrawn if the value is different from the stored one.
- If the element has its own `on_event` function, there is no automatic redraw. That function has to `return true` instead.
- Text fields only send their text when the player presses a button or Enter (see [Names and Values](common-aspects.md#names-and-values)), so the redraw happens then, and only if the text is different from the stored one. Pressing a button with the text unchanged does not redraw because of the field.

Here are the two cases that surprise people. Only `Show details` redraws the form when ticked:

```lua
local form = flow.make_gui(function(player, ctx)
    return gui.VBox {
        -- No on_event, and the build function reads it below: ticking
        -- this redraws the form.
        gui.Checkbox { name = "details", label = "Show details" },

        -- Has its own on_event: ticking this does NOT redraw the form
        -- unless the function returns true.
        gui.Checkbox {
            name = "loud", label = "Loud",
            on_event = function(player, ctx) end,
        },

        gui.Label {
            label = ("details = %s, loud = %s"):format(
                tostring(ctx.form.details), tostring(ctx.form.loud)),
        },
    }
end)
```

![Screenshot](images/sbz/010_updating-forms_redrawing-when-a-value-changes-2.png)

## Context Lifetime by Mode

How long `ctx` lives depends on how the form is shown:

| How the form is shown | Where `ctx` comes from | How long it is kept |
| --- | --- | --- |
| `my_gui:show(player, ctx)` | The table you pass, or a new empty one. | Until the form is closed. `update`, `update_where` and `return true` keep it. Calling `show` again starts with a new one. |
| `my_gui:set_as_inventory_for(player, ctx)`, see [Inventory](inventory.md) | The table you pass. If you pass none and this form is already the player's inventory, the existing `ctx` is reused, otherwise a new empty one. | Until the form is unset or the player leaves. Passing a new `ctx` replaces the old one. |
| `my_gui:show_hud(player, ctx)`, see [HUDs](huds.md) | The table you pass, or a new empty one every time. | Not kept: flow remembers nothing between calls, so pass your own table each time. |
| `my_gui:render_to_formspec_string(player, ctx)`, see [Rendering to a Formspec](experimental.md#rendering-to-a-formspec) | The table you pass, or a new empty one. | Flow keeps nothing: pass the same `ctx` each time you redraw. |

## Ways to Redraw a Form

| Way | Redraws | Keeps `ctx` | Works for |
| --- | --- | --- | --- |
| `return true` from `on_event` or `on_key_enter` | The form of the player who used it | Yes | Forms shown with `show` and inventory forms |
| Reading `ctx.form.name` in the build function (see [Redrawing When a Value Changes](#redrawing-when-a-value-changes)) | The form of the player who changed the value | Yes | Forms shown with `show` and inventory forms |
| `my_gui:update(player)` | One player, if they have the form open | Yes | Forms shown with `show` only |
| `my_gui:update_where(func)` | Every player with the form open for whom `func(player, ctx)` returns `true` | Yes | Forms shown with `show` only |
| `my_gui:set_as_inventory_for(player, ctx)` | One player | Reused if you pass none | Inventory forms only |
| `my_gui:show_hud(player, ctx)` | One player | No | HUDs only |
| `my_gui:show(player, ctx)` | One player (and the old form is replaced) | No, starts from the `ctx` you pass | Forms shown with `show` |
