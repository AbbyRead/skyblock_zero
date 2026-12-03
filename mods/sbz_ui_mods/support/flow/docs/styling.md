# Styling Forms

Styles change how elements look: their colors, images, fonts, and so on. A style is a set of properties such as `bgcolor = "red"`, and which properties exist depends on the type of element. All of them are listed in the [property reference](#property-reference) below.

Flow does not draw anything itself. It writes Luanti `style[]` and `style_type[]` elements into the formspec, in front of the element they belong to, and Luanti applies them to the elements that come after them. Styles do not cascade: a style on a container does not reach its children. For the details, see the [Styling Reference](styling-reference.md).

You can style a single element with the `style` field (the [inline syntax](#inline-syntax)), or style many elements at once with the [`gui.Style`](functional-elements.md#guistyle) and [`gui.StyleType`](functional-elements.md#guistyletype) elements (see [Separate Style Elements](#separate-style-elements)).

Which one to use:

| You want to | Use |
| --- | --- |
| Style one element, or a few that share a table | The inline `style` field |
| Style one element by its `name`, or support old versions of flow | `gui.Style` |
| Style every element of a type (every button, say) after this point | `gui.StyleType` |
| Change the size of an element (`font_size`, list `size` and `spacing`) | The inline `style` field only, see [Styles That Change Size](#styles-that-change-size) |

## Inline Syntax

!!! note "Requires a recent version of flow"
    Inline styles were added in May 2024, so older versions of flow do not support this syntax, and the sub-style syntax (the `sel` entries) may change in the future. Only use inline styles for things that are not essential, so that your form does not look broken without them, or use [separate style elements](#separate-style-elements) if you need to support older versions.

You can add inline styles to elements with the `style` field:

```lua
gui.Button {
    label = "Test",
    style = {
        bgcolor = "red",

        -- You can style specific states of elements:
        { sel = "$hovered", bgcolor = "green" },

        -- Or a combination of states:
        { sel = "$hovered, $pressed", bgcolor = "blue" },
        { sel = "$hovered+pressed", bgcolor = "white" },
    },
}
```

![Screenshot](images/sbz/078_styling_inline-syntax.png)

Properties directly inside `style` always apply. Each entry in the list part of the table is a *substyle*: it has a `sel` and its own properties, which only apply in the listed [states](#states). You can mix properties and any number of substyles in one table, and every substyle needs a `sel`.

`$` in `sel` stands for the element itself, so `"$hovered+pressed"` becomes `"button:hovered+pressed"` for an unnamed button. Separate entries with a comma to match *any* of them, or join states with `+` (no spaces) to require *all* of them. Every comma-separated entry needs its own `$`, or it is skipped with a logged warning. See [Named and Unnamed Elements](#named-and-unnamed-elements) for how the selector is built.

If you need to style multiple elements, you can reuse the `style` table:

```lua
local my_style = { bgcolor = "red", { sel = "$hovered", bgcolor = "green" } }

local form = flow.make_gui(function(player, ctx)
    return gui.VBox {
        gui.Button { label = "Styled button", style = my_style },
        gui.Button { label = "Unstyled button" },
        gui.Button { label = "Second styled button", style = my_style },
    }
end)
```

![Screenshot](images/sbz/079_styling_inline-syntax-2.png)

!!! warning "Styling an unnamed element can undo other styles"
    Luanti can only style unnamed elements by their type, so flow applies the style to every element of that type and then resets those properties to their defaults straight after the element. This also undoes any earlier `gui.StyleType` for the same properties, for every element of that type that comes after. Give the element a `name` to avoid this (an element with `on_event` and no `name` already counts as named, see [Named and Unnamed Elements](#named-and-unnamed-elements)).

In this form, button A is blue because of the `gui.StyleType`, button B is red, and button C is not blue: the style on B reset `bgcolor` for every button after it. Button D has a `name`, so its style is applied to it alone and nothing is reset:

```lua
gui.VBox {
    gui.StyleType { selectors = { "button" }, props = { bgcolor = "blue" } },

    gui.Button { label = "A" },
    gui.Button { label = "B", style = { bgcolor = "red" } },
    gui.Button { label = "C" },
    gui.Button { name = "d", label = "D", style = { bgcolor = "red" } },
}
```

![Screenshot](images/sbz/080_styling_inline-syntax-3.png)

Property values are normally strings, but flow also accepts numbers and booleans where a property needs one. Setting a property to an empty string (`bgimg = ""`) resets it to its default value.

## Separate Style Elements

Alternatively, use the [`gui.Style`](functional-elements.md#guistyle) and [`gui.StyleType`](functional-elements.md#guistyletype) elements to style a large group of elements or to support older versions of flow:

```lua
gui.VBox {
    gui.Style { selectors = { "btn1" }, props = { bgcolor = "red", border = false } },

    gui.Button { name = "btn1", label = "Styled by name" },
    gui.Button { name = "btn2", label = "Not styled" },
}
```

![Screenshot](images/sbz/081_styling_separate-style-elements.png)

The `Style` and `StyleType` elements are [invisible](common-aspects.md#invisible-elements) and won't affect [padding](padding.md). They only affect the elements that come after them, so put them before the elements you want to style.

## Styles That Change Size

Flow works out the size of an element before it writes any styles, so it has to see a style that changes the size. It only does that in some cases:

- `gui.Style` and `gui.StyleType` do not support styles that change the element size. Flow only sees these properties in the inline syntax, so use that for them.
- `font_size` changes the size of [`gui.Label`](functional-elements.md#guilabel)s, buttons, and the default text of fields only if it starts with `*` (such as `"*2"`) and is set with the inline syntax. Other values still change the text but not the size of the element.
- The labels above fields and checkboxes ignore `font_size`, and a `gui.Label` with a fixed `h` is positioned as if `font_size` was not set. That behavior is deprecated and flow logs a warning when it detects it, so leave `h` out of labels that use `font_size`.
- The `size` and `spacing` styles of [`gui.List`](functional-elements.md#guilist) (added in March 2025) count too, but only whole numbers such as `"2,2"` or `"0,0"` and only in the inline syntax.

## Selectors and States

`selectors` is a list that says which elements the style applies to:

- `gui.Style` selects elements by their `name`, so `{"btn1"}` styles the element with `name = "btn1"`.
- `gui.StyleType` selects elements by their type, so `{"button"}` styles every button that comes after it. The type is the element's name in lowercase with underscores between words, for example `item_image_button` for `gui.ItemImageButton`. Some types also style other types, see [Element Types](#element-types).
- `gui.StyleType` also accepts `"*"`, which selects every element.

A selector can end with a colon and one or more [states](#states) to only style the element while it is in that state, such as `"btn1:hovered"` or `"button:hovered+pressed"` (`+` means all of the states have to be active).

In this form, the text turns yellow on every button, and a button turns blue while the mouse is over it. The label is not a button, so it is not affected:

```lua
local form = flow.make_gui(function(player, ctx)
    return gui.VBox {
        gui.StyleType {
            selectors = { "button", "image_button" },
            props = { textcolor = "yellow" },
        },
        gui.StyleType {
            selectors = { "button:hovered" },
            props = { bgcolor = "#336699" },
        },

        gui.Button { label = "Hover over me" },
        gui.Button { label = "Me too" },
        gui.Label { label = "I am not a button." },
    }
end)
```

![Screenshot](images/sbz/082_styling_selectors-and-states.png)

### Named and Unnamed Elements

How flow builds the selector depends on whether the element has a `name`:

| Element | Written as | Resets afterwards? |
| --- | --- | --- |
| Has a `name`, such as `"play"` | `style[play;...]`, and `sel = "$hovered"` gives `play:hovered` | No |
| No `name` | `style_type[button;...]`, and `sel = "$hovered"` gives `button:hovered` | Yes |

The same rules apply to `gui.Style` (names) and `gui.StyleType` (types) when you write them yourself. Some things to know:

- An element with `on_event` and no `name` is given an automatic name, so it counts as named.
- Luanti looks up some elements by something other than their `name`, so a named style never reaches them: `gui.Label`, `gui.Vertlabel`, `gui.Box`, `gui.List`, and `gui.ItemImage` (no name at all) and `gui.Image` (the texture name). Leave `name` off these when using the inline `style`, or use `gui.StyleType`.
- A style on a container such as `gui.VBox` does nothing. Style the children.
- A [stretched label](functional-elements.md#guilabel) (`expand` or `align_h` of `"fill"` or `"center"`) is drawn as an `image_button`, and its style is applied to that button instead, so `gui.StyleType { selectors = { "label" } }` does not affect it.

### States

Every element has the `default` state, which is the same as not giving any state. Only buttons (`gui.Button`, `gui.ButtonExit`, `gui.ButtonURL`, `gui.ButtonUrlExit`, `gui.ImageButton`, `gui.ImageButtonExit`, `gui.ItemImageButton`) also have these states. A state on any other element is accepted and never used:

| State     | Active when                                |
| --------- | ------------------------------------------ |
| `focused` | The button has keyboard focus              |
| `hovered` | The mouse is over the button               |
| `pressed` | The button is being pressed                |

These are the only states Luanti knows. Others such as `disabled` are skipped, and so is a state written with spaces (`"$hovered + pressed"`).

### Element Types

These are the types that can be styled. A type that "inherits" from another also uses the styles set for the other type, for example a style set on `image` also applies to `animated_image`.

| Type                | Element                | Inherits from |
| ------------------- | ---------------------- | ------------- |
| `animated_image`    | `gui.AnimatedImage`    | `image`       |
| `box`               | `gui.Box`              |               |
| `button`            | `gui.Button`           |               |
| `button_url`        | `gui.ButtonURL`        | `button`      |
| `button_url_exit`   | `gui.ButtonUrlExit`    | `button`      |
| `button_exit`       | `gui.ButtonExit`       | `button`      |
| `checkbox`          | `gui.Checkbox`         |               |
| `dropdown`          | `gui.Dropdown`         |               |
| `field`             | `gui.Field`            |               |
| `image`             | `gui.Image`            |               |
| `image_button`      | `gui.ImageButton`      |               |
| `image_button_exit` | `gui.ImageButtonExit`  |               |
| `item_image`        | `gui.ItemImage`        | Only supports `noclip` |
| `hypertext`         | `gui.Hypertext`        | Only supports `sound` |
| `item_image_button` | `gui.ItemImageButton`  | `image_button` |
| `label`             | `gui.Label`            |               |
| `list`              | `gui.List`             |               |
| `model`             | `gui.Model`            |               |
| `pwdfield`          | `gui.Pwdfield`         | `field`       |
| `scrollbar`         | `gui.Scrollbar`        |               |
| `tabheader`         | `gui.Tabheader`        |               |
| `table`             | `gui.Table`            |               |
| `textarea`          | `gui.Textarea`         |               |
| `textlist`          | `gui.Textlist`         |               |
| `vertlabel`         | `gui.Vertlabel`        | `label`       |

Luanti also lists `hypertip`, but flow has no element for it, see [Unsupported Features](not-supported.md#missing-elements). The `item_image` type only supports `noclip` (see [Other Elements](#other-elements)).

!!! note "URL and exit buttons"
    Luanti's own list of types does not include `button_url`, `button_url_exit`, or `image_button_exit`. Judging from its source, it matches a `gui.StyleType` on these types anyway (and `button_url` and `button_url_exit` also use the `button` styles), but this has not been tried in a running game. Style them by `name` if you need to be sure.

## Property Reference

Colors are described in [Common Aspects](common-aspects.md#colors), and textures are image file names. A "2D vector" is written as a string such as `"1,2"`. Properties that only list a type of element are not valid on other elements, and an unknown property is ignored.

### All Elements

| Property | Description |
| -------- | ----------- |
| `noclip` | Boolean. Set to `true` to let the element be drawn outside the area of the form. Default `false` (`true` for `gui.Tabheader`). Has no effect on `gui.Hypertext` or containers. |

### Text Properties

These properties change how text looks. `font` and `font_size` are valid on buttons, labels, fields, tables, and text lists. `textcolor` is valid on buttons, labels, fields, and tab headers, but not on tables and text lists. The sections below show which applies where.

| Property | Description |
| ----------- | ----------- |
| `font` | Font type, a comma-separated list. Use at most one of `normal` (the default font) and `mono` (a font where every letter is the same width), and any of `bold` and `italic`. For example `"mono,bold"`. If you only give `bold` or `italic`, `normal` is used. Default `normal`. |
| `font_size` | Text size. `"16"` sets an absolute size, `"+2"` and `"-2"` make the text 2 points larger or smaller than the default, and `"*1.5"` multiplies the default size by 1.5 (like `em` in CSS). The default is the size the player has chosen in their settings. |
| `textcolor` | Color of the text. Default white. |

Which `font_size` values change the size of an element is described in [Styles That Change Size](#styles-that-change-size).

### Buttons

For `gui.Button`, `gui.ButtonExit`, `gui.ImageButton`, and `gui.ItemImageButton`. Buttons also support `font`, `font_size`, and `textcolor`.

| Property         | Description |
| ---------------- | ----------- |
| `alpha`          | Boolean. Whether to draw the transparent parts of `bgimg`. Default `true`. |
| `bgcolor`        | Color that tints the button. |
| `bgimg`          | Texture to use as the background of the button. Default none. |
| `bgimg_middle`   | Draws `bgimg` as a [nine-slice](common-aspects.md#nine-slice-images). Written as a string in one of the formats `"x"`, `"x,y"`, or `"x,y,x2,y2"`, which have the same meaning as `middle_x`, `middle_y`, `middle_x2`, and `middle_y2`. Also adds padding around the content of the button. |
| `border`         | Boolean. Whether to draw the bevelled button border. Set to `false` to hide it. Default `true`. |
| `content_offset` | 2D vector that moves the content (text and image) of the button without resizing the button. |
| `padding`        | Space between the edges of the button and its content, as a rectangle written in the same formats as `bgimg_middle`. This value is relative to `bgimg_middle`. It is not the same as the `padding` parameter of elements, which adds space outside the element and is handled by flow, see [Padding](padding.md). |
| `sound`          | The name of a sound to play when the button is triggered, such as a sound file name from a mod's `sounds` folder without the extension. It is played at normal volume and takes no other options. |

`gui.ImageButton` has some more properties for the picture drawn on top of the button:

| Property       | Description |
| -------------- | ----------- |
| `fgimg`        | The picture to draw. Default none. The `texture_name` and `pressed_texture_name` you give to the element take precedence over this. |
| `fgimg_middle` | Draws `fgimg` as a nine-slice, like `bgimg_middle`. |

!!! warning "Deprecated properties"
    Some older properties still work but are deprecated. Use [states](#states) instead: `bgcolor_hovered`, `bgcolor_pressed`, `bgimg_hovered`, `bgimg_pressed`, `fgimg_hovered`, and `fgimg_pressed`. They work like `bgcolor` and `bgimg` but only apply while the button is hovered or pressed.

### Fields and Text Areas

For `gui.Field`, `gui.Pwdfield`, and `gui.Textarea`. They also support `font`, `font_size`, and `textcolor`.

| Property | Description |
| -------- | ----------- |
| `border` | Boolean. Set to `false` to hide the background and border of the text box. Default `true`. |
| `halign` | Horizontal alignment of the text: `left` (default), `center`, or `right`. Needs Luanti 5.17 or newer (formspec version 11), but works even though flow declares version 7. Older clients skip it, see [Newer Luanti Features](not-supported.md#newer-luanti-features). |
| `valign` | Vertical alignment of the text: `top` (default), `center`, or `bottom`. Needs Luanti 5.17 or newer (formspec version 11), but works even though flow declares version 7. Older clients skip it, see [Newer Luanti Features](not-supported.md#newer-luanti-features). Only has an effect when all of the text fits inside the element. If the text is too long (and a `gui.Textarea` gets a scrollbar), it is always aligned to the top so that no text is cut off. It also does not work in `gui.Field`, but `halign` does. |

### Labels

For `gui.Label` and `gui.Vertlabel`: `font`, `font_size`, and `textcolor`.

Luanti also has `halign` and `valign` for labels, but they only apply to the area label, which flow does not have, so they do nothing here (see [Unsupported Features](not-supported.md#missing-elements)).

### Lists

For `gui.List`:

| Property  | Description |
| --------- | ----------- |
| `size`    | 2D vector. The size of each slot. Default `"1,1"`. |
| `spacing` | 2D vector. The space between slots. Default `"0.25,0.25"`. |

Flow uses these values to work out how big a list is, see [Styles That Change Size](#styles-that-change-size) for what it understands.

### Boxes

For `gui.Box`. These properties only take effect when the box has no `color` of its own. The `colors`, `bordercolors`, and `borderwidths` properties can have one, two, or four values separated by commas (like CSS borders):

- One value, such as `"#FF0"`: used for all corners or borders.
- Two values, such as `"red,#FFAAFF"`: for the colors, the top-left and bottom-right corners, then the top-right and bottom-left corners. For the widths, the top and bottom borders, then the left and right borders.
- Four values, such as `"blue,#A0F,green,#FFFA"`: starting with the top-left corner (or the top border) and going clockwise.

| Property | Description |
| -------------- | ----------- |
| `colors` | Color of the corners of the box. Default transparent. |
| `bordercolors` | Color of the borders of the box. Default transparent. |
| `borderwidths` | Width of the borders in pixels, as a whole number. A negative width puts the border inside the box, a positive width puts it outside the box, and `0` draws no border. Default `0`. |

### Models

For `gui.Model`:

| Property  | Description |
| --------- | ----------- |
| `bgcolor` | Background color of the model area. |

### Read-Only Elements (`editable`)

Luanti 5.18 (formspec version 12) added an `editable` property for `gui.Checkbox`, `gui.Dropdown`, `gui.Field`, `gui.Pwdfield`, and `gui.Textarea`. Setting it to `false` makes the element read-only (default `true`). Flow does nothing special for it and writes the property unchanged. The client does not check the form's version for it, so it works for players on Luanti 5.18 or newer even though flow declares version 7, and it may be ignored for other players. See also [Newer Luanti Features](not-supported.md#newer-luanti-features).

!!! warning "Do not rely on `editable` alone"
    Also ignore changes to the element in your own code, because a player's client can send anything, see [Security](security.md#what-you-still-need-to-check).

### Other Elements

| Element | Properties |
| ------------------------------- | ---------- |
| `gui.Checkbox` | `sound`: A sound to play when the box is ticked or unticked. |
| `gui.Dropdown` | `sound`: A sound to play when a different item is selected. |
| `gui.Tabheader` | `sound`: A sound to play when a different tab is selected. `textcolor`: Color of the tab text, default white. |
| `gui.Table`, `gui.Textlist` | `font` and `font_size`. The colors of a table are set with [`gui.TableOptions`](functional-elements.md#guitableoptions). |
| `gui.Image`, `gui.AnimatedImage`, `gui.ItemImage`, `gui.Scrollbar` | Only `noclip`. |
| `gui.Hypertext` | Only `sound`. The background and border properties Luanti lists for hypertext belong to `hypertip`, which flow does not have. |

## More Details

[Styling Reference](styling-reference.md) describes how flow turns the `style` field into formspec elements, exactly how `sel` is parsed, what Luanti does with the result, and a few quirks (including known bugs) that are not worth knowing for everyday use.
