# Common Aspects

All flow elements (widgets) draw something, change size/position of other elements, or accept input. Every element is a function in `flow.widgets` that takes a table of parameters. For example:

```lua
local gui = flow.widgets

gui.Label { label = "Hello world!" }
```

![Screenshot](images/sbz/028_common-aspects_common-aspects.png)

## Sizes

Sizes are measured in inventory slots: `1` is the width and height of one item slot. There is no hidden padding or spacing, so two boxes that are `1` wide and placed next to each other with `spacing = 0` touch. You never give an element a position, boxes place their children and flow works out the total size of the form.

Elements that show text, such as labels, buttons, and fields, are sized to fit their text unless you give them a `w` and `h`. Elements that show something without a natural size, such as images, boxes, models, and tables, need an explicit `w` and `h` (their parameter lists below do not say `-- Optional`). Flow can only estimate the width of text because the real width depends on the player's font, screen size, and scaling settings, so avoid layouts that rely on exact text widths (see the note on label sizes in the [introduction](introduction.md#features)).

### Which Elements Take `w`, `h`, `min_w`, and `min_h`

Elements that size themselves are the ones flow can work out a size for: from their text (labels, buttons, fields, dropdowns, text lists), or from the elements inside them (containers and boxes). For these, `w` and `h` are optional, and `min_w` and `min_h` set a lower limit on the size flow works out. `min_w` and `min_h` only apply to a dimension that flow works out itself: if you set both `w` and `h`, both minimums are ignored, and if you set only `w`, `min_w` is ignored and `min_h` still applies. Elements that cannot size themselves ignore `min_w` and `min_h`.

| Element | `w` and `h` | `min_w` and `min_h` |
| --- | --- | --- |
| [`gui.Label`](functional-elements.md#guilabel) | Optional | Yes |
| [`gui.Vertlabel`](functional-elements.md#guivertlabel), [`gui.Checkbox`](functional-elements.md#guicheckbox) | Not supported, always sized automatically | Yes |
| [`gui.Button`](functional-elements.md#guibutton), [`gui.ButtonExit`](functional-elements.md#guibuttonexit), [`gui.ButtonURL`](functional-elements.md#guibuttonurl) | Optional | Yes |
| [`gui.ImageButton`](functional-elements.md#guiimagebutton), [`gui.ImageButtonExit`](functional-elements.md#guiimagebuttonexit), [`gui.ItemImageButton`](functional-elements.md#guiitemimagebutton) | Optional, the size is worked out from the label like a button (at least 1.6 by 0.8), so you usually want to set them | Yes |
| [`gui.ButtonUrlExit`](functional-elements.md#guibuttonurlexit) | Required, it has no automatic size (see the note below the table) | No |
| [`gui.Field`](functional-elements.md#guifield), [`gui.Pwdfield`](functional-elements.md#guipwdfield), [`gui.Textarea`](functional-elements.md#guitextarea), [`gui.Dropdown`](functional-elements.md#guidropdown), [`gui.Textlist`](functional-elements.md#guitextlist) | Optional | Yes |
| [`gui.Container`](layout-elements.md#guicontainer), [`gui.ScrollContainer`](functional-elements.md#guiscrollcontainer) | Optional, the size is worked out from the elements inside | Yes |
| [`gui.HBox`](layout-elements.md#guihbox), [`gui.VBox`](layout-elements.md#guivbox), [`gui.Stack`](layout-elements.md#guistack) | Not supported, use `min_w` and `min_h`. The exception is a `gui.Stack` with both set, for manual positioning, see the [warning in Layout Elements](layout-elements.md) | Yes |
| [`gui.ScrollableVBox`](layout-elements.md#guiscrollablevbox), [`gui.PaginatedVBox`](layout-elements.md#guipaginatedvbox) | Optional | Not checked |
| [`gui.Spacer`](layout-elements.md#guispacer) | Optional | Not checked |
| [`gui.Flow`](layout-elements.md#guiflow) | `w` required, `h` not supported | No |
| [`gui.Image`](functional-elements.md#guiimage), [`gui.AnimatedImage`](functional-elements.md#guianimatedimage), [`gui.ItemImage`](functional-elements.md#guiitemimage), [`gui.Model`](functional-elements.md#guimodel) | Required | No |
| [`gui.Box`](functional-elements.md#guibox), [`gui.Table`](functional-elements.md#guitable), [`gui.Hypertext`](functional-elements.md#guihypertext), [`gui.Scrollbar`](functional-elements.md#guiscrollbar), [`gui.Tabheader`](functional-elements.md#guitabheader) | Required | No |
| [`gui.List`](functional-elements.md#guilist) | Required, in slots rather than in size units | No |
| [`gui.Background`](functional-elements.md#guibackground), [`gui.Background9`](functional-elements.md#guibackground9) | Required, unless `auto_clip` is `true` | No |

!!! warning "A missing size breaks the form"
    An element without a size that needs one is written to the form with an empty size, which Luanti rejects, so you will see it as a broken form rather than an error message.

`gui.ButtonUrlExit` has no automatic size, unlike `gui.ButtonURL`, so its `w` and `h` are required, see [`gui.ButtonUrlExit`](functional-elements.md#guibuttonurlexit).


## Names and Values

Many elements take a `name`. Input elements (fields, checkboxes, dropdowns, lists of text, tables, ...) with a `name` have their current value stored in `ctx.form[name]` and flow remembers it when the form is redrawn:

| Element | Value in `ctx.form[name]` |
| --- | --- |
| [`gui.Field`](functional-elements.md#guifield), [`gui.Pwdfield`](functional-elements.md#guipwdfield), [`gui.Textarea`](functional-elements.md#guitextarea) | Text (string) |
| [`gui.Checkbox`](functional-elements.md#guicheckbox) | `true` or `false` |
| [`gui.Dropdown`](functional-elements.md#guidropdown) | Text of the selected item, or its number if `index_event = true` |
| [`gui.Textlist`](functional-elements.md#guitextlist), [`gui.Table`](functional-elements.md#guitable) | Number of the selected row (first row is `1`) |
| [`gui.Tabheader`](functional-elements.md#guitabheader) | Number of the selected tab (first tab is `1`) |
| [`gui.Scrollbar`](functional-elements.md#guiscrollbar) | Position of the slider (number) |
| [`gui.Hypertext`](functional-elements.md#guihypertext) | `"action:"` and the name of the last clicked `<action>` link |

Until the player changes something, the value is the element's initial value (`default`, `selected`, `selected_idx`, `value`, `current_tab`). If you did not give one, it is `""` for text, `false` for checkboxes, `1` for tables, text lists, and dropdowns with `index_event = true`, the text of the first item for other dropdowns, and `0` for scrollbars. `gui.Hypertext` has no starting value, and neither has `gui.Tabheader` without a `current_tab`, so `ctx.form[name]` is `nil` until the player clicks a link or a tab.

!!! note "Text fields can be out of date"
    Text fields only send their text to the server when the player presses a button or Enter, so `ctx.form` can be out of date until then.

If your build function reads `ctx.form.some_name`, flow redraws the form automatically whenever the player changes that value (unless the element has its own `on_event`), see [Redrawing When a Value Changes](updating-forms.md#redrawing-when-a-value-changes). Buttons do not store a value. See [Security](security.md#what-flow-checks) for how flow checks the values that clients send.

## Events

Elements that the player can use accept an `on_event` function, which is called with the player and `ctx`. Return `true` from it to redraw the form, see [Ways to Redraw a Form](updating-forms.md#ways-to-redraw-a-form). A `name` is optional if you use `on_event`, flow makes one up.

Flow has four callbacks. All of them are called with the player and `ctx`:

| Callback | Put it on | Called when | Return `true` |
| --- | --- | --- | --- |
| `on_event` | Any element the player can use | The client sends the element's name: a button when it is clicked, an input when the player changes it. A text field is sent with every submission, so its `on_event` is called whenever the player presses any button or Enter. | Redraws the form. |
| `on_key_enter`, see [Handling Enter Keypresses in Fields](experimental.md#handling-enter-keypresses-in-fields) | `gui.Field`, `gui.Pwdfield` | The player presses Enter in the field. The `on_event` of the same field is called as well. | Redraws the form. |
| `on_quit`, see [Running Code When a Form Is Closed](advanced.md#running-code-when-a-form-is-closed) | `gui.Container`, `gui.HBox`, `gui.VBox`, `gui.Stack` | The client closes the form. | Return nothing. |
| `on_close_popover`, see [Popovers](popovers.md) | The container that has a `popover` | The player clicks outside the popover. | Redraws the form. |

Only one button callback runs for each submission, and it runs after all other callbacks, see [Security](security.md). This includes `on_close_popover`, which flow handles as a button. `on_event` on a text field is easy to mix up with `on_key_enter`: `on_event` is called on any submission, `on_key_enter` only when Enter is pressed.

## Colors

Colors are strings. `"#RGB"` and `"#RRGGBB"` are fully opaque, while `"#RGBA"` and `"#RRGGBBAA"` end with an alpha value, where `00` is fully transparent and `FF` is fully opaque. Color names also work (all the names from CSS, such as `"red"` and `"darkgreen"`), and you can add an alpha value after a `#` to a color name. The alpha value is one or two hexadecimal digits, so `"darkgreen#08"` is dark green with an alpha of `08` (hex, about 3% opaque) and `"darkgreen#80"` is about half transparent.

!!! warning "Box colors are semitransparent"
    [`gui.Box`](functional-elements.md#guibox), and the `bgcolor` of containers (which flow draws with a box), are the exception to the opaque rule: a `"#RGB"` or `"#RRGGBB"` color there is drawn semitransparent. Color names are not affected.

Most text can also be coloured by putting color escape sequences in it, such as the ones made by `core.colorize()`. [Dropdown](functional-elements.md#guidropdown) items and [tab](functional-elements.md#guitabheader) captions are an exception, they cannot be coloured. Colors are used by many [style properties](styling.md#property-reference) such as `bgcolor` and `textcolor`.

## Textures and Items

A texture name is the file name of an image from the `textures` folder of any loaded mod, such as `"smartshop_border.png"`. It is used by elements such as [`gui.Image`](functional-elements.md#guiimage) and [`gui.ImageButton`](functional-elements.md#guiimagebutton). An item name is the registered name of an item or node, such as `"unifieddyes:colorium"`. It is used by [`gui.ItemImage`](functional-elements.md#guiitemimage) and [`gui.ItemImageButton`](functional-elements.md#guiitemimagebutton).

## Invisible Elements

Some elements draw nothing and take up no space in a `gui.HBox`, `gui.VBox`, or `gui.Stack`. They change how a nearby element looks or behaves, and where you put them matters:

| Element | Where it goes | What it affects |
| --- | --- | --- |
| [`gui.Style`](functional-elements.md#guistyle) | Before | The element with that `name` |
| [`gui.StyleType`](functional-elements.md#guistyletype) | Before | Every element of that type after it |
| [`gui.SetFocus`](functional-elements.md#guisetfocus) | Before | The element with that `name` |
| [`gui.Listcolors`](functional-elements.md#guilistcolors) | Before | The `gui.List` elements after it |
| [`gui.TableColumns`](functional-elements.md#guitablecolumns) | Before | The `gui.Table` after it |
| [`gui.TableOptions`](functional-elements.md#guitableoptions) | Before | The `gui.Table` after it |
| [`gui.ScrollbarOptions`](functional-elements.md#guiscrollbaroptions) | Before | The `gui.Scrollbar` elements after it |
| [`gui.Tooltip`](functional-elements.md#guitooltip) | After | The element with the `name` in `gui_element_name` |
| [`gui.Listring`](functional-elements.md#guilistring) | After | The `gui.List` elements it names, or the last two lists before it if it has no parameters |

The `style` and `tooltip` parameters that every element has are the exception: flow inserts the matching style or tooltip element directly before the element for you, so you do not need to place anything, see [Styling](styling.md) and [Tooltips](tooltips.md). The "before" rule for the others comes from Luanti, and so does the "after" rule of `gui.Tooltip`. An invisible element is skipped when flow works out sizes and spacing, so putting one between two elements does not add a gap. [`gui.Nil`](layout-elements.md#guinil) is one as well: it is a tooltip that is hidden, which is why it takes no space.

## Parameters Shared by All Elements

Every element, including [Layout Elements](layout-elements.md), accepts these parameters in addition to its own:

| Parameter | Description |
| --- | --- |
| `padding` | Space around the element, see [Padding](padding.md). |
| `visible` | Set to `false` to hide the element but keep its space, see [Hiding Elements](hiding-elements.md). |
| `expand` | Set to `true` to make the element grow to fill spare space in the `gui.HBox` or `gui.VBox` it is in. If several elements expand, they share the spare space equally. |
| `align_h`, `align_v` | Where the element goes when there is more room than it needs: `"start"`, `"end"`, `"center"`, `"fill"` (stretch), or `"auto"` (the default, flow picks one). `"left"` and `"top"` mean `"start"`, `"right"` and `"bottom"` mean `"end"`, and `"center"` means `"center"`. |
| `min_w`, `min_h` | The smallest size of the element, for elements that size themselves, see [Which Elements Take `w`, `h`, `min_w`, and `min_h`](#which-elements-take-w-h-min_w-and-min_h). |
| `tooltip` | Text to show when the player hovers over the element, see [Tooltips](tooltips.md). |
| `style` | Inline styles, see [Styling](styling.md). |
| `on_event` | A function to call when the player uses the element, see [Events](#events) above. |

### Automatic Alignment

`"auto"` only matters when an element is given more room than it needs. That happens across a box (the width in a `gui.VBox`, the height in a `gui.HBox`), along a box for elements with `expand = true`, and for every element in a `gui.Stack`. Flow then picks by the type of the element:

| Element | What `"auto"` does |
| --- | --- |
| `gui.Image`, `gui.AnimatedImage`, `gui.Model`, `gui.ItemImageButton` | Centered. |
| `gui.List` | Centered (a list cannot be stretched). |
| `gui.Label` (vertically) | Centered in the spare height. |
| `gui.Label` (horizontally) | Stays at the start, unless it has `expand = true` and the spare room is along the box. It is then stretched, which centers the text (see the centering hack in [`gui.Spacer`](layout-elements.md#guispacer)). |
| `gui.Checkbox` | Centered vertically. Horizontally it stays at the start, unless it has `expand = true` and the spare room is along the box, then it is centered. |
| Everything else (buttons, fields, boxes, containers, ...) | Stretched to fill the spare room. |

Set `align_h` or `align_v` yourself to override this. Which elements need a `w` and `h`, and which do not, is a separate question, see [Sizes](#sizes) above.

## Nine-Slice Images

Images and image-like backgrounds can optionally be drawn as a "nine-slice". The picture is cut into a 3x3 grid, where the corners keep their size, the edges are stretched in one direction, and the middle is stretched in both. This lets one small texture make a panel or border of any size without distorting its corners. The `middle_*` parameters describe where the cuts are, in texture pixels (whole numbers):

- `middle_x` only: the cuts are `middle_x` pixels from every side.
- `middle_x` and `middle_y`: `middle_x` pixels from the left and right sides and `middle_y` pixels from the top and bottom.
- All four: the middle rectangle starts at `middle_x, middle_y` and ends at `middle_x2, middle_y2`. Negative `middle_x2` and `middle_y2` values are measured from the far (right/bottom) edge of the texture.

Here is the grid. The two vertical cuts are at `x` and `x2`, and the two horizontal cuts are at `y` and `y2` (the names are those of the `middle_*` parameters):

```text
      x                x2
      |                |
  +---+----------------+---+
  | 1 |       2        | 3 |  <- above y
y-+---+----------------+---+
  | 4 |       5        | 6 |
  |   |                |   |
  +---+----------------+---+
y2| 7 |       8        | 9 |  <- below y2
  +---+----------------+---+
```

Parts 1, 3, 7, and 9 (the corners) keep their size. Parts 2 and 8 are stretched sideways, parts 4 and 6 are stretched up and down, and part 5 is stretched in both directions.

### Nine-Slice Formats

The same cuts are written in three ways, depending on where they are used:

| Where | Parameter | How it is written | Meaning |
| --- | --- | --- | --- |
| Elements with `middle_*` parameters, such as [`gui.Background9`](functional-elements.md#guibackground9) and [`gui.AnimatedImage`](functional-elements.md#guianimatedimage) | `middle_x`, `middle_y`, `middle_x2`, `middle_y2` | Separate numbers | As described above. |
| `bgimg_middle` on the root element or a box or container, see [Padding](padding.md) | `bgimg_middle` | One number | Same as `middle_x` alone: that many pixels from every side. |
| `bgimg_middle` and `fgimg_middle` in a button [style](styling.md#buttons) | `bgimg_middle`, `fgimg_middle` | A string: `"x"`, `"x,y"`, or `"x,y,x2,y2"` | The same as `middle_x`; `middle_x` and `middle_y`; or all four. |
