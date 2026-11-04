# Hiding Elements

Elements inside boxes can have [`visible = false`](common-aspects.md#parameters-shared-by-all-elements) set to hide them from the player.

!!! note "Hidden elements keep their space"
    Elements hidden this way will still take up space like with `visibility: hidden;` in CSS. To remove the space as well, see [Alternatives](#alternatives).

## Example

Untick the checkbox to hide the middle button: it disappears, but the gap it leaves stays.

```lua
local form = flow.make_gui(function(player, ctx)
    return gui.VBox {
        gui.Checkbox { name = "show", label = "Show the middle button", selected = true },
        gui.Button { label = "First button" },
        gui.Button { label = "Middle button", visible = ctx.form.show ~= false },
        gui.Button { label = "Last button" },
    }
end)
```

![Screenshot](images/sbz/024_hiding-elements_example.png)

## Where It Works

- `visible = false` works on elements inside [`gui.HBox`](layout-elements.md#guihbox), [`gui.VBox`](layout-elements.md#guivbox), [`gui.Stack`](layout-elements.md#guistack), [`gui.ScrollableVBox`](layout-elements.md#guiscrollablevbox), and [`gui.PaginatedVBox`](layout-elements.md#guipaginatedvbox). In a `gui.Stack`, the hidden element still counts towards the size of the stack.
- It does nothing on elements placed directly inside a [`gui.Container`](layout-elements.md#guicontainer) or [`gui.ScrollContainer`](functional-elements.md#guiscrollcontainer) (the ones you position yourself with `x` and `y`): they are still drawn. See [Manual Positioning](manual-positioning.md).
- It does nothing on the root element of the form (see [Terms Used in This Documentation](glossary.md)), which is always shown.

## What Happens to Hidden Elements

Flow takes a hidden element out of the form after it has worked out the layout, and before it handles anything else. The player's client never receives it, so:

- A hidden button cannot be clicked or focused, and its [`on_event`](common-aspects.md#events) function is never called. The same goes for every other hidden element.
- Its [`style`](styling.md) and [`tooltip`](tooltips.md) are not sent either.
- A hidden input with a `name` is not registered, so flow does not set or update `ctx.form[name]` (see [Names and Values](common-aspects.md#names-and-values)) while it is hidden. A value that is already in `ctx.form` is kept and is applied again when the element is shown.

Type something in the field of this example, then untick the checkbox. The field disappears, but the label still shows what you typed, and the text is back in the field when you tick the checkbox again:

```lua
local form = flow.make_gui(function(player, ctx)
    return gui.VBox {
        gui.Checkbox { name = "show_note", label = "Show the note field", selected = true },
        gui.Field { name = "note", label = "Note", visible = ctx.form.show_note ~= false },
        gui.Label { label = "Stored note: " .. (ctx.form.note or "") },
    }
end)
```

![Screenshot](images/sbz/025_hiding-elements_what-happens-to-hidden-elements.png)

While the field is hidden, flow ignores a `note` value sent by the client, because the field is not registered, see [What Flow Checks](security.md#what-flow-checks).

## Alternatives

If you don't want hidden elements to take up any space, see the documentation for [`gui.Nil`](layout-elements.md#guinil). `gui.Nil` is an invisible element (a tooltip) that is hidden with `visible = false`, so it is skipped when the layout is worked out. See [Invisible Elements](common-aspects.md#invisible-elements) for the others. An invisible element that is itself given `visible = false` is removed from the form in the same way, it just never had a size.
