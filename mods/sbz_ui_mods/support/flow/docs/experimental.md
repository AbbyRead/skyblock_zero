# Experimental Features

!!! warning "Subject to change"
    These features might be broken in the future.

[Popovers](popovers.md) are also experimental, and have their own page. Other less common features are on the [Advanced Features](advanced.md) page.

## `no_prepend`

Games and mods can add extra content to the start of every form shown to a player with `player:set_formspec_prepend()`, for example to give all forms the same background or style. This is called a "prepend", and it can be why a form has a background or style you did not expect.

You can set `no_prepend = true` on the "root" element (see [Terms Used in This Documentation](glossary.md)) to stop prepends from being applied to a form.

To see what `no_prepend` does, this example gives the player a prepend that makes every button red. Tick the checkbox and the red disappears:

```lua
local gui = flow.widgets
local player = core.get_player_by_name("current_player")

-- Make every button red, like a game's prepend could.
player:set_formspec_prepend("style_type[button;bgcolor=red]")

local form = flow.make_gui(function(player, ctx)
    return gui.VBox {
        -- Ignore the prepend while the box is ticked.
        no_prepend = ctx.form.skip or false,

        gui.Checkbox { name = "skip", label = "Set no_prepend" },
        gui.Button { label = "Am I red?" },
    }
end)

form:show(player)
```

![Screenshot](images/sbz/083_experimental_no-prepend.png)

## `bgcolor`

You can set `bgcolor = "#123"`, `fbgcolor = "#123"`, and `bg_fullscreen = true` on the root element to set background colors:

- `bgcolor`: The color of the background of the form itself.
- `fbgcolor`: The color of the fullscreen background, which covers the whole screen behind the form.
- `bg_fullscreen`: Which of the two colors to draw, see the table below.

The value of `bg_fullscreen` decides what is drawn. `true` can look backwards: it does not add the fullscreen background to the form's own one, it switches to the fullscreen one.

| `bg_fullscreen`        | `bgcolor` (the form) | `fbgcolor` (the screen) |
| ---------------------- | -------------------- | ----------------------- |
| `false` (the default)  | drawn                | not drawn               |
| `true`                 | not drawn            | drawn                   |
| `"both"`               | drawn                | drawn                   |
| `"neither"`            | not drawn            | not drawn               |

Flow passes these three values straight to Luanti's `bgcolor[]` formspec element, so Luanti decides what is drawn. This also means that `fbgcolor` is not drawn unless you set `bg_fullscreen` to `true` or `"both"`.

Colors that you leave out are not changed. See [Common Aspects](common-aspects.md#colors) for how colors are written.

```lua
gui.VBox {
    -- Draw a blue form on a dimmed screen
    bgcolor = "#336699",
    fbgcolor = "#00000080",
    bg_fullscreen = "both",
    gui.Label { label = "Hello world!" },
}
```

![Screenshot](images/sbz/084_experimental_bgcolor.png)

## Window Position

These values allow the position of the displayed form to be moved around and adjust how it is scaled. You will likely need them for most HUDs, which are described in [Using a Form as a HUD](huds.md).

Example:

```lua
local my_gui = flow.make_gui(function(player, ctx)
    return gui.VBox {
        -- The point on the screen where the form is placed, and the point
        -- on the form that goes there. 0 is top/left, 1 is bottom/right,
        -- and the default is {x = 0.5, y = 0.5} (center). You usually want
        -- both to be the same. This is the bottom-right corner.
        window_position = { x = 1, y = 1 },
        window_anchor = { x = 1, y = 1 },

        -- Minimum space around the form as a fraction of the screen (here
        -- 10% left/right and 20% top/bottom). Too-big forms are scaled
        -- down, and negative values let the form go off the edge.
        -- Default for forms: {x = 0.05, y = 0.05}. HUDs default to a
        -- hardcoded pixel size.
        window_padding = { x = 0.1, y = 0.2 },

        gui.Label { label = "Hello world" },
    }
end)
```

![Screenshot](images/sbz/085_experimental_window-position.png)

## Rendering to a Formspec

!!! warning "Use only when necessary"
    This API should only be used when necessary and may have breaking changes in the future.

Luanti describes menus with *formspec* strings (see [Terms Used in This Documentation](glossary.md)), which flow normally generates and shows for you. Some APIs in other mods, such as sfinv (see [Using a Form as an Inventory](inventory.md)), expect formspec strings instead. You can use this API to embed flow forms inside them. To use flow with these mods, you can call `form:render_to_formspec_string(player, ctx, standalone)`.

- A complete formspec starts with a `formspec_version[]` element (the version of the formspec language it uses) and a `size[]` element (the size of the form). By default these aren't included in the returned formspec, and are returned in a third value instead: a table `info` with `w` and `h` (the size of the form, in the units described in [Sizes](common-aspects.md#sizes)) and `formspec_version` (the version number). Set `standalone` to include them in the returned formspec string. The third return value will not be returned (it is `nil`).
- Returns `formspec, process_event[, info]`, see the two forms below. `info.formspec_version` is always 7, whatever the player's client supports. Pass the same `ctx` again when you redraw so the form keeps its values.
- Call `process_event(fields)` with the `fields` table that Luanti passes to `core.register_on_player_receive_fields` callbacks. It returns `true` if the formspec should be redrawn, where `render_to_formspec_string` should be called and the new `process_event` should be used in the future. It returns `true` when an `on_event` or `on_key_enter` function returned `true`, or when the player changed a value that the build function read from `ctx.form`. This is also the case when `fields.quit` is set (for example when the player clicks a [`gui.ButtonExit`](functional-elements.md#guibuttonexit) whose [`on_event`](common-aspects.md#events) returns `true`), because flow does not look at `fields.quit` itself. The form is closing then, so callers normally skip the redraw, as the example below does.

The two call forms side by side:

```lua
-- Embeddable: size and version come back as a third value.
local fs, process_event, info =
    form:render_to_formspec_string(player, ctx)
-- info.w, info.h and info.formspec_version (always 7) are set.

-- Standalone: fs starts with formspec_version[] and size[], and there is
-- no third value.
local fs, process_event =
    form:render_to_formspec_string(player, ctx, true)
```

Here is a complete example. It wraps a flow form in a formspec of its own and shows it with `core.show_formspec`. The label above the form belongs to the outer formspec, and the counter keeps working because `process_event` handles the button click:

```lua
local gui = flow.widgets

local form = flow.make_gui(function(player, ctx)
    return gui.VBox {
        gui.Label { label = "I am a flow form inside a formspec!" },
        gui.Label { label = "Clicks: " .. (ctx.clicks or 0) },
        gui.Button {
            label = "Click me",
            on_event = function(player, ctx)
                ctx.clicks = (ctx.clicks or 0) + 1
                return true
            end,
        },
    }
end)

local FORMNAME = "mymod:outer"
local contexts = {}
local handlers = {}

local function show(player)
    local name = player:get_player_name()
    contexts[name] = contexts[name] or {}

    -- Pass the same ctx every time so values survive redraws.
    local fs, process_event, info =
        form:render_to_formspec_string(player, contexts[name])
    handlers[name] = process_event

    -- Put the generated elements inside a formspec of our own.
    core.show_formspec(name, FORMNAME, table.concat({
        ("formspec_version[%d]"):format(info.formspec_version),
        ("size[%f,%f]"):format(info.w + 2, info.h + 3),
        "label[1,0.7;This label belongs to the outer formspec]",
        "container[1,1.5]", fs, "container_end[]",
    }))
end

core.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= FORMNAME then return end

    -- Redraw when flow asks for it.
    local process_event = handlers[player:get_player_name()]
    if process_event and process_event(fields) and not fields.quit then
        show(player)
    end
end)

show(core.get_player_by_name("current_player"))
```

![Screenshot](images/sbz/087_experimental_rendering-to-a-formspec-2.png)

!!! warning "Not for node meta formspecs"
    Do not use this API with node meta formspecs (formspecs that are stored in the metadata of a node), it can and will break!

## Handling Enter Keypresses in Fields

Several options deal with the Enter key:

- `on_key_enter` is called when the player presses Enter in a [`gui.Field`](functional-elements.md#guifield) or [`gui.Pwdfield`](functional-elements.md#guipwdfield).
- [`on_event`](common-aspects.md#events) on the same field is called whenever the client submits the field, which includes Enter but is not limited to it. Be careful not to use it by mistake.
- `close_on_enter` makes Enter close the form (`gui.Field` only). It is the same as [`gui.FieldCloseOnEnter`](functional-elements.md#guifieldcloseonenter). Without an `on_key_enter` callback flow logs a warning, because closing is the only thing Enter would do.
- `enter_after_edit` makes Android's "Done" button count as Enter (experimental). It is the same as [`gui.FieldEnterAfterEdit`](functional-elements.md#guifieldenterafteredit).

!!! warning "This API may be replaced"
    Also provide another way to trigger the action, such as a button, in case this API is replaced.

[`gui.Field`](functional-elements.md#guifield) and [`gui.Pwdfield`](functional-elements.md#guipwdfield) support an `on_key_enter` callback that gets called if enter is pressed:

```lua
local form = flow.make_gui(function(player, ctx)
    return gui.VBox {
        gui.Field {
            label = "Press enter!",
            name = "field",
            on_key_enter = function(player, ctx)
                core.chat_send_player(player:get_player_name(),
                    "Field value: " .. dump(ctx.form.field))

                -- Show the result in the form as well.
                ctx.enters = (ctx.enters or 0) + 1
                ctx.last_value = ctx.form.field
                return true
            end,

            -- Pressing enter does not close the form by default. You can
            -- specify close_on_enter to close it when enter is pressed.
            -- This only applies to gui.Field.
            close_on_enter = ctx.form.close or false,
        },
        gui.Checkbox { name = "close", label = "Close the form on enter" },
        gui.Label {
            label = ("Enter pressed %d times, last value: %s"):format(
                ctx.enters or 0, dump(ctx.last_value)),
        },
    }
end)
```

![Screenshot](images/sbz/088_experimental_handling-enter-keypresses-in-fields.png)

Press enter and the label counts the key presses. If you tick the checkbox first, enter closes the form as well.
