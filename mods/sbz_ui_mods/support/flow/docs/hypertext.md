# Hypertext Markup

[`gui.Hypertext`](functional-elements.md#guihypertext) shows text that is written in a small markup language with tags that look like HTML tags. It can be used to make text bold, coloured, bigger, or centered, to add pictures, and to add clickable links.

The markup language is defined by Luanti, see [Markup Language](https://api.luanti.org/formspec/#markup-language) in the Luanti API documentation.

!!! warning "Unstable markup language"
    The markup language is currently unstable and may change. Use it with caution. Flow passes the text to Luanti without looking at it, so everything on this page is handled by the player's Luanti client, not by flow. If any of the text comes from players, escape it first, see [What You Still Need to Check](security.md#what-you-still-need-to-check).

```lua
gui.Hypertext {
    w = 8, h = 3,
    text = "<center><big>Welcome!</big></center>" ..
        "This is <b>bold</b>, <i>italic</i>, and " ..
        "<style color='red'>red</style> text.",
}
```

![Screenshot](images/sbz/072_hypertext_hypertext-markup.png)

!!! note "What flow does not have"
    The markup can only be used in `gui.Hypertext`. Luanti can also show it in a tooltip (`hypertip[]`), but flow has no element for that, see [Unsupported Features](not-supported.md#missing-elements) and [Tooltips](tooltips.md).

Colors in the markup are written like colors everywhere else, see [Colors](common-aspects.md#colors): the client reads them with the same code, so `#RGB`, `#RRGGBB`, `#RGBA`, `#RRGGBBAA`, color names, and a name with an alpha value (`red#80`) all work. A color without an alpha value is fully opaque, and a color the client cannot read is ignored.

## Syntax

Some tags enclose text: they open with `<tagname>` and close with `</tagname>`. Tags can have attributes, which are written in the opening tag as `key=value`. Attribute values should be quoted with either `"` or `'`. Inside a Lua string that is already in double quotes, use single quotes, as in `<style color='red'>`.

To write a literal `<`, `>`, or `\` in the text, put a backslash before it. In a quoted attribute value, put a backslash before a literal quote mark. In Lua code, each backslash has to be written twice (`"\\<"`), or you can use a long string (`[[\<]]`).

## Basic Tags

### `<style color=... font=... size=...>...</style>`

Changes the style of the text inside it.

- `color`: Text color.
- `size`: Text size, a whole number where `16` is the normal size (the size the player chose in their settings), so `32` is twice as big and `8` is half as big. `<big>` is `24` and `<bigger>` is `36`. The relative values from [Styling](styling.md#text-properties) are not supported: `*1.5` is ignored and `+2` is read as plain `2`.
- `font`: Text font, `mono` or `normal`.

### `<global ...>`

Sets the style of the whole text. You only need to use it once. If you put several in the text, their changes are made in the order the tags appear.

Attributes that only apply to the whole text:

- `background`: Background of the text, a color or `none`.
- `margin`: Space around the edge of the text, in pixels.
- `valign`: Vertical alignment of the text: `top`, `middle`, or `bottom`.

Attributes that are inherited by everything inside the text:

- `color`: Default text color.
- `hovercolor`: Color of `<action>` links while the mouse is over them.
- `size`: Default text size, written like `size` in `<style>`.
- `font`: Default font, `mono` or `normal`.
- `halign`: Default horizontal alignment: `left`, `right`, `center`, or `justify`.

### `<tag name=... color=... hovercolor=... font=... size=...>`

Defines a new tag, or changes the style of an existing one.

- `name`: The name of the tag to define or change.
- `color`: Text color.
- `hovercolor`: Text color while the mouse is over it (only for `action` tags).
- `size`: Text size, written like `size` in `<style>`.
- `font`: Text font, `mono` or `normal`.

## Layout Tags

These tags are always available. You can add more with `<tag ...>`.

| Tag                                      | Effect                     |
| ---------------------------------------- | -------------------------- |
| `<normal>...</normal>`                   | Normal size text           |
| `<big>...</big>`                         | Big text                   |
| `<bigger>...</bigger>`                   | Bigger text                |
| `<center>...</center>`                   | centered text              |
| `<left>...</left>`                       | Left-aligned text          |
| `<right>...</right>`                     | Right-aligned text         |
| `<justify>...</justify>`                 | Justified text             |
| `<mono>...</mono>`                       | Monospaced font            |
| `<b>...</b>`, `<i>...</i>`, `<u>...</u>` | Bold, italic, and underlined text |

## Links

### `<action name=...>...</action>`

Makes the text inside it clickable. `name` is required. An optional `url` attribute is a web address to open when the text is clicked.

When the player clicks it, the form is sent to the server and the value of the `gui.Hypertext` element is `"action:"` followed by the action name. In flow, give the element a `name` and an [`on_event`](common-aspects.md#events) function, and read the value from [`ctx.form`](common-aspects.md#names-and-values), as in [`gui.Hypertext`](functional-elements.md#guihypertext).

!!! warning "Experimental"
    The `<action>` behaviour is experimental and may change.

```lua
local form = flow.make_gui(function(player, ctx)
    return gui.VBox {
        gui.Hypertext {
            w = 6, h = 1,
            name = "help",
            text = "Read the <action name='rules'>rules</action> or the " ..
                "<action name='faq'>FAQ</action>.",
            on_event = function(player, ctx)
                if ctx.form.help == "action:rules" then
                    ctx.reply = "No rules!"
                elseif ctx.form.help == "action:faq" then
                    ctx.reply = "Nobody has asked yet."
                end
                return true -- redraw to show the reply
            end,
        },
        gui.Label { label = ctx.reply or "Click a link." },
    }
end)
```

![Screenshot](images/sbz/073_hypertext_links_action-name-action.png)

## Pictures

### `<img name=... float=... width=... height=...>`

Draws a texture that is in the client's media cache.

- `name`: The name of the texture (required).
- `float`: If present, the picture floats to the `left` or `right` and the text flows around it.
- `width`, `height`: Force a size instead of using the size of the texture. If you only give one of them, the shape of the texture is kept.

### `<item name=... float=... width=... height=... rotate=... angle=...>`

Draws the inventory picture of an item.

- `name`: The item name (required), such as `unifieddyes:colorium`.
- `float`, `width`, `height`: Like for `<img>`.
- `rotate`: Make the item turn. Either `yes` or `X,Y,Z`, the rotation speeds around each axis as percentages of the standard speed (-1000 to 1000).
- `angle`: The angle the item is shown at, as `X,Y,Z`, the angles around each of the three axes.

`rotate` and `angle` only work if the player has the `inventory_items_animations` setting turned on.
