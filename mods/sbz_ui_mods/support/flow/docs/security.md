# Security

!!! warning "Never trust the client"
    A player's client can send anything to the server. A normal client only sends values that the form could produce, but a modified one can send other names, other values, and several actions at once.

This page lists what flow checks before it stores a value or calls one of your functions, and what it leaves to you.

## What Flow Checks

- **The form.** Flow only handles input for the form that the player has open right now. Every time a form is shown with `form:show()` (see [Getting Started](getting-started.md)) it gets a new internal name, so input that is meant for an old or made-up form is ignored.
- **The elements.** Flow only stores values for named inputs that were in the form it drew, and only calls [`on_event`](common-aspects.md#events) and [`on_key_enter`](experimental.md#handling-enter-keypresses-in-fields) functions of elements that were in it. Anything else the client sends is ignored. Hidden elements are not part of the form, see [Hiding Elements](hiding-elements.md#what-happens-to-hidden-elements).
- **Size.** A value longer than 60,000 bytes is ignored and a warning is logged.
- **Text.** Control characters other than tabs and newlines are removed from the text of [`gui.Field`](functional-elements.md#guifield), [`gui.Pwdfield`](functional-elements.md#guipwdfield), and [`gui.Textarea`](functional-elements.md#guitextarea), and from the value of a [`gui.Hypertext`](functional-elements.md#guihypertext) action. The same goes for the control characters from U+0080 to U+009F. Newlines are also removed from `gui.Field`, where a player can only enter one by pasting it.
- **Checkboxes.** The value is always `true` or `false`.
- **Dropdowns.** The value must be one of the items ([`gui.Dropdown`](functional-elements.md#guidropdown)). With `index_event = true` it must be a number from `1` to the number of items. On clients that support it, flow always asks for the item number instead of the text, so the client never gets to choose the text.
- **Tabs, tables, and text lists.** The selected tab or row must be a number from `1` to the number of tabs or rows. Decimals are rounded down.
- **Buttons.** Flow calls the `on_event` function of at most one button per submission, and not at the same time as an `on_key_enter` function. Buttons never store a value.

When a value is rejected, `ctx.form` (see [Names and Values](common-aspects.md#names-and-values)) keeps its previous value. The other values in the same submission are still used.

## What You Still Need to Check

- **Who is allowed to do something.** Flow can tell that a button exists in the form, but not whether the player really clicked it. A modified client can trigger the `on_event` function of any element that is currently in the form. Check privileges, ownership, distances and so on inside the function, the same as you would in a chat command.
- **What is in the value.** Flow does not limit text to a length (apart from 60,000 bytes), and it does not check [scrollbar](functional-elements.md#guiscrollbar) positions against the range of the scrollbar. Check values that matter before you use them, for example before putting text into a node's metadata.
- **Inventories.** The slots of a [`gui.List`](functional-elements.md#guilist) are handled by Luanti, flow does not check or limit what is moved. Use the inventory callbacks that Luanti provides.
- **Hypertext.** Flow does not look at the markup that you give `gui.Hypertext`, see [Hypertext Markup](hypertext.md). Escape text from players with `core.hypertext_escape()`.

Everything in `ctx` except `ctx.form` is only changed by your code, so the client cannot change it.

## Text in Elements

Text that you put in an element, such as a label, is escaped when flow generates the formspec, so it cannot add or change other elements.
