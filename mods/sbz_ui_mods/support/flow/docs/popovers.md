# Popovers (Highly Experimental)

!!! warning "Highly experimental"
    This API will likely have breaking changes in the future. Other experimental features are on the [Experimental Features](experimental.md) page.

Flow supports a highly experimental low-level API for defining popovers. Popovers appear over top of all other elements and are anchored to their parent.

This API is intended to be used for creating themed elements like dropdowns, or for a higher level popover API that adds styling and is easier to use.

You add a `popover` attribute to any container element (see [Terms Used in This Documentation](glossary.md)) to define a popover. Flow does not manage the lifecycle (opening/closing) of popovers, you must ensure that you do this yourself like in the example.

Two parameters go on the container that owns the popover:

- `popover`: the element to show over the container, or `nil` for no popover.
- `on_close_popover`: a function that flow calls with `(player, ctx)` when the player clicks anywhere outside the popover. Like an [`on_event`](common-aspects.md#events) function, it can return `true` to redraw the form. Flow only adds this click catcher while a popover is shown.

Here is the smallest useful popover: a button that opens a popover with one label, and `on_close_popover` to close it again. The popover is only given to the container while `ctx.show_popover` is set, and is `nil` otherwise (`cond and element or nil` is the usual Lua way to write that):

```lua
local gui = flow.widgets

local my_gui = flow.make_gui(function(player, ctx)
    return gui.VBox {
        -- Leave room around the button so the popover stays inside the form.
        padding = 3,

        gui.Stack {
            gui.Button {
                label = "Open popover",
                on_event = function(player, ctx)
                    ctx.show_popover = true
                    return true
                end,
            },

            popover = ctx.show_popover and gui.VBox {
                padding = 0.2,
                bgcolor = "#222e",
                gui.Label { label = "Hi there!" },
            } or nil,

            -- Called when the player clicks outside the popover.
            on_close_popover = function(player, ctx)
                ctx.show_popover = false
                return true
            end,
        },
    }
end)
```

![Screenshot](images/sbz/092_popovers_popovers-highly-experimental.png)

### Where the Popover Goes

`side` decides which edge of the container the popover is attached to: `"bottom"` (the default, also used for any other value), `"top"`, `"left"`, or `"right"`. The popover is then lined up along that edge with `align_h` for `"top"` and `"bottom"`, or `align_v` for `"left"` and `"right"` (the other one is ignored). The alignment is relative to the container, not to the form:

| Alignment | Result |
| --- | --- |
| `"start"` | The popover's left (or top) edge lines up with the container's. |
| `"end"` | The popover's right (or bottom) edge lines up with the container's. |
| `"center"` | The popover is centered on the container. |
| `"fill"`, or unset | The popover is stretched to the width (or height) of the container. |

The full example below puts `side` in a dropdown inside the popover, so that you can try every side. `side = ctx.form.side` is `nil` on the first draw, which means `"bottom"`, and the dropdown stores its choice in `ctx.form.side`. Elements inside a popover that are not named keys (such as the label and the dropdown) are its children, in the same table as the named keys.

The popover is drawn from the build function, so it can depend on `ctx`:

```lua
local gui = flow.widgets

local my_gui = flow.make_gui(function(player, ctx)
    return gui.VBox {
        padding = 3, -- Demo padding keeps the popup on-screen.
        gui.Label { label = "Popover demo:" },

        gui.Stack {
            gui.Button {
                label = "Open popover",
                on_event = function(player, ctx)
                    ctx.show_popover = true
                    return true
                end,
            },

            -- Set to nil to hide the popover.
            popover = ctx.show_popover and gui.VBox {
                padding = 0.2, -- Optional; flow provides no styling.
                bgcolor = "#222e",
                side = ctx.form.side, -- bottom by default; also top, left, right.
                -- Horizontal alignment for top/bottom; vertical for left/right.
                align_h = "fill",
                align_v = "center",

                gui.Label { label = "Hi there!" },
                gui.Dropdown {
                    name = "side",
                    items = { "bottom", "top", "left", "right" },
                },
            } or nil,

            -- Clicking outside the popover closes it.
            on_close_popover = function(player, ctx)
                ctx.show_popover = false
                return true
            end,
        },

        gui.Label { label = "After popover button" },
    }
end)
```

![Screenshot](images/sbz/093_popovers_where-the-popover-goes.png)

Show the form with `my_gui:show(player)` as usual.

`align_h` and `align_v` are among the [parameters shared by all elements](common-aspects.md#parameters-shared-by-all-elements).

!!! warning "Popover restrictions"
    - They must not extend outside the form, otherwise they'll only be partially visible (unless everything is styled with [`noclip = true`](styling.md#all-elements)). Flow does not attempt to detect this.
    - You can only define `popover` on container elements, like [`gui.Stack`](layout-elements.md#guistack), [`gui.HBox`](layout-elements.md#guihbox), and [`gui.VBox`](layout-elements.md#guivbox).
    - Only one popover is shown at a time.
    - Players can still use tab to interact with things behind the popover, despite being unable to use their mouse to do so.
    - You cannot show popovers inside of other popovers.
    - Popovers cannot be on the root element.
