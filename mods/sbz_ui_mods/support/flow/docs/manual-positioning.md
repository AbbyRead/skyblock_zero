# Manual Positioning

## Dynamic Element Types

A `gui.Label{...}` call just returns a table with `type = "label"` added to it, so you can write `{type = "label", label = "Hello world!"}` instead of [`gui.Label{label="Hello world!"}`](functional-elements.md#guilabel). This is what you need inside [`gui.Container`](layout-elements.md#guicontainer) (see below), and it is also useful if you want to choose the element type from a variable. The `type` is the name of the `gui` function in lowercase with underscores between words, for example `"item_image_button"` for `gui.ItemImageButton`. The [element types table](styling.md#element-types) in Styling lists many of them.

HBoxes and VBoxes can be created this way as well (with `type = "hbox"` and `type = "vbox"`) and work anywhere [`gui.HBox`](layout-elements.md#guihbox) and [`gui.VBox`](layout-elements.md#guivbox) do. However, [`gui.ScrollableVBox`](layout-elements.md#guiscrollablevbox), [`gui.PaginatedVBox`](layout-elements.md#guipaginatedvbox), [`gui.Spacer`](layout-elements.md#guispacer), [`gui.Flow`](layout-elements.md#guiflow), and [`gui.Nil`](layout-elements.md#guinil) are functions that build other elements instead of element types, so they cannot be created with a `type` table. The flow mod does not recognize those type names, and showing the form fails with an `Unknown element` error.

An example of this is in [`example.lua`](https://gitlab.com/luk3yx/minetest-flow/-/blob/main/example.lua) in the flow repository.

## Manual Positioning of Elements

You can use [`gui.Container`](layout-elements.md#guicontainer) elements to contain manually positioned elements. Every element inside a container has an `x` and `y`, which is the distance of its top-left corner from the top-left corner of the container, in the same units as `w` and `h`. Containers can be nested, in which case the offsets add up. If you do not give a `w` and `h`, flow uses the smallest size that fits all the elements inside, see [Which Elements Take `w`, `h`, `min_w`, and `min_h`](common-aspects.md#which-elements-take-w-h-min_w-and-min_h). A [`gui.ScrollContainer`](functional-elements.md#guiscrollcontainer) also positions its elements by hand.

### Container Example

```lua
gui.VBox {
    gui.Label { label = "Automatically positioned" },

    -- The container is placed below the label by the VBox, and the
    -- elements inside it are placed at their own x and y.
    gui.Container {
        { type = "box", x = 0, y = 0, w = 1, h = 1, color = "red" },
        { type = "box", x = 0.3, y = 0.3, w = 1, h = 1, color = "green" },
        { type = "box", x = 0.6, y = 0.6, w = 1, h = 1, color = "blue" },
        { type = "label", x = 2, y = 1.1, label = "Manually positioned" }
    },
}
```

![Screenshot](images/sbz/026_manual-positioning_manual-positioning-of-elements_container-example.png)

### Container: `noclip` Example

Luanti cuts off elements that stick out of the form unless their `noclip` style is `true`. This example puts a button and a box outside a 2 by 2 area, which is why it needs `noclip`. The `gui.Stack` is only a reference area: it draws nothing, and gives the two containers a known size to be placed against. Setting both `w` and `h` on a `gui.Stack` is supported for this: flow does not lay out such a stack, so its children keep their own `x` and `y`. In every other case flow positions the children itself and overwrites their `x` and `y`, which is why a stack with only `w`, or with `min_w` and `min_h`, would lose the `x = -1` of the second container. See the [warning in Layout Elements](layout-elements.md).

```lua
gui.Stack {
    -- With both w and h set, flow does not position the stack's
    -- children, so each keeps its own x and y. Each child then needs its
    -- own x, y, w, and h. With only one of w and h set, flow positions
    -- the children and discards their x and y.
    w = 2, h = 2,
    padding = 0,

    gui.Container {
        -- A container with no size takes no room, so it only marks a
        -- point.
        w = 0, h = 0,
        x = 0, y = 0,

        -- This moves the container itself: its top-left corner goes to
        -- the middle of the stack (x = 1). It does not move or center
        -- the elements inside it.
        align_h = "center",

        -- Elements inside a container are placed by their top-left corner,
        -- relative to the container. The button is 1 by 1 and ends up at
        -- x = 1, y = -1: directly above the right half of the stack.
        {
            type = "button", padding = 0,
            x = 0, y = -1, w = 1, h = 1,
            label = "☺",
            style = {
                noclip = true,
                font_size = "*3",
            },
        },
    },

    -- These x-offsets cancel each other out.
    gui.Container {
        w = 0, h = 0,
        x = -1, y = 0,

        -- "start" leaves the container where it is. Alignment applies to
        -- the container, never to the elements inside it.
        align_h = "start",

        -- The container is at x = -1 and the box is 1 to the right of it,
        -- so the box ends up at x = 0, y = -2: above the left edge of the
        -- stack.
        {
            type = "box", x = 1, y = -2, w = 1, h = 1,
            color = "green", style = { noclip = true },
        },
    },
}
```

![Screenshot](images/sbz/027_manual-positioning_manual-positioning-of-elements_container-noclip-example.png)

!!! note "`noclip` is set per element"
    `noclip` is a [style](styling.md#all-elements) of each element, and the `style` of an element only applies to that element, so set it on every element that sticks out, as both of the elements above do.

A container can also go inside a `gui.Stack`, see [`gui.Stack`](layout-elements.md#guistack).

!!! warning "Do not put layout elements inside `gui.Container`"
    Do not put layout elements (like [`gui.VBox`](layout-elements.md#guivbox), [`gui.HBox`](layout-elements.md#guihbox), and [`gui.Stack`](layout-elements.md#guistack)) inside `gui.Container`, whether you write them with `gui.VBox` or with `type = "vbox"`. A container never lays out its children, it only places them at their `x` and `y`.

If you need a box inside a container anyway, this table shows what happens:

| Container has `w` and `h` | Box has `w` and `h` | Result |
| --- | --- | --- |
| No | No | Works: flow lays out the box. `padding`, `align_h`, and `align_v` on the box are not applied. |
| No | Yes | Broken: the box's children get no positions. |
| Yes | No | Broken: flow stops with an error. |
| Yes | Yes | Broken: the box's children get no positions. |

This does not stop you from using a `gui.Container` inside a layouting element, as in the example above. To get the same effect inside a container, put the elements at exact `x` and `y` positions yourself.
