# Introduction

Flow is a layout manager and formspec API replacement for Luanti (formerly Minetest). You describe a menu with plain Lua tables, and flow works out where everything goes. It is vaguely inspired by Flutter and GTK.

## Why Flow

Luanti's built-in menu format is the *formspec*: one long string of buttons, text fields, and inventory slots. With a formspec you place every element by position and size yourself, work around its many gotchas, and get no help from your editor.

A small menu written both ways:

```lua
-- Formspec
local fs = "formspec_version[7]size[6,3]" ..
    "label[0.5,0.7;Hello world!]" ..
    "button_exit[0.5,1.5;3,0.8;ok;OK]"

-- Flow
local gui = flow.widgets
local form = flow.make_gui(function(player, ctx)
    return gui.VBox {
        gui.Label { label = "Hello world!" },
        gui.ButtonExit { label = "OK" },
    }
end)
```

![Screenshot](images/sbz/001_introduction_why-flow.png)

Flow generates the formspec behind the scenes, so you never have to write one. If your editor supports it, you also get definitions and completion for every element, because LuaCATS annotations are included.

## Features

### Layouting

- **Automatic placement.** Flow works out every position, so there's no arithmetic to redo when you add one button.
- **Comprehensive layout elements.** Nest `HBox` and `VBox` containers and they line up on their own. [Scrolling](layout-elements.md#guiscrollablevbox), [paging](layout-elements.md#guipaginatedvbox), [stacking](layout-elements.md#guistack), [wrapping](layout-elements.md#guiflow), and [flexible spacing](layout-elements.md#guispacer) are covered too. And yes, also [manual placement](manual-positioning.md) using `Container`.
- **Automatic sizing.** Labels, checkboxes, buttons, text fields, password fields, text areas, drop-downs, text lists, and vertical labels size themselves. See [Sizes](common-aspects.md#sizes).
- **Room to grow.** Set `expand = true` and an element fills any spare space, see [Parameters Shared by All Elements](common-aspects.md#parameters-shared-by-all-elements).
- **Translation-friendly.** Elements sized from their label grow or shrink to fit longer text[^label-size].

[^label-size]: This is an estimate, not a measurement. The real size of a label depends on the client's font, DPI, window size, and formspec scaling settings, and Luanti gives mods no way to measure text. Flow assumes 0.21 slots per character (UTF-8 characters, not bytes, counting the longest line) and 0.4 slots per line of height, scaled by any `*1.5`-style `font_size` style. It ignores the font. If the estimate is off for your text, set `w`, `h`, or `min_w` yourself.

### Other Features

- **No form names.** They still exist internally, but you never have to deal with them.
- **No state bookkeeping.** Flow remembers the values of fields, scrollbars, checkboxes, and the like across redraws, and reapplies them for you, see [Names and Values](common-aspects.md#names-and-values).
- **Built-in debugging.** The [inspector mod](https://content.luanti.org/packages/luk3yx/flow_inspector/) helps you develop and debug forms.
- **Safer input handling.** Flow mitigates some common formspec input security issues, see [Security](#security) below.

## Limitations

Flow does not support everything that regular formspecs do. See [Unsupported Features](not-supported.md) for the list.

## Security

Flow ignores potentially malicious formspec input from clients, such as buttons or fields that were never shown, out-of-bounds dropdown selections, and newlines in `Field` elements. See [Security](security.md) for what flow checks and what you still need to check yourself.

## Try It Online

The [online tutorial and playground](https://luk3yx.gitlab.io/minetest-flow-playground/) ([source](https://gitlab.com/luk3yx/minetest-flow-playground)) runs flow in the browser. Many code snippets in this documentation have a "run" button that opens them there.

!!! note "Playground limitations"
    Not all snippets work in the playground, as it does not support every formspec element. See [Unsupported Features](not-supported.md).

The official documentation is at <https://luk3yx.gitlab.io/minetest-flow/>.

## Next

Ready to write a form? Continue with [Getting Started](getting-started.md).
