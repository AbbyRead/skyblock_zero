# Layout Elements

You should do `local gui = flow.widgets` in your code to improve readability. All examples will assume that this line exists. A form is built from these elements, see [Getting Started](getting-started.md).

These elements control how other elements are arranged. Most of them draw nothing themselves: they place the elements inside them, work out how big everything is, and share out any spare space. Elements that draw something or accept input (labels, buttons, fields, ...) are described in [Functional Elements](functional-elements.md). To place elements at exact coordinates instead, see [Manual Positioning](manual-positioning.md).

!!! warning "Do not use `w` and `h` on boxes and stacks"
    Do not use `w` and `h` to size `gui.VBox`, `gui.HBox`, or `gui.Stack`, use `min_w` and `min_h` instead: these elements always work out their size from their contents. The one exception is manual positioning with a `gui.Stack`: if you set both `w` and `h`, flow does not position its children, so each child keeps its own `x` and `y` and needs its own `w` and `h` (see the [`noclip` example](manual-positioning.md#container-noclip-example)). Setting only one of them makes flow overwrite the children's `x` and `y`. See [Common Aspects](common-aspects.md#which-elements-take-w-h-min_w-and-min_h) for which elements take `w` and `h`.

## `gui.VBox`

A vertical box, similar to a VBox in GTK. Elements inside a VBox are stacked vertically.

```lua
gui.VBox {
    gui.Label { label = "I am a label!" },

    -- Positioned underneath the first one.
    gui.Label { label = "I am a second label!" },
}
```

![Screenshot](images/sbz/011_layout-elements_gui-vbox.png)

Elements inside boxes have a spacing of 0.2 between them. Add `spacing = <number>` to change it (`gui.HBox` and `gui.Flow` work the same way). Spacing is the gap between elements, while [padding](padding.md) is the space around one element.

## `gui.HBox`

Like `gui.VBox` but stacks elements horizontally instead.

```lua
gui.HBox {
    gui.Label { label = "I am a label!" },

    -- Positioned to the right of the first one.
    gui.Label { label = "I am a second label!" },

    -- You can nest HBox and VBox elements
    gui.VBox {
        gui.Image { w = 1, h = 1, texture_name = "smartshop_border.png", align_h = "center" },
        gui.Label { label = "Border", expand = true, align_h = "center" },
    }
}
```

![Screenshot](images/sbz/012_layout-elements_gui-hbox.png)

## `gui.ScrollableVBox`

Similar to `gui.VBox`, but shows its contents in an area of a fixed size that the player can scroll, and automatically adds a scrollbar next to it. Anything outside the area is hidden until it is scrolled into view. The area is `w` by `h`, both are optional: the width defaults to the width of the contents and the height defaults to the height of the contents, up to a maximum of 5.

!!! note "Old clients"
    On clients too old to support scrolling areas (before Luanti 5.4), flow shows one page of the contents at a time instead, with `<` and `>` buttons to change page. See [`gui.PaginatedVBox`](#guipaginatedvbox).

To change how the scrollbar looks, set `custom_scrollbar` to a table of parameters for [`gui.Scrollbar`](functional-elements.md#guiscrollbar), for example `custom_scrollbar = {w = 0.8}` to make it wider.

```lua
gui.ScrollableVBox {
    -- Required. It keeps flow from mixing up scrollbar states if
    -- elements are removed or reordered.
    name = "vbox1",

    -- Optional, defaults to min(height_of_content, 5). This is shorter
    -- than the contents, so a scrollbar is added.
    h = 2,

    gui.Label { label = "I am a label!" },
    gui.Label { label = "I am a second label!" },

    -- The rest is hidden until the player scrolls down.
    gui.Label { label = "I am a third label!" },
    gui.Label { label = "I am a fourth label!" },
}
```

![Screenshot](images/sbz/013_layout-elements_gui-scrollablevbox.png)

## `gui.Spacer`

A "flexible space" element that expands by default. A spacer only fills spare room, so this box has a `min_w` and a background color to show how much there is:

```lua
gui.HBox {
    min_w = 12,
    bgcolor = "#335577", -- Only here to show the edges of the box.

    -- On the left-hand side
    gui.Button { label = "Cancel" },
    gui.Button { label = "< Back" },

    gui.Spacer {},

    -- On the right-hand side
    gui.Button { label = "Next >" },
    gui.Button { label = "Confirm" },
}
```

![Screenshot](images/sbz/014_layout-elements_gui-spacer.png)

!!! tip "Prefer `expand` when it works"
    Prefer `expand = true` with `align_h` or `align_v` when that gives the same result, see [Parameters Shared by All Elements](common-aspects.md#parameters-shared-by-all-elements).

Spacers are implemented as hidden containers, so a few things behave differently from other elements:

- A spacer counts as an element when flow adds the `spacing` between the elements of a box. Each spacer therefore adds a gap on each side of it, which is taken out of the spare room it fills. If the box has no spare room, the spacer has no width but the gaps are still there.
- A spacer cannot have child elements and flow raises an error if you give it any.
- Several spacers (or other elements with `expand = true`) in the same box share the spare space equally.

For a spacer, `"auto"` alignment means "fill" (see [Automatic Alignment](common-aspects.md#automatic-alignment)).

You can get the same layout without a spacer: the `expand = true` button takes the spare space and `align_h = "left"` keeps it at its normal width.

```lua
gui.HBox {
    min_w = 12,
    bgcolor = "#335577",

    gui.Button { label = "Cancel" },
    gui.Button { label = "< Back", expand = true, align_h = "left" },
    gui.Button { label = "Next >" },
    gui.Button { label = "Confirm" },
}
```

![Screenshot](images/sbz/015_layout-elements_gui-spacer-2.png)

!!! warning "Do not use spacers to center elements"
    It creates unnecessary boxes, and labels may end up slightly off-center, because label widths depend on screen size and DPI and this code does not trigger the centering hack. The centering hack is what flow does when `align_h` or `expand` centers or stretches a label: it draws the label as a background-less button as wide as the whole area, so the client centers the text itself.

```lua
-- This is bad!
gui.HBox {
    min_w = 12,
    bgcolor = "#335577",

    gui.Spacer {},
    gui.Label { label = "I am not properly centered!" },
    gui.Spacer {},
}
```

![Screenshot](images/sbz/016_layout-elements_gui-spacer-3.png)

Do this instead:

```lua
gui.VBox {
    min_w = 12,
    bgcolor = "#335577",

    gui.Label { label = "I am centered!", align_h = "center" },
}
```

![Screenshot](images/sbz/017_layout-elements_gui-spacer-4.png)

## `gui.Nil`

A tool for ternary-ish conditional elements. Unlike `visible = false` (see [Hiding Elements](hiding-elements.md)), which keeps its space, a `gui.Nil` takes up none. Untick the checkbox to remove the box: the last label moves up.

```lua
local form = flow.make_gui(function(player, ctx)
    return gui.VBox {
        gui.Checkbox { name = "show_box", label = "Show the box", selected = true },
        gui.Label { label = "The box below is only present if the box is ticked:" },
        ctx.form.show_box ~= false and gui.Box { w = 1, h = 1, color = "#FF0000" }
            or gui.Nil {},
        gui.Label { label = "I move up when the box disappears." },
    }
end)
```

![Screenshot](images/sbz/018_layout-elements_gui-nil.png)

!!! note "Use sparingly"
    Flow still has to process each `Nil` to remove it.

## `gui.Container`

A group of elements that you position yourself with `x` and `y` instead of letting flow lay them out. See [Manual Positioning](manual-positioning.md).

### Example

```lua
gui.Container {
    w = 6, h = 2, -- Optional
    { type = "box", x = 0, y = 0, w = 1, h = 1, color = "red" },
    { type = "label", x = 1, y = 1.5, label = "Hello world!" },
}
```

![Screenshot](images/sbz/019_layout-elements_gui-container_example.png)

## `gui.Stack`

This container element places its children on top of each other. All child elements are expanded in both directions.

!!! note
    Some elements (such as centered labels) won't pass clicks through to the element below them.

### Example

```lua
gui.Stack {
    min_w = 10,
    gui.Button { label = "Hello world!" },

    -- A pencil icon, drawn on top of the button.
    gui.Image { w = 1, h = 1, texture_name = "pencil.png", padding = 0.2, align_h = "left" },
}
```

![Screenshot](images/sbz/020_layout-elements_gui-stack_example.png)

## `gui.PaginatedVBox`

Like `gui.ScrollableVBox`, but splits the contents into pages instead of scrolling. Only one page is shown at a time, with a `<` button, a "Page 1 of 3" label, and a `>` button underneath to change page. It needs a unique `name`, and `w` and `h` work the same way as for `gui.ScrollableVBox`. Elements are never cut in half: an element that does not fit on a page starts the next one.

[`gui.ScrollableVBox`](#guiscrollablevbox) uses this automatically on clients that cannot scroll.

## `gui.Flow`

A container with a fixed width that wraps its children onto new rows when they do not fit. You must give it a `w`, and it does not support `h`, `min_w`, or [`padding`](padding.md). See [Which Elements Take `w`, `h`, `min_w`, and `min_h`](common-aspects.md#which-elements-take-w-h-min_w-and-min_h). Use `spacing` to change the gap between elements.

This is similar to GTK's `FlowBox`, but with a lot fewer features.

The width also has to leave room for the spacing between elements. `spacing` has the same default as for [`gui.VBox`](#guivbox) (0.2, see also [Padding](padding.md)). Flow needs `w` to be at least `1 + 0.2 + 1 + 0.2 + 1` (3.4) to fit three 1-wide elements on one row, and at least 4.6 to fit four, so `3 * (1 + 0.2)` (3.6) is a safe width for three.

```lua
gui.Flow {
    -- Fits 3 items, including the default spacing
    w = 3 * (1 + 0.2),

    -- Five colored squares: three on the first row, two on the second.
    gui.Box { w = 1, h = 1, color = "#E74C3C" },
    gui.Box { w = 1, h = 1, color = "#E67E22" },
    gui.Box { w = 1, h = 1, color = "#F1C40F" },
    gui.Box { w = 1, h = 1, color = "#2ECC71" },
    gui.Box { w = 1, h = 1, color = "#3498DB" },
}
```

![Screenshot](images/sbz/021_layout-elements_gui-flow.png)

## `gui.Padding` (Deprecated)

Wraps a single element to add padding around it.

!!! warning "Deprecated"
    This element logs a warning. Use the `padding` parameter of the element itself instead, see [Padding](padding.md).
