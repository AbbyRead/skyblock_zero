# Advanced Features

These features are for more complex forms and custom elements, and most forms will not need them. Features that are more likely to change are on the [Experimental Features](experimental.md) page.

## Embedding a Form Into Another Form

You can embed form objects (made with `flow.make_gui`, see [Getting Started](getting-started.md)) inside others like this:

```lua
local gui = flow.widgets

local other_form = flow.make_gui(function(player, ctx)
    return gui.Label { label = "I am embedded" }
end)

local parent_form = flow.make_gui(function(player, ctx)
    return gui.VBox {
        gui.Label { label = "Hello world" },
        other_form:embed {
            -- A name for the embed, see below.
            name = "my_embed_name",
        },
    }
end)
```

![Screenshot](images/sbz/089_advanced_embedding-a-form-into-another-form.png)

!!! note "Older versions of flow"
    Current versions of flow ignore a `player` parameter in the table passed to `embed`. Versions from before 2025-06-17 need `player = player`, so add it if your mod has to work with them.

!!! warning "Embed names"
    Special characters (excluding `-` and `_`) are not allowed in embed names.

The `name` changes a lot about how the embedded form works:

| | With `name` | Without `name` |
| --- | --- | --- |
| `ctx` in the embedded form | Its own table, at `ctx.my_embed_name` in the parent's `ctx` | The same `ctx` as the parent |
| `ctx.form` in the embedded form | Reads and writes go to the parent's `ctx.form`, with the field names rewritten (the name of the embed is added to the start) | The same `ctx.form` as the parent |
| Field names, scrollbar names, [tooltip](tooltips.md) names, and [style selectors](styling.md#selectors-and-states) | Rewritten, so they cannot clash with the parent's | Not rewritten, so a name used in both forms is the same input |
| [`on_event`](common-aspects.md#events), [`on_quit`](#running-code-when-a-form-is-closed), and [`on_close_popover`](popovers.md) functions | Called with the embedded form's own `ctx` | Called with the shared `ctx` |
| [`on_key_enter`](experimental.md#handling-enter-keypresses-in-fields) functions | Called with the parent's `ctx`, not the embedded form's (a known limitation, see below) | Called with the shared `ctx` |

Events and redraws work through the parent. The embedded form's elements are part of the parent's form, so a callback that returns `true` redraws the whole parent form, and `update` and `update_where` (see [Updating Forms](updating-forms.md)) called on the embedded form object do nothing, because the form that is open belongs to the parent. Call them on the parent form object instead.

!!! warning "Known limitation"
    The `on_key_enter` function of a field in a form embedded with a `name` is called with the parent's `ctx`, unlike `on_event`, which gets the embedded form's own `ctx`. In that function `ctx.form.my_field` (see [Names and Values](common-aspects.md#names-and-values)) is `nil`, because the value is stored under the rewritten field name, and anything you store in `ctx` goes into the parent's `ctx`. To reach the embedded form's own `ctx` from there, go through the embed's entry in the parent's `ctx`, for example `ctx.my_embed_name.form.my_field`. Embeds without a `name` are not affected, because they share the parent's `ctx` anyway.

## Running Code When a Form Is Closed

[`gui.Container`](layout-elements.md#guicontainer), [`gui.HBox`](layout-elements.md#guihbox), [`gui.VBox`](layout-elements.md#guivbox), and [`gui.Stack`](layout-elements.md#guistack) elements support an `on_quit` callback which gets run when a player closes a form (for example by pressing Escape or clicking an exit button).

!!! note "Limitations of `on_quit`"
    This function is not called in some cases, such as when the player leaves without closing the form or when another form/formspec is shown.

    This function must not return anything, behaviour may get added to return values in the future.

```lua
local gui = flow.widgets

-- A second form that pops up once the first one is closed.
local closed_notice = flow.make_gui(function(player, ctx)
    return gui.VBox {
        gui.Label { label = "Form closed!" },
        gui.ButtonExit { label = "OK" },
    }
end)

local my_gui = flow.make_gui(function(player, ctx)
    return gui.VBox {
        on_quit = function(player, ctx)
            core.chat_send_player(player:get_player_name(), "Form closed!")

            -- Defer so the new form is not closed along with this one.
            core.after(0, function()
                closed_notice:show(player)
            end)
        end,

        gui.Label { label = "Press Escape or the button to close me." },
        gui.ButtonExit { label = "Close" },
    }
end)

my_gui:show(core.get_player_by_name("current_player"))
```

![Screenshot](images/sbz/090_advanced_running-code-when-a-form-is-closed.png)

If multiple `on_quit` callbacks are specified in different elements, they will all get called.

## Getting a Reference to the Current Player and Context

If you're making a custom element, it might be useful to get a reference to `ctx` and `player` (the arguments of the [build function](getting-started.md#the-build-function)) so you don't have to pass them in manually.

```lua
local function HelloWorld(def)
    local ctx, player = flow.get_context()
    return gui.Label {
        label = "Hello, " .. player:get_player_name() .. "!\n" ..
            "some_value=" .. ctx.some_value,
        style = def.style,
    }
end

local form = flow.make_gui(function(player, ctx)
    ctx.some_value = 123
    return HelloWorld { style = { font_size = "*2" } }
end)
```

![Screenshot](images/sbz/091_advanced_getting-a-reference-to-the-current-player-and-context.png)

!!! warning "Only call it in a build function"
    `flow.get_context()` will error when called outside a build function (as you should not normally do this).
