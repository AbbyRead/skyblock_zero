# Unsupported Features

Flow does not support everything that Luanti formspecs can do. This page lists what is missing, so you know before you look for it. Where there is a way to get a similar result, it is mentioned. Each formspec element links to its description in the [Luanti API documentation](https://api.luanti.org/formspec/).

## Missing Elements

| Formspec element | What it does | What to do instead |
| ---------------- | ------------ | ------------------ |
| [`hypertip[]`](https://api.luanti.org/formspec/#hypertipgui_element_namestaticposwidthnametext) | A tooltip that shows formatted text (see [Hypertext Markup](hypertext.md)). | Flow tooltips only show plain text with the `tooltip` parameter or [`gui.Tooltip`](functional-elements.md#guitooltip). The markup language can only be used in [`gui.Hypertext`](functional-elements.md#guihypertext). |
| [`allow_close[]`](https://api.luanti.org/formspec/#allow_closebool) | Stops the Escape key (and similar) from closing the form. | Nothing. Players can always close a flow form. You can run code when they do with [`on_quit`](advanced.md#running-code-when-a-form-is-closed), but you cannot stop it. |
| [`listimages[]`](https://api.luanti.org/formspec/#listimagesslot_bgimg_normalslot_bgimg_hover) | Pictures for the background of inventory slots. | [`gui.Listcolors`](functional-elements.md#guilistcolors) only sets colors. |
| [`label[x,y;w,h;text]`](https://api.luanti.org/formspec/#labelxywhlabel) | A label that wraps long text inside a given size (an "area label"). | [`gui.Textarea`](functional-elements.md#guitextarea) without a `name`, or [`gui.Hypertext`](functional-elements.md#guihypertext). Because of this, the `halign` and `valign` styles do not do anything for `gui.Label`. |
| [`tooltip[x,y;w,h;...]`](https://api.luanti.org/formspec/#tooltipxywhtooltip_textbgcolorfontcolor) | A tooltip for an area instead of an element. | The `tooltip` parameter of any element (flow uses the area of an element without a `name` for you). `gui.Tooltip` can only be attached to a named element. |
| [`field[name;label;default]`](https://api.luanti.org/formspec/#fieldnamelabeldefault) | A small form with a single field and an automatic "Proceed" button (for example for signs). | Use a `gui.Field` and a `gui.Button`. |

## Missing Parameters

- **Content padding of scroll containers.** Luanti can work out the range of a scroll container's scrollbar for you, but flow's [`gui.ScrollContainer`](functional-elements.md#guiscrollcontainer) does not expose this, so you have to set the range yourself with [`gui.ScrollbarOptions`](functional-elements.md#guiscrollbaroptions). [`gui.ScrollableVBox`](layout-elements.md#guiscrollablevbox) already does this for you.
- **Node formspec inventory locations.** The `"current_node"` inventory location refers to the node whose formspec is open. A flow form cannot be the formspec of a node, so use `"nodemeta:X,Y,Z"` to show a node's inventory instead.

## Things Flow Does for You

These formspec elements exist, but flow generates them itself and you cannot write them:

- [`size[]`](https://api.luanti.org/formspec/#sizewhfixed_size): The size of the form is worked out from the elements in it, see [Sizes](common-aspects.md#sizes).
- [`position[]`](https://api.luanti.org/formspec/#positionxy), [`anchor[]`](https://api.luanti.org/formspec/#anchorxy), and [`padding[]`](https://api.luanti.org/formspec/#paddingxy): Use the `window_position`, `window_anchor`, and `window_padding` options of the root element, see [Window Position](experimental.md#window-position).
- [`no_prepend[]`](https://api.luanti.org/formspec/#no_prepend) and [`bgcolor[]`](https://api.luanti.org/formspec/#bgcolorbgcolorfullscreenfbgcolor): Use the [`no_prepend`](experimental.md#no_prepend) option and the [`bgcolor`, `fbgcolor`, and `bg_fullscreen`](experimental.md#bgcolor) options of the root element.
- [`real_coordinates[]`](https://api.luanti.org/formspec/#real_coordinatesbool): Flow always uses the newer coordinate system, where there is no hidden padding or spacing between elements.
- [`container_end[]`](https://api.luanti.org/formspec/#container_end) and [`scroll_container_end[]`](https://api.luanti.org/formspec/#scroll_container_end): Elements inside [`gui.Container`](layout-elements.md#guicontainer) and [`gui.ScrollContainer`](functional-elements.md#guiscrollcontainer) are written inside the table.
- [`formspec_version[]`](https://api.luanti.org/formspec/#formspec_versionversion): Flow always uses formspec version 7.

## Newer Luanti Features

Because flow always uses formspec version 7 (Luanti 5.8, see [Formspec Versions and Luanti Releases](#formspec-versions-and-luanti-releases)), features that were added in newer versions may not work, even if the missing element or parameter is not listed above. This includes the area label (version 9), floating-point animation frames in `gui.Model` (version 10), and the `halign` and `valign` styles of [fields and text areas](styling.md#fields-and-text-areas) (version 11), and the [`editable` style](styling.md#read-only-elements-editable) of checkboxes, dropdowns, and fields (version 12, the only addition in that version). Formspec versions are described in the "Formspec Version History" section of the Luanti API documentation.

!!! note "Style properties are not checked"
    Flow does not check the formspec version when it writes [style properties](styling.md#property-reference). A property such as `halign`, `valign`, or `editable` is put in the `style[]` or `style_type[]` element exactly as you gave it, and is not removed or changed.

The version that flow declares (7) does not stop a newer feature from working. In the current Luanti client source, the client does not compare the form's version with the version a feature was added in. It only asks whether the client itself knows the feature. So `halign` and `valign` work for players on Luanti 5.17 or newer, `editable` works on Luanti 5.18 or newer, and the area label (an extra parameter of `label[]`) is accepted by clients that know it, all from a form that says version 7.

What happens on a client that is too old depends on the feature. In the current source, a style property that the client does not know is skipped and the other properties of the same `style[]` still apply. An element with more parameters than the client knows is not drawn at all, and the client logs an error. Clients older than the current source were not checked.

### Formspec Versions and Luanti Releases

| Formspec version | Luanti release | Notable additions |
| ---------------- | -------------- | ----------------- |
| 2                | 5.1.0          | Real coordinates always on, `background9[]` |
| 3                | 5.2.0          | Draw order follows definition order, `scroll_container[]` |
| 4                | 5.4.0          | Dropdown index events |
| 5                | 5.5.0          | `padding[]` |
| 6                | 5.6.0          | Nine-slice images, `animated_image[]` |
| 7                | 5.8.0          | Focused button state, `field_enter_after_edit[]` (the version flow uses) |
| 8                | 5.10.0         | Scroll container content padding |
| 9                | 5.12.0         | `allow_close[]`, area `label[]` |
| 10               | 5.13.0         | Floating-point `model[]` frames |
| 11               | 5.17.0         | `hypertip[]`, text alignment styles |
| 12               | 5.18.0         | `editable` style |

## Scrollbar Textures Do Not Work

!!! warning "Do not use scrollbar textures"
    `scrollbar_bg`, `slider`, `arrow_up`, and `arrow_down` should not be used. Flow accepts them, but Luanti has no such parameters, and on Luanti 5.8 and newer a scrollbar that sets any of them is not shown at all. They are parameters of [`gui.Scrollbar`](functional-elements.md#guiscrollbar).

Flow (through formspec_ast) writes the four textures as one comma-separated sixth parameter after `value`, leaving the ones you did not set empty. Luanti's `scrollbar[]` takes exactly five parameters. It only tolerates extra parameters when the form's formspec version is newer than the highest version the client supports, and flow always uses version 7:

| Luanti version | Highest formspec version | Result |
| -------------- | ------------------------ | ------ |
| 5.6 and 5.7 | 6 | The extra parameter is ignored and the scrollbar is shown with its normal look. |
| 5.8 and newer | 7 or higher | The scrollbar is rejected and not shown, and an error is logged. |

The rejection was confirmed in-game with a `gui.Scrollbar` that set all four textures and one that set only `slider`. A scrollbar without textures next to them was shown normally.

Sources (Luanti source code):

- `GUIFormSpecMenu::parseScrollBar` requires between 5 and 5 parameters, and nothing in `guiFormSpecMenu.cpp` reads the textures: [5.8.0](https://github.com/luanti-org/luanti/blob/5.8.0/src/gui/guiFormSpecMenu.cpp), [5.7.0](https://github.com/luanti-org/luanti/blob/5.7.0/src/gui/guiFormSpecMenu.cpp), [master](https://github.com/luanti-org/luanti/blob/master/src/gui/guiFormSpecMenu.cpp).
- `GUIFormSpecMenu::precheckElement` in the same file accepts extra parameters only when `m_formspec_version > FORMSPEC_API_VERSION`, and otherwise logs `Invalid <element> element(<count>)` and skips the element.
- `FORMSPEC_API_VERSION` is 6 in [5.7.0](https://github.com/luanti-org/luanti/blob/5.7.0/src/network/networkprotocol.h), 7 in [5.8.0](https://github.com/luanti-org/luanti/blob/5.8.0/src/network/networkprotocol.h), and 12 in [master](https://github.com/luanti-org/luanti/blob/master/src/network/networkprotocol.cpp).
- The [formspec documentation](https://api.luanti.org/formspec/) lists `scrollbar[]` with five parameters: position, size, orientation, name, and value.
