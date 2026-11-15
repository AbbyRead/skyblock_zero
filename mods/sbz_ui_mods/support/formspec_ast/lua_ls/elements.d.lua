---@meta

-- AST node definitions. Derived from elements.lua.

---@alias formspec_ast.NodeType
---| '"anchor"'
---| '"animated_image"'
---| '"background"'
---| '"background9"'
---| '"bgcolor"'
---| '"box"'
---| '"button"'
---| '"button_exit"'
---| '"button_url"'
---| '"button_url_exit"'
---| '"checkbox"'
---| '"container"'
---| '"dropdown"'
---| '"field"'
---| '"field_close_on_enter"'
---| '"field_enter_after_edit"'
---| '"formspec_version"'
---| '"hypertext"'
---| '"image"'
---| '"image_button"'
---| '"image_button_exit"'
---| '"item_image"'
---| '"item_image_button"'
---| '"label"'
---| '"list"'
---| '"listcolors"'
---| '"listring"'
---| '"model"'
---| '"no_prepend"'
---| '"padding"'
---| '"position"'
---| '"pwdfield"'
---| '"real_coordinates"'
---| '"scroll_container"'
---| '"scrollbar"'
---| '"scrollbaroptions"'
---| '"set_focus"'
---| '"size"'
---| '"style"'
---| '"style_type"'
---| '"tabheader"'
---| '"table"'
---| '"tablecolumns"'
---| '"tableoptions"'
---| '"textarea"'
---| '"textlist"'
---| '"tooltip"'
---| '"vertlabel"'

---Base of every AST node.
---@class formspec_ast.NodeBase
---@field type string Element type.

---Array of child nodes, shared by trees and container nodes.
---@class formspec_ast.NodeList
---@field type? string Set when the list is a container node.
---@field [integer] formspec_ast.Node

---Root of an AST. Parsing and flattening always set `formspec_version`.<br>
---Unparsing treats a missing version as `1`.
---@class formspec_ast.Tree: formspec_ast.NodeList
---@field formspec_version? number Formspec version, `1` by default.

---Node returned by custom handlers when the type is not a known element.
---@class formspec_ast.CustomNode
---@field type string

---Node of any known element type. Discriminate on the `type` field.
---@alias formspec_ast.Node
---| formspec_ast.Node.anchor
---| formspec_ast.Node.animated_image
---| formspec_ast.Node.background
---| formspec_ast.Node.background9
---| formspec_ast.Node.bgcolor
---| formspec_ast.Node.box
---| formspec_ast.Node.button
---| formspec_ast.Node.button_exit
---| formspec_ast.Node.button_url
---| formspec_ast.Node.button_url_exit
---| formspec_ast.Node.checkbox
---| formspec_ast.Node.container
---| formspec_ast.Node.dropdown
---| formspec_ast.Node.field
---| formspec_ast.Node.field_close_on_enter
---| formspec_ast.Node.field_enter_after_edit
---| formspec_ast.Node.formspec_version
---| formspec_ast.Node.hypertext
---| formspec_ast.Node.image
---| formspec_ast.Node.image_button
---| formspec_ast.Node.image_button_exit
---| formspec_ast.Node.item_image
---| formspec_ast.Node.item_image_button
---| formspec_ast.Node.label
---| formspec_ast.Node.list
---| formspec_ast.Node.listcolors
---| formspec_ast.Node.listring
---| formspec_ast.Node.model
---| formspec_ast.Node.no_prepend
---| formspec_ast.Node.padding
---| formspec_ast.Node.position
---| formspec_ast.Node.pwdfield
---| formspec_ast.Node.real_coordinates
---| formspec_ast.Node.scroll_container
---| formspec_ast.Node.scrollbar
---| formspec_ast.Node.scrollbaroptions
---| formspec_ast.Node.set_focus
---| formspec_ast.Node.size
---| formspec_ast.Node.style
---| formspec_ast.Node.style_type
---| formspec_ast.Node.tabheader
---| formspec_ast.Node.table
---| formspec_ast.Node.tablecolumns
---| formspec_ast.Node.tableoptions
---| formspec_ast.Node.textarea
---| formspec_ast.Node.textlist
---| formspec_ast.Node.tooltip
---| formspec_ast.Node.vertlabel

---`anchor[<X>,<Y>]`
---@class formspec_ast.Node.anchor: formspec_ast.NodeBase
---@field type "anchor"
---@field x number X position.
---@field y number Y position.

---`animated_image[<X>,<Y>;<W>,<H>;<name>;<texture name>;<frame count>;<frame duration>;<frame start>;<middle>]`
---@class formspec_ast.Node.animated_image: formspec_ast.NodeBase
---@field type "animated_image"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field name string Element name, reported back in submitted fields.
---@field texture_name string Texture name.
---@field frame_count number Number of frames.
---@field frame_duration number Frame duration in ms.
---@field frame_start? number Index of the first frame.
---@field middle_x? number Nine-slice left/right inset.
---@field middle_y? number Nine-slice top/bottom inset.
---@field middle_x2? number Nine-slice right inset.
---@field middle_y2? number Nine-slice bottom inset.

---`background[<X>,<Y>;<W>,<H>;<texture name>;<auto_clip>]`
---@class formspec_ast.Node.background: formspec_ast.NodeBase
---@field type "background"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field texture_name string Texture name.
---@field auto_clip? boolean Clip the background to the formspec area.

---`background9[<X>,<Y>;<W>,<H>;<texture name>;<auto_clip>;<middle>]`
---@class formspec_ast.Node.background9: formspec_ast.NodeBase
---@field type "background9"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field texture_name string Texture name.
---@field auto_clip? boolean Clip the background to the formspec area.
---@field middle_x number Nine-slice left/right inset.
---@field middle_y? number Nine-slice top/bottom inset.
---@field middle_x2? number Nine-slice right inset.
---@field middle_y2? number Nine-slice bottom inset.

---`bgcolor[<color>;<fullscreen>;<fbgcolor>]`
---@class formspec_ast.Node.bgcolor: formspec_ast.NodeBase
---@field type "bgcolor"
---@field bgcolor string Background color (ColorString).
---@field fullscreen? boolean|"both"|"neither" Apply to the whole screen. May be `both` or `neither`.
---@field fbgcolor? string Fullscreen background color (ColorString).

---`box[<X>,<Y>;<W>,<H>;<color>]`
---@class formspec_ast.Node.box: formspec_ast.NodeBase
---@field type "box"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field color string Fill color (ColorString).

---`button[<X>,<Y>;<W>,<H>;<name>;<label>]`
---@class formspec_ast.Node.button: formspec_ast.NodeBase
---@field type "button"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field name string Element name, reported back in submitted fields.
---@field label string Text label.

---`button_exit[<X>,<Y>;<W>,<H>;<name>;<label>]`
---@class formspec_ast.Node.button_exit: formspec_ast.NodeBase
---@field type "button_exit"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field name string Element name, reported back in submitted fields.
---@field label string Text label.

---`button_url[<X>,<Y>;<W>,<H>;<name>;<label>;<url>]`
---@class formspec_ast.Node.button_url: formspec_ast.NodeBase
---@field type "button_url"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field name string Element name, reported back in submitted fields.
---@field label string Text label.
---@field url string URL to open.

---`button_url_exit[<X>,<Y>;<W>,<H>;<name>;<label>;<url>]`
---@class formspec_ast.Node.button_url_exit: formspec_ast.NodeBase
---@field type "button_url_exit"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field name string Element name, reported back in submitted fields.
---@field label string Text label.
---@field url string URL to open.

---`checkbox[<X>,<Y>;<name>;<label>;<selected>]`
---@class formspec_ast.Node.checkbox: formspec_ast.NodeBase
---@field type "checkbox"
---@field x number X position.
---@field y number Y position.
---@field name string Element name, reported back in submitted fields.
---@field label string Text label.
---@field selected? boolean Initially selected.

---`container[<X>,<Y>] ... container_end[]`
---
---Holds child nodes in its array part. Offsets children by `x`, `y`.
---@class formspec_ast.Node.container: formspec_ast.NodeBase, formspec_ast.NodeList
---@field type "container"
---@field x number X position.
---@field y number Y position.

---`dropdown[<X>,<Y>;<W>,<H>;<name>;<item 1>,<item 2>,...;<selected idx>;<index event>]`
---@class formspec_ast.Node.dropdown: formspec_ast.NodeBase
---@field type "dropdown"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h? number Height.
---@field name string Element name, reported back in submitted fields.
---@field items string[] List entries.
---@field selected_idx number Selected entry (1-based).
---@field index_event? boolean Send the index instead of the text on change.
---@field item? string[] Legacy name accepted when unparsing.

---`field[<X>,<Y>;<W>,<H>;<name>;<label>;<default>]`<br>`field[<name>;<label>;<default>]`
---@class formspec_ast.Node.field: formspec_ast.NodeBase
---@field type "field"
---@field x? number X position.
---@field y? number Y position.
---@field w? number Width.
---@field h? number Height.
---@field name string Element name, reported back in submitted fields.
---@field label string Text label.
---@field default string Default text.

---`field_close_on_enter[<name>;<close_on_enter>]`
---@class formspec_ast.Node.field_close_on_enter: formspec_ast.NodeBase
---@field type "field_close_on_enter"
---@field name string Element name, reported back in submitted fields.
---@field close_on_enter? boolean Close the formspec on Enter.

---`field_enter_after_edit[<name>;<enter_after_edit>]`
---@class formspec_ast.Node.field_enter_after_edit: formspec_ast.NodeBase
---@field type "field_enter_after_edit"
---@field name string Element name, reported back in submitted fields.
---@field enter_after_edit? boolean Send the field on Enter after editing.

---`formspec_version[<version>]`
---
---Lifted into `Tree.formspec_version` by the parser.
---@class formspec_ast.Node.formspec_version: formspec_ast.NodeBase
---@field type "formspec_version"
---@field version number Formspec version number.

---`hypertext[<X>,<Y>;<W>,<H>;<name>;<text>]`
---@class formspec_ast.Node.hypertext: formspec_ast.NodeBase
---@field type "hypertext"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field name string Element name, reported back in submitted fields.
---@field text string Hypertext markup.

---`image[<X>,<Y>;<W>,<H>;<texture name>;<middle>]`
---@class formspec_ast.Node.image: formspec_ast.NodeBase
---@field type "image"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field texture_name string Texture name.
---@field middle_x? number Nine-slice left/right inset.
---@field middle_y? number Nine-slice top/bottom inset.
---@field middle_x2? number Nine-slice right inset.
---@field middle_y2? number Nine-slice bottom inset.

---`image_button[<X>,<Y>;<W>,<H>;<texture name>;<name>;<label>;<noclip>;<drawborder>;<pressed texture name>]`
---@class formspec_ast.Node.image_button: formspec_ast.NodeBase
---@field type "image_button"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field texture_name string Texture name.
---@field name string Element name, reported back in submitted fields.
---@field label string Text label.
---@field noclip? boolean Draw outside the formspec bounds.
---@field drawborder? boolean Draw the button border.
---@field pressed_texture_name? string Texture name while pressed.

---`image_button_exit[<X>,<Y>;<W>,<H>;<texture name>;<name>;<label>]`
---@class formspec_ast.Node.image_button_exit: formspec_ast.NodeBase
---@field type "image_button_exit"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field texture_name string Texture name.
---@field name string Element name, reported back in submitted fields.
---@field label string Text label.
---@field noclip? boolean Draw outside the formspec bounds.
---@field drawborder? boolean Draw the button border.
---@field pressed_texture_name? string Texture name while pressed.

---`item_image[<X>,<Y>;<W>,<H>;<item name>]`
---@class formspec_ast.Node.item_image: formspec_ast.NodeBase
---@field type "item_image"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field item_name string Item name.

---`item_image_button[<X>,<Y>;<W>,<H>;<item name>;<name>;<label>]`
---@class formspec_ast.Node.item_image_button: formspec_ast.NodeBase
---@field type "item_image_button"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field item_name string Item name.
---@field name string Element name, reported back in submitted fields.
---@field label string Text label.

---`label[<X>,<Y>;<label>]`
---@class formspec_ast.Node.label: formspec_ast.NodeBase
---@field type "label"
---@field x number X position.
---@field y number Y position.
---@field label string Text label.

---`list[<inventory location>;<list name>;<X>,<Y>;<W>,<H>;<starting item index>]`
---@class formspec_ast.Node.list: formspec_ast.NodeBase
---@field type "list"
---@field inventory_location "current_player"|"current_node"|string Inventory location, e.g. `current_player` or `nodemeta:x,y,z`.
---@field list_name string Inventory list name.
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field starting_item_index? number Index of the first displayed slot.

---`listcolors[<slot_bg_normal>;<slot_bg_hover>;<slot_border>;<tooltip_bgcolor>;<tooltip_fontcolor>]`
---@class formspec_ast.Node.listcolors: formspec_ast.NodeBase
---@field type "listcolors"
---@field slot_bg_normal string Slot background color.
---@field slot_bg_hover string Hovered slot background color.
---@field slot_border? string Slot border color.
---@field tooltip_bgcolor? string Tooltip background color.
---@field tooltip_fontcolor? string Tooltip font color.

---`listring[<inventory location>;<list name>] or listring[]`
---
---Without fields, refers to the last list used.
---@class formspec_ast.Node.listring: formspec_ast.NodeBase
---@field type "listring"
---@field inventory_location? "current_player"|"current_node"|string Inventory location, e.g. `current_player` or `nodemeta:x,y,z`.
---@field list_name? string Inventory list name.

---`model[<X>,<Y>;<W>,<H>;<name>;<mesh>;<textures>;<rotation>;<continuous>;<mouse control>;<frame loop range>;<animation speed>]`
---@class formspec_ast.Node.model: formspec_ast.NodeBase
---@field type "model"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field name string Element name, reported back in submitted fields.
---@field mesh string Mesh file name.
---@field textures string[] Texture names.
---@field rotation_x? number Initial X rotation.
---@field rotation_y? number Initial Y rotation.
---@field continuous? boolean Rotate continuously.
---@field mouse_control? boolean Allow rotation by mouse.
---@field frame_loop_begin? number First frame of the loop.
---@field frame_loop_end? number Last frame of the loop.
---@field animation_speed? number Animation speed.

---`no_prepend[]`
---@class formspec_ast.Node.no_prepend: formspec_ast.NodeBase
---@field type "no_prepend"

---`padding[<X>,<Y>]`
---@class formspec_ast.Node.padding: formspec_ast.NodeBase
---@field type "padding"
---@field x number X position.
---@field y number Y position.

---`position[<X>,<Y>]`
---@class formspec_ast.Node.position: formspec_ast.NodeBase
---@field type "position"
---@field x number X position.
---@field y number Y position.

---`pwdfield[<X>,<Y>;<W>,<H>;<name>;<label>]`
---@class formspec_ast.Node.pwdfield: formspec_ast.NodeBase
---@field type "pwdfield"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field name string Element name, reported back in submitted fields.
---@field label string Text label.

---`real_coordinates[<bool>]`
---@class formspec_ast.Node.real_coordinates: formspec_ast.NodeBase
---@field type "real_coordinates"
---@field bool? boolean Enable real coordinates.

---`scroll_container[<X>,<Y>;<W>,<H>;<scrollbar name>;<orientation>;<scroll factor>] ... scroll_container_end[]`
---
---Holds child nodes in its array part. Not removed by `flatten()`.
---@class formspec_ast.Node.scroll_container: formspec_ast.NodeBase, formspec_ast.NodeList
---@field type "scroll_container"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field scrollbar_name string Name of the scrollbar controlling this container.
---@field orientation "vertical"|"horizontal"|string Orientation, `vertical` or `horizontal`.
---@field scroll_factor? number Scroll speed multiplier.

---`scrollbar[<X>,<Y>;<W>,<H>;<orientation>;<name>;<value>]`
---@class formspec_ast.Node.scrollbar: formspec_ast.NodeBase
---@field type "scrollbar"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field orientation "vertical"|"horizontal"|string Orientation, `vertical` or `horizontal`.
---@field name string Element name, reported back in submitted fields.
---@field value number Scrollbar position.
---@field scrollbar_bg? string Scrollbar background texture.
---@field slider? string Slider texture.
---@field arrow_up? string Up arrow texture.
---@field arrow_down? string Down arrow texture.

---`scrollbaroptions[opt1;opt2;...]`
---@class formspec_ast.Node.scrollbaroptions: formspec_ast.NodeBase
---@field type "scrollbaroptions"
---@field opts table<string, string> Option names and values.

---`set_focus[<name>;<force>]`
---@class formspec_ast.Node.set_focus: formspec_ast.NodeBase
---@field type "set_focus"
---@field name string Element name, reported back in submitted fields.
---@field force? boolean Force focus.

---`size[<W>,<H>,<fixed_size>]`
---
---Single-argument form is `invsize`-compatible.
---@class formspec_ast.Node.size: formspec_ast.NodeBase
---@field type "size"
---@field w number Width.
---@field h number Height.
---@field fixed_size? boolean Do not scale the formspec to fit the screen.

---`style[<selector 1>,<selector 2>,...;<prop1>;<prop2>;...]`
---
---Parsing always yields `selectors`. Unparsing also accepts legacy `name`.
---@class formspec_ast.Node.style: formspec_ast.NodeBase
---@field type "style"
---@field selectors? string[] Element names or types to style.
---@field props table<string, string> Style properties.
---@field name? string Legacy single selector, accepted when unparsing.

---`style_type[<selector 1>,<selector 2>,...;<prop1>;<prop2>;...]`
---@class formspec_ast.Node.style_type: formspec_ast.NodeBase
---@field type "style_type"
---@field selectors? string[] Element names or types to style.
---@field props table<string, string> Style properties.
---@field name? string Legacy single selector, accepted when unparsing.

---`tabheader[<X>,<Y>;<H>;<name>;<caption 1>,<caption 2>,...;<current_tab>;<transparent>;<draw_border>]`
---@class formspec_ast.Node.tabheader: formspec_ast.NodeBase
---@field type "tabheader"
---@field x number X position.
---@field y number Y position.
---@field h? number Height.
---@field name string Element name, reported back in submitted fields.
---@field captions string[] Tab captions.
---@field current_tab number Selected tab (1-based).
---@field transparent? boolean Draw without a background.
---@field draw_border? boolean Draw a border.
---@field w? number Width.
---@field caption? string[] Legacy name accepted when unparsing.

---`table[<X>,<Y>;<W>,<H>;<name>;<cell 1>,<cell 2>,...,<cell n>;<selected idx>]`
---@class formspec_ast.Node.table: formspec_ast.NodeBase
---@field type "table"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field name string Element name, reported back in submitted fields.
---@field cells string[] Cell values.
---@field selected_idx number Selected entry (1-based).

---`tablecolumns[<type 1>,<opt 1a>,<opt 1b>,...;<type 2>,<opt 2a>,<opt 2b>;...]`
---
---Column definitions live in the field named after the element type.
---@class formspec_ast.Node.tablecolumns: formspec_ast.NodeBase
---@field type "tablecolumns"
---@field tablecolumns formspec_ast.TableColumn[]

---`tableoptions[<opt 1>;<opt 2>;...]`
---@class formspec_ast.Node.tableoptions: formspec_ast.NodeBase
---@field type "tableoptions"
---@field opts table<string, string> Option names and values.

---`textarea[<X>,<Y>;<W>,<H>;<name>;<label>;<default>]`
---@class formspec_ast.Node.textarea: formspec_ast.NodeBase
---@field type "textarea"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field name string Element name, reported back in submitted fields.
---@field label string Text label.
---@field default string Default text.

---`textlist[<X>,<Y>;<W>,<H>;<name>;<item 1>,<item 2>,...;<selected idx>;<transparent>]`
---@class formspec_ast.Node.textlist: formspec_ast.NodeBase
---@field type "textlist"
---@field x number X position.
---@field y number Y position.
---@field w number Width.
---@field h number Height.
---@field name string Element name, reported back in submitted fields.
---@field listelems string[] List entries.
---@field selected_idx? number Selected entry (1-based).
---@field transparent? boolean Draw without a background.
---@field listelem? string[] Legacy name accepted when unparsing.

---`tooltip[<X>,<Y>;<W>,<H>;<tooltip_text>;<bgcolor>;<fontcolor>]`<br>`tooltip[<gui_element_name>;<tooltip_text>;<bgcolor>;<fontcolor>]`
---@class formspec_ast.Node.tooltip: formspec_ast.NodeBase
---@field type "tooltip"
---@field x? number X position.
---@field y? number Y position.
---@field w? number Width.
---@field h? number Height.
---@field tooltip_text string Tooltip text.
---@field bgcolor? string Background color (ColorString).
---@field fontcolor? string Font color (ColorString).
---@field gui_element_name? string Name of the element to attach the tooltip to.

---`vertlabel[<X>,<Y>;<label>]`
---@class formspec_ast.Node.vertlabel: formspec_ast.NodeBase
---@field type "vertlabel"
---@field x number X position.
---@field y number Y position.
---@field label string Text label.

---One column of a `tablecolumns` element.
---@class formspec_ast.TableColumn
---@field type string Column type, e.g. `text` or `image`.
---@field opts table<string, string> Column options.

-- Types describing the elements.lua template format.

---Value type name used in templates. `...` marks a variable-length tail.
---@alias formspec_ast.TemplateType
---| '"number"'
---| '"string"'
---| '"boolean"'
---| '"fullscreen"'
---| '"table"'
---| '"null"'

---Leaf of a template: `{name, type}`, or `{item, "..."}` for repetition.
---@class formspec_ast.TemplateItem
---@field [1] string|formspec_ast.TemplateItem|formspec_ast.Template
---@field [2] formspec_ast.TemplateType|'"..."'

---Ordered list of items, nested for coordinate pairs and repeated groups.
---@class formspec_ast.Template
---@field [integer] formspec_ast.TemplateItem|formspec_ast.Template

---Custom parse function stored in the registry by `register_element()`.
---@alias formspec_ast.TemplateFunc fun(raw: formspec_ast.RawElement): formspec_ast.Node|formspec_ast.Node[]

---Element type to list of accepted templates or parse functions (tried in
---order). Entries are `formspec_ast.Template` or `formspec_ast.TemplateFunc`.
---@alias formspec_ast.ElementRegistry table<string, any[]>
