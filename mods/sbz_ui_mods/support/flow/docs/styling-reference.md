# Advanced Styling Reference

This reference explains the less obvious parts of styling in Flow and how those styles are interpreted by Luanti. It is intended as a companion to the main [Styling](styling.md) guide: use the main guide for everyday styling, and this one when you need to understand selector behavior, precedence, element-specific limitations, or layout interactions.

## The styling model

Flow provides three ways to add formspec styles:

- An element's inline `style` field, which is convenient for styling one element.
- `gui.Style`, which targets elements by name.
- `gui.StyleType`, which targets elements by type.

Luanti applies a style only to elements that appear after that style in the formspec. When more than one style matches an element, Luanti combines their properties according to the [lookup order](#style-precedence). A later matching style can override an earlier value, but a name-specific style has higher priority than a type-wide style.

Styles do not cascade through Flow's layout containers. Styling a `gui.VBox`, `gui.HBox`, or other container does not style its children. Apply styles to the individual elements instead.

## Inline style tables

An inline `style` table can contain ordinary properties and state-specific substyles:

```lua
style = {
    bgcolor = "#333333",
    textcolor = "white",
    { sel = "$hovered", bgcolor = "#555555" },
    { sel = "$pressed", bgcolor = "#222222" },
}
```

String-keyed entries are ordinary style properties. Array entries are substyles, and each substyle must have a `sel` string. The `sel` key is special only inside a substyle; do not put it at the top level.

Flow emits the ordinary properties first, followed by the substyles in array order. The substyles do not form a separate inheritance layer. Luanti combines all matching style declarations when it creates the element.

The style table is not modified when Flow uses it, so you can share a table between multiple elements:

```lua
local primary_style = {
    bgcolor = "#333333",
    textcolor = "white",
}

gui.Button { label = "Save", style = primary_style }
gui.Button { label = "Apply", style = primary_style }
```

Property values are converted to strings. Numbers and booleans are useful, but nested tables are not valid property values. An empty string is meaningful: it resets that property in Luanti.

```lua
style = {
    border = false,
    alpha = 0.8,
    font = "mono,bold",
    bgcolor = "", -- reset to the engine's default for this property
}
```

Property names are passed to Luanti, which treats them case-insensitively. Use the documented property names in lowercase for readability.

## Writing selectors with `sel`

`sel` is Flow's shorthand for writing a state selector on the element that owns the inline style. It is not sent to Luanti. Start each selector item with `$`, followed by the state name:

```lua
{ sel = "$hovered", bgcolor = "#555555" }
```

You can specify multiple selector items, separated by commas. A comma means either selector may match. A plus sign combines states, meaning all listed states must match:

```lua
{ sel = "$hovered, $pressed", bgcolor = "#555555" }
{ sel = "$hovered+pressed", bgcolor = "#222222" }
```

Whitespace around an entire comma-separated item is removed. Do not put whitespace after `$` or around `+`:

```lua
"$hovered"          -- valid
"  $hovered  "      -- valid
"$hovered, $pressed" -- valid
"$hovered+pressed"  -- valid
"$hovered + pressed" -- invalid in Luanti
"$ hovered"         -- invalid
```

The `$` is required. An item such as `"hovered"` is not interpreted as a state selector. Flow does not validate state names, so use only states supported by Luanti and listed below.

There is no wildcard or variable meaning attached to `$`: it means "the selector for the element this inline style belongs to."

## Named and unnamed elements

Luanti has two kinds of style selector:

- `style[name;...]` targets an element by its formspec name.
- `style_type[type;...]` targets elements by their element type.

Flow chooses between them for an inline style. If the element has a name, Flow targets that name. If it has no name, Flow targets the element type.

For an unnamed element, Flow also emits a reset immediately after that element. The reset clears the properties from the inline style so they do not unintentionally affect later elements of the same type. This has an important side effect: the reset can also clear matching values that an earlier `gui.StyleType` declaration set for that type. Avoid mixing type-wide styles and inline styles on unnamed elements without considering where the elements appear.

An element with an `on_event` callback is normally given an automatic name by Flow. Its inline style therefore targets that generated name rather than the element type, and no type-style reset is needed.

### Elements with special name lookup

Some Luanti elements are not looked up by the name supplied in the formspec. As a result, a name-targeted inline style will not match them:

| Element | How Luanti identifies it for styling |
| --- | --- |
| `label`, `vertlabel` | Empty name |
| `box` | Empty name |
| `list` | Empty name |
| `item_image` | Empty name |
| `image` | Texture name |

For these elements, leave the element's `name` unset when relying on Flow's inline `style` field, or use a suitable `gui.StyleType` declaration. For images, the engine uses the texture name rather than the element name.

Buttons, checkboxes, scrollbars, animated images, tables, text lists, dropdowns, fields, password fields, text areas, tab headers, models, and hypertext elements use their formspec names for style lookup.

### Stretched labels

A label that needs more width than its text occupies cannot always be represented as a normal Luanti label. Flow may render a stretched label as an `image_button` instead. This can happen when a label is expanded horizontally in an `hbox`, or when its horizontal alignment is set to `"fill"` or `"center"`.

When that happens, style it as an image button, not as a label. In particular:

- `gui.StyleType` selectors for `label` will not affect it; use selectors for `image_button`.
- A name assigned to the original label is not retained by the replacement element.
- Hover and pressed substyles do not visibly work on this replacement label. Use its ordinary style properties for its appearance.

A vertically expanded label in a `vbox` does not trigger this behavior. Plain labels, and labels aligned to `"start"` or `"end"`, remain normal labels.

## States

The supported style states are:

- `default`
- `focused`
- `hovered`
- `pressed`

State names are case-sensitive. There is no `disabled` style state.

Only the button family uses interactive states: `button`, `button_exit`, `button_url`, `button_url_exit`, `image_button`, `image_button_exit`, and `item_image_button`. A state selector on a label, field, checkbox, or other non-button element may be accepted as a style declaration, but it will not produce a state-specific appearance.

### How button states combine

A button's effective state includes more than one state at a time:

- A hovered button also counts as focused.
- A pressed button counts as focused and hovered as well as pressed.
- A button can be focused without being hovered.

A style applies when all states in its selector are present in the button's effective state. For example, a hovered button matches `:focused`, `:hovered`, and `:focused+hovered`. It does not match `:pressed` or `:hovered+pressed` until it is actually pressed.

This means `:focused` can affect a button when the pointer is over it. Use `:hovered` when the intention is to change the appearance only on hover.

When multiple state selectors match, the more specific combination wins. A state-specific style takes priority over the plain, default style for that state, regardless of declaration order. A property set to an empty string in a state-specific style falls back to the engine default for that state; it does not inherit the ordinary value from the element's base style.

Luanti may give focus to a button automatically, including the last button in a form. Keep this in mind when a button appears focused even when the pointer is elsewhere.

## Style precedence

Luanti merges matching styles in this order, from lower to higher priority:

1. `style_type[*]`
2. `style[*]`
3. `style_type[parent_type]`
4. `style_type[element_type]`
5. `style[element_name]`

The practical consequences are:

- A name-specific style wins over a type-wide style, regardless of declaration order.
- A more specific element type wins over a style for its parent type.
- Within the same selector level, later declarations override earlier values.
- Properties from several matching styles are merged; a later declaration overrides only the properties it sets.
- Only declarations that appear before the element can affect it.

A game can also add styles before a form, for example through a formspec prepend. Those styles participate in the same precedence rules. Flow's inline reset clears the properties from that inline style; it does not clear unrelated properties supplied by an earlier theme.

### Element type inheritance

Some element types inherit styling from a parent type. The commonly relevant relationships are:

| Element type | Parent type |
| --- | --- |
| `button_exit`, `button_url`, `button_url_exit` | `button` |
| `item_image_button` | `image_button` |
| `image_button_exit` | `image_button` |
| `animated_image` | `image` |
| `pwdfield` | `field` |
| `vertlabel` | `label` |

A style for a parent type can therefore provide defaults for its child types. A style for the more specific child type overrides it.

## Which properties each element uses

Flow passes style properties through to Luanti. Luanti ignores properties that an element does not use, so a property being accepted by Flow does not mean it will affect every element.

| Element type | Properties used |
| --- | --- |
| Button family | `alpha`, `bgcolor`, `bgimg`, `bgimg_middle`, `border`, `content_offset`, `font`, `font_size`, `noclip`, `padding`, `sound`, `textcolor` |
| `image_button` family | Button properties, plus `fgimg` and `fgimg_middle` |
| `field`, `pwdfield`, `textarea` | `border`, `font`, `font_size`, `noclip`, `textcolor`, `halign`, `valign`, `editable` |
| `label`, `vertlabel` | `font`, `font_size`, `noclip`, `textcolor` |
| `checkbox`, `dropdown` | `noclip`, `sound`, `editable` |
| `tabheader` | `noclip`, `sound`, `textcolor` |
| `table`, `textlist` | `font`, `font_size`, `noclip` |
| `list` | `noclip`, `size`, `spacing` |
| `box` | `colors`, `bordercolors`, `borderwidths`, `noclip` |
| `image`, `animated_image`, `item_image`, `scrollbar` | `noclip` |
| `model` | `bgcolor`, `noclip` |
| `hypertext` | `sound` |
| Containers and layout elements | No style properties are used |

Some details worth noting:

- `valign` does not work for a normal `field`.
- `textcolor` is not used by `table` or `textlist`.
- `tabheader` defaults to `noclip = true`; most other elements default to `false`.
- `box` uses `colors`, `bordercolors`, and `borderwidths` only when its ordinary `color` is empty. The defaults for these style properties are transparent colors and zero border widths.
- `gui.Hypertext` uses only `sound` from the styling properties. Background and border properties associated with Luanti's separate `hypertip` element do not style a Flow hypertext element.
- Containers do not read styles, and child elements do not inherit styles from them.

For the complete list of supported properties and their formats, consult Luanti's *Styling Formspecs* documentation for the version of Luanti you are targeting.

## Property value formats

Common value formats include:

| Property kind | Format | Examples |
| --- | --- | --- |
| Colors | Luanti ColorString | `"red"`, `"#333333"`, `"#ffffffcc"` |
| Vectors | `"x,y"` | `size = "2,2"`, `content_offset = "0,2"` |
| Rectangles | `"x"`, `"x,y"`, or `"x,y,x2,y2"` | `padding = "4"`, `bgimg_middle = "8,8,8,8"` |
| Multiple colors or widths | One, two, or four comma-separated values | `colors = "red,blue"`, `borderwidths = "2"` |
| Booleans | `true` or `false` | `border = false`, `noclip = true` |
| Fonts | Comma-separated font options | `font = "mono,bold"` |
| Font size | `N`, `+N`, `-N`, or `*N` | `font_size = "*1.2"` |

When a value contains a comma or another formspec-special character, Flow escapes it while writing the formspec. You can therefore use the normal comma-separated value formats in Lua strings.

## `style` versus `gui.Style` and `gui.StyleType`

Use the inline `style` field for a style that belongs to one element. Use `gui.Style` for named elements and `gui.StyleType` for all elements of a given type.

| | Inline `style` field | `gui.Style` | `gui.StyleType` |
| --- | --- | --- | --- |
| Targets | One element | Elements with a given name | Every later element of a type |
| Position | Flow places it immediately before the element | Appears where you place it | Appears where you place it |
| Automatic reset | Yes, for unnamed elements | No | No |
| Inline `sel` shorthand | Yes | No | No |
| Affects Flow layout | Yes, for selected properties | No | No |

For `gui.Style` and `gui.StyleType`, provide complete selectors yourself rather than using the inline `$` shorthand. For example:

```lua
gui.Style {
    selectors = { "save_button", "save_button:hovered" },
    bgcolor = "#333333",
    textcolor = "white",
}

gui.StyleType {
    selectors = { "button" },
    font = "mono,bold",
}
```

These style elements are not visible form elements and do not take up layout space. Place them before the elements they should affect.

## Styling properties that also affect Flow layout

Most style properties affect only how Luanti draws an element. Flow also reads a small number of top-level inline style properties when calculating layout. This can make the size Flow reserves differ from the size Luanti eventually draws.

### `font_size`

For labels, buttons, and the default text in fields, Flow uses `font_size` for layout only when the value is a string beginning with `*`:

```lua
style = { font_size = "*1.2" }
```

Other accepted Luanti font-size forms, such as `"16"`, `"+2"`, or `"-2"`, can change the drawn text size without changing the size Flow reserves. Field and checkbox labels do not use this Flow layout adjustment. A label with a fixed height also cannot use the adjustment in the same way.

### List `size` and `spacing`

For a list, Flow uses `size` and `spacing` for layout when each value is a pair of whole, non-negative numbers in the form `"N,N"`:

```lua
style = {
    size = "2,2",
    spacing = "0,0",
}
```

Luanti accepts additional forms, including decimals and a single number, but Flow does not use those forms when calculating the list's layout. In those cases, the displayed list and Flow's reserved size may not agree.

Only top-level properties in an inline style table affect Flow's layout calculation. Properties inside substyles do not change the reserved size.

## Practical checklist

When a style does not behave as expected, check the following:

1. Is the style declaration placed before the element?
2. Does the element use the property you are setting?
3. Is the element styled by its name or by its type? Remember that labels, boxes, lists, item images, and images have special name lookup behavior.
4. Is an inline style on an unnamed element resetting a value from an earlier `gui.StyleType` declaration?
5. Are you applying a state to a button? Only the button family responds to `focused`, `hovered`, and `pressed`.
6. Does the state selector use the exact syntax, with `$` for inline substyles and no whitespace around `+`?
7. Has a stretched label become an `image_button`?
8. Does a special layout-related property use the format Flow recognizes, not merely a format Luanti accepts?

When in doubt, check the Luanti documentation for the exact engine version in use. Flow forwards most styling properties to the engine, and the set of recognized properties and their behavior is determined by Luanti.
