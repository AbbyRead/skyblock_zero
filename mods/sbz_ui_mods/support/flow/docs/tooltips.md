# Tooltips

A tooltip is a small box of text that appears when the player hovers over an element.

Add a tooltip to an element with the `tooltip` field, which is one of the [parameters shared by all elements](common-aspects.md#parameters-shared-by-all-elements). Hover over the elements below to see them:

```lua
gui.VBox {
    gui.Button { label = "Hover over me", tooltip = "I am a button tooltip!" },
    gui.Label { label = "Hover over me too", tooltip = "Labels work as well." },
}
```

![Screenshot](images/sbz/074_tooltips_tooltips.png)

This works on elements without a `name` (see [Names and Values](common-aspects.md#names-and-values)) as well. In that case the tooltip covers the area of the element, and the tooltip of a named element that overlaps it takes priority.

!!! note "Overlapping tooltips"
    If the areas of two unnamed elements overlap and both have a tooltip (for example in a [`gui.Stack`](layout-elements.md#guistack), or a box with a tooltip that contains an element with its own), the one that comes first in the form wins. Flow puts each tooltip directly before its element, and Luanti shows the first area tooltip that contains the mouse pointer, so the tooltip of a box beats the tooltips of the elements inside it.

There is also a [`gui.Tooltip`](functional-elements.md#guitooltip) element which lets you change the background and text color of the tooltip. It refers to the element it belongs to with `gui_element_name`, which must be the `name` of that element, and it should come after that element. As with [`gui.Style`](functional-elements.md#guistyle), it is [invisible](common-aspects.md#invisible-elements) and won't affect [padding](padding.md).

Tooltips are rebuilt every time the form is drawn, so their text can change, see the [`gui.Tooltip` example](functional-elements.md#guitooltip).

!!! note "Formatted tooltips are not supported"
    Flow cannot make tooltips that show formatted text (`hypertip[]`, see [Hypertext Markup](hypertext.md)) or tooltips for an arbitrary area instead of an element, see [Unsupported Features](not-supported.md#missing-elements).
