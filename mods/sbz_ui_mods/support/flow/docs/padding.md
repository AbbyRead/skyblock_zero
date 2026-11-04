# Padding, Spacing, and Backgrounds

Most elements can have a `padding` value, which will add the specified amount of padding around the element, measured in [slot units](common-aspects.md#sizes). The "root" element of the form (the one returned by the [build function](getting-started.md#the-build-function)) has a default padding of 0.3, everything else has a default padding of 0.

!!! warning "`padding` is ignored on some elements"
    - [`gui.Flow`](layout-elements.md#guiflow), [`gui.ScrollableVBox`](layout-elements.md#guiscrollablevbox), and [`gui.PaginatedVBox`](layout-elements.md#guipaginatedvbox). To pad one, put it inside a [`gui.VBox`](layout-elements.md#guivbox) (or another layouting element) and set `padding` on that instead.
    - Elements inside a [`gui.Container`](layout-elements.md#guicontainer), which are placed at their `x` and `y` and are not padded, see [Manual Positioning](manual-positioning.md).
    - [Invisible elements](common-aspects.md#invisible-elements) such as `gui.Style`, which take up no space.

!!! warning "`gui.Padding` is deprecated"
    The [`gui.Padding`](layout-elements.md#guipadding-deprecated) element wraps a single element and pads it. Use the `padding` parameter instead.

[`gui.HBox`](layout-elements.md#guihbox) and [`gui.VBox`](layout-elements.md#guivbox) have a `spacing` field which specifies how much spacing there is between elements inside the box. Its default value is described in [`gui.VBox`](layout-elements.md#guivbox).

Box elements ([`gui.HBox`](layout-elements.md#guihbox) and [`gui.VBox`](layout-elements.md#guivbox)) can optionally have `bgimg` and `bgimg_middle` parameters that specify a background for the box. `bgimg` is the name of a texture, which is stretched to fill the box. If `bgimg_middle` is set as well, the texture is drawn as a [nine-slice](common-aspects.md#nine-slice-images) whose corners are `bgimg_middle` pixels big, so one small texture can make a background of any size. The background will be drawn behind any padding that the box has.

The examples below use `emittrium_block_bouncy.png` from Skyblock Zero, a 16x16 block texture with a 1-pixel border, so you can see how they are stretched.

Example with only `bgimg`. The whole texture is stretched, so the corners and border get stretched and blurry:

```lua
gui.VBox {
    -- Stretch the texture over the whole box
    bgimg = "emittrium_block_bouncy.png",

    gui.Button { label = "Button 1" },
    gui.Button { label = "Button 2" },
}
```

![Screenshot](images/sbz/022_padding_padding-spacing-and-backgrounds.png)

Example with `bgimg_middle` as well. The corners and edges keep their 16 pixel size, and only the middle is stretched:

```lua
gui.VBox {
    padding = 0.5,
    spacing = 0.1,

    -- Draw the texture as a nine-slice
    bgimg = "emittrium_block_bouncy.png",
    bgimg_middle = 2,

    gui.Button { label = "Button 1" },
    gui.Button { label = "Button 2" },
}
```

![Screenshot](images/sbz/023_padding_padding-spacing-and-backgrounds-2.png)

The padding around the VBox is 0.5 and the spacing between the buttons inside it is 0.1.

To draw a background behind other kinds of elements, see [`gui.Background`](functional-elements.md#guibackground) and [`gui.Background9`](functional-elements.md#guibackground9).
