---@meta widgets

-- Widget (element) definitions for flow.widgets.

---Any table accepted as an element. Build elements with `flow.widgets`.
---@alias flow.Node
---| flow.Widget.AnimatedImage
---| flow.Widget.Background
---| flow.Widget.Background9
---| flow.Widget.Bgcolor
---| flow.Widget.Box
---| flow.Widget.Button
---| flow.Widget.ButtonExit
---| flow.Widget.ButtonURL
---| flow.Widget.ButtonUrlExit
---| flow.Widget.Checkbox
---| flow.Widget.Container
---| flow.Widget.Dropdown
---| flow.Widget.Field
---| flow.Widget.FieldCloseOnEnter
---| flow.Widget.FieldEnterAfterEdit
---| flow.Widget.Hypertext
---| flow.Widget.Image
---| flow.Widget.ImageButton
---| flow.Widget.ImageButtonExit
---| flow.Widget.ItemImage
---| flow.Widget.ItemImageButton
---| flow.Widget.Label
---| flow.Widget.List
---| flow.Widget.Listcolors
---| flow.Widget.Listring
---| flow.Widget.Model
---| flow.Widget.Pwdfield
---| flow.Widget.ScrollContainer
---| flow.Widget.Scrollbar
---| flow.Widget.ScrollbarOptions
---| flow.Widget.SetFocus
---| flow.Widget.Style
---| flow.Widget.StyleType
---| flow.Widget.Tabheader
---| flow.Widget.Table
---| flow.Widget.TableColumns
---| flow.Widget.TableOptions
---| flow.Widget.Textarea
---| flow.Widget.Textlist
---| flow.Widget.Tooltip
---| flow.Widget.Vertlabel
---| flow.Widget.VBox
---| flow.Widget.HBox
---| flow.Widget.Stack
---| flow.Widget.Padding
---| flow.Widget.Spacer
---| flow.Widget.ScrollableVBox
---| flow.Widget.PaginatedVBox
---| flow.Widget.Flow
---| flow.DynamicNode

---Element with a `type` chosen at runtime, such as `{type = "label", ...}`.
---@class flow.DynamicNode: flow.NodeBase
---@field type string
---@field [integer] flow.Node

---Picture that plays an animation. The texture holds all frames stacked vertically.
---@class flow.Widget.AnimatedImage: flow.NodeBase
---@field type? "animated_image"
---@field w number Width.
---@field h number Height.
---@field name? string Element name. Assigned automatically if unset.
---@field texture_name string Texture name.
---@field frame_count number Number of frames.
---@field frame_duration number Frame duration in ms.
---@field frame_start? number Index of the first frame.
---@field middle_x? number Nine-slice left/right inset.
---@field middle_y? number Nine-slice top/bottom inset.
---@field middle_x2? number Nine-slice right inset.
---@field middle_y2? number Nine-slice bottom inset.

---Picture drawn behind all other elements. Prefer `bgimg` on a container.
---@class flow.Widget.Background: flow.NodeBase
---@field type? "background"
---@field w? number Width (automatic if unset).
---@field h? number Height (automatic if unset).
---@field texture_name string Texture name.
---@field auto_clip? boolean Clip to the form, ignoring `w` and `h`.

---Nine-slice picture drawn behind all other elements.
---@class flow.Widget.Background9: flow.NodeBase
---@field type? "background9"
---@field w? number Width (automatic if unset).
---@field h? number Height (automatic if unset).
---@field texture_name string Texture name.
---@field auto_clip? boolean Clip to the form, ignoring `w` and `h`.
---@field middle_x number Nine-slice left/right inset.
---@field middle_y? number Nine-slice top/bottom inset.
---@field middle_x2? number Nine-slice right inset.
---@field middle_y2? number Nine-slice bottom inset.

---Background colours of the form. Prefer the options of the root element.
---@class flow.Widget.Bgcolor: flow.NodeBase
---@field type? "bgcolor"
---@field bgcolor string Background color (ColorString).
---@field fullscreen? boolean|"both"|"neither" Apply to the whole screen. May be `both` or `neither`.
---@field fbgcolor? string Fullscreen background color (ColorString).

---Solid rectangle of one colour. Set `w` and `h`.
---@class flow.Widget.Box: flow.NodeBase
---@field type? "box"
---@field w? number Width (automatic if unset).
---@field h? number Height (automatic if unset).
---@field color string Fill color (ColorString).

---Clickable button. Sized to fit its label if `w` and `h` are unset.
---@class flow.Widget.Button: flow.NodeBase
---@field type? "button"
---@field w? number Width (automatic if unset).
---@field h? number Height (automatic if unset).
---@field name? string Element name. Assigned automatically if unset.
---@field label? string Text label.

---Button that also closes the form.
---@class flow.Widget.ButtonExit: flow.NodeBase
---@field type? "button_exit"
---@field w? number Width (automatic if unset).
---@field h? number Height (automatic if unset).
---@field name? string Element name. Assigned automatically if unset.
---@field label? string Text label.

---Button that offers to open `url` in a web browser.
---@class flow.Widget.ButtonURL: flow.NodeBase
---@field type? "button_url"
---@field w? number Width (automatic if unset).
---@field h? number Height (automatic if unset).
---@field name? string Element name. Assigned automatically if unset.
---@field label? string Text label.
---@field url string URL to open.

---Button that offers to open `url` in a web browser and closes the form.
---@class flow.Widget.ButtonUrlExit: flow.NodeBase
---@field type? "button_url_exit"
---@field w? number Width (automatic if unset).
---@field h? number Height (automatic if unset).
---@field name? string Element name. Assigned automatically if unset.
---@field label? string Text label.
---@field url string URL to open.

---Tick box. `ctx.form[name]` is a boolean.
---@class flow.Widget.Checkbox: flow.NodeBase
---@field type? "checkbox"
---@field name? string Element name. The value is stored in `ctx.form[name]`.
---@field label? string Text label.
---@field selected? boolean Initially selected.

---Group of elements positioned by hand with `x` and `y`.
---@class flow.Widget.Container: flow.ContainerBase
---@field type? "container"
---@field w? number Width. Measured from the content if unset.
---@field h? number Height. Measured from the content if unset.
---@field [integer] flow.Node|formspec_ast.Node

---Drop-down list. `ctx.form[name]` is the selected item's text, or its number with `index_event`.
---@class flow.Widget.Dropdown: flow.NodeBase
---@field type? "dropdown"
---@field w? number Width (automatic if unset).
---@field h? number Height (automatic if unset).
---@field name? string Element name. The value is stored in `ctx.form[name]`.
---@field items string[] List entries.
---@field selected_idx? number Selected entry (1-based).
---@field index_event? boolean Store the item number in `ctx.form` instead of its text.

---Single-line text input. `ctx.form[name]` is the text.
---@class flow.Widget.Field: flow.NodeBase
---@field type? "field"
---@field w? number Width (automatic if unset).
---@field h? number Height (automatic if unset).
---@field name? string Element name. The value is stored in `ctx.form[name]`.
---@field label? string Text label.
---@field default? string Default text.
---@field on_key_enter? flow.EventCallback Called when Enter is pressed.
---@field close_on_enter? boolean Close the form when Enter is pressed.
---@field enter_after_edit? boolean Submit the field after editing on mobile.

---Set whether Enter closes the form for a field. Prefer `Field.close_on_enter`.
---@class flow.Widget.FieldCloseOnEnter: flow.NodeBase
---@field type? "field_close_on_enter"
---@field name? string Element name. Assigned automatically if unset.
---@field close_on_enter? boolean Close the form on Enter.

---Experimental and Android only. Prefer `Field.enter_after_edit`.
---@class flow.Widget.FieldEnterAfterEdit: flow.NodeBase
---@field type? "field_enter_after_edit"
---@field name? string Element name. Assigned automatically if unset.
---@field enter_after_edit? boolean Send the field on Enter after editing.

---Formatted text with links, written in a markup language.
---@class flow.Widget.Hypertext: flow.NodeBase
---@field type? "hypertext"
---@field w number Width.
---@field h number Height.
---@field name? string Element name. The value is stored in `ctx.form[name]`.
---@field text string Hypertext markup.

---Picture stretched to `w` by `h`.
---@class flow.Widget.Image: flow.NodeBase
---@field type? "image"
---@field w number Width.
---@field h number Height.
---@field texture_name string Texture name.
---@field middle_x? number Nine-slice left/right inset.
---@field middle_y? number Nine-slice top/bottom inset.
---@field middle_x2? number Nine-slice right inset.
---@field middle_y2? number Nine-slice bottom inset.

---Button drawn as a picture.
---@class flow.Widget.ImageButton: flow.NodeBase
---@field type? "image_button"
---@field w number Width.
---@field h number Height.
---@field texture_name string Texture name.
---@field name? string Element name. Assigned automatically if unset.
---@field label? string Text label.
---@field noclip? boolean Draw outside the form.
---@field drawborder? boolean Draw the button border.
---@field pressed_texture_name? string Texture name while pressed.

---Picture button that also closes the form.
---@class flow.Widget.ImageButtonExit: flow.NodeBase
---@field type? "image_button_exit"
---@field w number Width.
---@field h number Height.
---@field texture_name string Texture name.
---@field name? string Element name. Assigned automatically if unset.
---@field label? string Text label.
---@field noclip? boolean Draw outside the form.
---@field drawborder? boolean Draw the button border.
---@field pressed_texture_name? string Texture name while pressed.

---Inventory picture of an item or node.
---@class flow.Widget.ItemImage: flow.NodeBase
---@field type? "item_image"
---@field w number Width.
---@field h number Height.
---@field item_name string Item name.

---Button that shows the inventory picture of an item or node.
---@class flow.Widget.ItemImageButton: flow.NodeBase
---@field type? "item_image_button"
---@field w number Width.
---@field h number Height.
---@field item_name string Item name.
---@field name? string Element name. Assigned automatically if unset.
---@field label? string Text label.

---Text without automatic line breaks. Use `\n` for new lines.
---@class flow.Widget.Label: flow.NodeBase
---@field type? "label"
---@field label string Text label.

---Grid of inventory slots showing one inventory list.
---@class flow.Widget.List: flow.NodeBase
---@field type? "list"
---@field inventory_location "current_player"|"current_node"|string Inventory location, e.g. `current_player` or `nodemeta:x,y,z`.
---@field list_name string Inventory list name.
---@field w number Width.
---@field h number Height.
---@field starting_item_index? number Index of the first displayed slot. Starts at 0.

---Colours of inventory slots. Invisible, place before the lists.
---@class flow.Widget.Listcolors: flow.NodeBase
---@field type? "listcolors"
---@field slot_bg_normal string Slot background color.
---@field slot_bg_hover string Hovered slot background color.
---@field slot_border? string Slot border color.
---@field tooltip_bgcolor? string Tooltip background color.
---@field tooltip_fontcolor? string Tooltip font color.

---Add a list to the shift-click ring. With no fields, adds the last two lists.
---@class flow.Widget.Listring: flow.NodeBase
---@field type? "listring"
---@field inventory_location? "current_player"|"current_node"|string Inventory location, e.g. `current_player` or `nodemeta:x,y,z`.
---@field list_name? string Inventory list name.

---3D model that the player can rotate.
---@class flow.Widget.Model: flow.NodeBase
---@field type? "model"
---@field w number Width.
---@field h number Height.
---@field name? string Element name. Assigned automatically if unset.
---@field mesh string Mesh file name.
---@field textures string[] Texture names.
---@field rotation_x? number Initial X rotation.
---@field rotation_y? number Initial Y rotation.
---@field continuous? boolean Rotate continuously.
---@field mouse_control? boolean Allow rotation by mouse.
---@field frame_loop_begin? number First frame of the loop.
---@field frame_loop_end? number Last frame of the loop.
---@field animation_speed? number Animation speed.

---Single-line text input that hides what is typed.
---@class flow.Widget.Pwdfield: flow.NodeBase
---@field type? "pwdfield"
---@field w? number Width (automatic if unset).
---@field h? number Height (automatic if unset).
---@field name? string Element name. The value is stored in `ctx.form[name]`.
---@field label? string Text label.
---@field on_key_enter? flow.EventCallback Called when Enter is pressed.

---Clipped area whose contents move with a scrollbar. Prefer `ScrollableVBox`.
---@class flow.Widget.ScrollContainer: flow.ContainerBase
---@field type? "scroll_container"
---@field w? number Width, measured from the content if unset (automatic if unset).
---@field h? number Height, measured from the content if unset (automatic if unset).
---@field scrollbar_name string Name of the scrollbar controlling this container.
---@field orientation? "vertical"|"horizontal"|string Orientation, `vertical` or `horizontal`.
---@field scroll_factor? number Scroll speed multiplier.
---@field [integer] flow.Node|formspec_ast.Node

---Slider. `ctx.form[name]` is its position.
---@class flow.Widget.Scrollbar: flow.NodeBase
---@field type? "scrollbar"
---@field w? number Width (automatic if unset).
---@field h? number Height (automatic if unset).
---@field orientation "vertical"|"horizontal"|string Orientation, `vertical` or `horizontal`.
---@field name? string Element name. The value is stored in `ctx.form[name]`.
---@field value? number Scrollbar position.
---@field scrollbar_bg? string Scrollbar background texture.
---@field slider? string Slider texture.
---@field arrow_up? string Up arrow texture.
---@field arrow_down? string Down arrow texture.

---Options for the scrollbars that follow it. Invisible.
---@class flow.Widget.ScrollbarOptions: flow.NodeBase
---@field type? "scrollbaroptions"
---@field opts table<string, string|number> Option names and values; values are converted with `tostring`.

---Give keyboard focus to the element called `name`. Place before it.
---@class flow.Widget.SetFocus: flow.NodeBase
---@field type? "set_focus"
---@field name? string Element name. Assigned automatically if unset.
---@field force? boolean Force focus.

---Style properties for elements with the given names. Invisible.
---@class flow.Widget.Style: flow.NodeBase
---@field type? "style"
---@field selectors? string[] Element names or types to style.
---@field props table<string, string|number|boolean> Style properties.
---@field name? string Legacy single selector.

---Style properties for every element of the given types. Invisible.
---@class flow.Widget.StyleType: flow.NodeBase
---@field type? "style_type"
---@field selectors? string[] Element names or types to style.
---@field props table<string, string|number|boolean> Style properties.
---@field name? string Legacy single selector.

---Row of tabs. `ctx.form[name]` is the selected tab. Set `w` and `h`.
---@class flow.Widget.Tabheader: flow.NodeBase
---@field type? "tabheader"
---@field h? number Height. Set it, flow cannot measure this element.
---@field name? string Element name. The value is stored in `ctx.form[name]`.
---@field captions string[] Tab captions.
---@field current_tab? number Selected tab (1-based).
---@field transparent? boolean Draw without a background.
---@field draw_border? boolean Draw a border.
---@field w? number Width (automatic if unset).

---Scrollable table. `ctx.form[name]` is the selected row. Set `w` and `h`.
---@class flow.Widget.Table: flow.NodeBase
---@field type? "table"
---@field w? number Width (automatic if unset).
---@field h? number Height (automatic if unset).
---@field name? string Element name. The value is stored in `ctx.form[name]`.
---@field cells string[] Cell values.
---@field selected_idx? number Selected entry (1-based).

---Columns of the table that follows it. Invisible.
---@class flow.Widget.TableColumns: flow.NodeBase
---@field type? "tablecolumns"
---@field tablecolumns formspec_ast.TableColumn[]

---Appearance of the table that follows it. Invisible.
---@class flow.Widget.TableOptions: flow.NodeBase
---@field type? "tableoptions"
---@field opts table<string, string|number> Option names and values; values are converted with `tostring`.

---Multi-line text input. Read-only text if `name` is unset.
---@class flow.Widget.Textarea: flow.NodeBase
---@field type? "textarea"
---@field w? number Width (automatic if unset).
---@field h? number Height (automatic if unset).
---@field name? string Element name. The value is stored in `ctx.form[name]`.
---@field label? string Text label.
---@field default? string Default text.

---Scrollable list of text rows. `ctx.form[name]` is the selected row.
---@class flow.Widget.Textlist: flow.NodeBase
---@field type? "textlist"
---@field w? number Width (automatic if unset).
---@field h? number Height (automatic if unset).
---@field name? string Element name. The value is stored in `ctx.form[name]`.
---@field listelems string[] List entries.
---@field selected_idx? number Selected entry (1-based).
---@field transparent? boolean Draw without a background.

---Tooltip (with optional colours) for the element called `gui_element_name`.
---@class flow.Widget.Tooltip: flow.NodeBase
---@field type? "tooltip"
---@field tooltip_text string Tooltip text.
---@field bgcolor? string Background color (ColorString).
---@field fontcolor? string Font color (ColorString).
---@field gui_element_name string Name of the element to attach the tooltip to.

---Text drawn vertically, one letter below the other.
---@class flow.Widget.Vertlabel: flow.NodeBase
---@field type? "vertlabel"
---@field label string Text label.

-- Layout elements.

---Vertical box. Children are stacked top to bottom.<br>
---Does not support `w` and `h`, use `min_w` and `min_h`.
---@class flow.Widget.VBox: flow.BoxBase
---@field type? "vbox"
---@field [integer] flow.Node

---Horizontal box. Children are placed left to right.<br>
---Does not support `w` and `h`, use `min_w` and `min_h`.
---@class flow.Widget.HBox: flow.BoxBase
---@field type? "hbox"
---@field [integer] flow.Node

---Places children on top of each other, expanded in both directions.
---@class flow.Widget.Stack: flow.ContainerBase
---@field type? "stack"
---@field [integer] flow.Node

---Wraps a single child with padding.
---@class flow.Widget.Padding: flow.NodeBase
---@field type? "padding"
---@field [1] flow.Node

---Flexible space that expands by default.
---@class flow.Widget.Spacer: flow.NodeBase
---@field type? "container"

---Vertical box inside a scroll container with an automatic scrollbar.<br>
---Falls back to `PaginatedVBox` on clients older than Luanti 5.4 (formspec version 4).
---@class flow.Widget.ScrollableVBox: flow.NodeBase
---@field type? "vbox"
---@field name string Unique name, used for the scrollbar state.
---@field w? number Width. Measured from the content if unset.
---@field h? number Height. Defaults to `min(content height, 5)`.
---@field custom_scrollbar? table<string, any> Scrollbar properties to override, such as `w`.
---@field [integer] flow.Node

---Vertical box split into pages with previous and next buttons.
---@class flow.Widget.PaginatedVBox: flow.NodeBase
---@field type? "vbox"
---@field name string Unique name, used for the page state.
---@field w? number Width. Measured from the content if unset.
---@field h? number Height. Defaults to `min(content height, 5)`.
---@field [integer] flow.Node

---Fixed-width container that wraps children onto new lines.
---@class flow.Widget.Flow: flow.NodeBase
---@field type? "flow"
---@field w number Width available to each line.
---@field spacing? number Spacing between children. Defaults to `0.2`.
---@field bgcolor? string Background color (ColorString).
---@field bgimg? string Background image.
---@field [integer] flow.Node

---Element constructors. Any table that is passed in is modified and returned.<br>
---Do not modify this table.
---@class flow.Widgets
---@field formspec_version integer Formspec version of the client while building a form, `0` otherwise.
---@field embed fun(fs: string|table, w: number, h: number): flow.Widget.Container Deprecated. Wraps a formspec in a container.
local gui = {}

---@param def flow.Widget.AnimatedImage
---@return flow.Widget.AnimatedImage
function gui.AnimatedImage(def) end

---@param def flow.Widget.Background
---@return flow.Widget.Background
function gui.Background(def) end

---@param def flow.Widget.Background9
---@return flow.Widget.Background9
function gui.Background9(def) end

---@param def flow.Widget.Bgcolor
---@return flow.Widget.Bgcolor
function gui.Bgcolor(def) end

---@param def flow.Widget.Box
---@return flow.Widget.Box
function gui.Box(def) end

---@param def flow.Widget.Button
---@return flow.Widget.Button
function gui.Button(def) end

---@param def flow.Widget.ButtonExit
---@return flow.Widget.ButtonExit
function gui.ButtonExit(def) end

---@param def flow.Widget.ButtonURL
---@return flow.Widget.ButtonURL
function gui.ButtonURL(def) end

---@param def flow.Widget.ButtonURL
---@return flow.Widget.ButtonURL
function gui.ButtonUrl(def) end

---@param def flow.Widget.ButtonUrlExit
---@return flow.Widget.ButtonUrlExit
function gui.ButtonUrlExit(def) end

---@param def flow.Widget.ButtonUrlExit
---@return flow.Widget.ButtonUrlExit
function gui.ButtonURLExit(def) end

---@param def flow.Widget.Checkbox
---@return flow.Widget.Checkbox
function gui.Checkbox(def) end

---@param def flow.Widget.Container
---@return flow.Widget.Container
function gui.Container(def) end

---@param def flow.Widget.Dropdown
---@return flow.Widget.Dropdown
function gui.Dropdown(def) end

---@param def flow.Widget.Field
---@return flow.Widget.Field
function gui.Field(def) end

---@param def flow.Widget.FieldCloseOnEnter
---@return flow.Widget.FieldCloseOnEnter
function gui.FieldCloseOnEnter(def) end

---@param def flow.Widget.FieldEnterAfterEdit
---@return flow.Widget.FieldEnterAfterEdit
function gui.FieldEnterAfterEdit(def) end

---@param def flow.Widget.Hypertext
---@return flow.Widget.Hypertext
function gui.Hypertext(def) end

---@param def flow.Widget.Image
---@return flow.Widget.Image
function gui.Image(def) end

---@param def flow.Widget.ImageButton
---@return flow.Widget.ImageButton
function gui.ImageButton(def) end

---@param def flow.Widget.ImageButtonExit
---@return flow.Widget.ImageButtonExit
function gui.ImageButtonExit(def) end

---@param def flow.Widget.ItemImage
---@return flow.Widget.ItemImage
function gui.ItemImage(def) end

---@param def flow.Widget.ItemImageButton
---@return flow.Widget.ItemImageButton
function gui.ItemImageButton(def) end

---@param def flow.Widget.Label
---@return flow.Widget.Label
function gui.Label(def) end

---@param def flow.Widget.List
---@return flow.Widget.List
function gui.List(def) end

---@param def flow.Widget.Listcolors
---@return flow.Widget.Listcolors
function gui.Listcolors(def) end

---@param def flow.Widget.Listring
---@return flow.Widget.Listring
function gui.Listring(def) end

---@param def flow.Widget.Model
---@return flow.Widget.Model
function gui.Model(def) end

---@param def flow.Widget.Pwdfield
---@return flow.Widget.Pwdfield
function gui.Pwdfield(def) end

---@param def flow.Widget.ScrollContainer
---@return flow.Widget.ScrollContainer
function gui.ScrollContainer(def) end

---@param def flow.Widget.Scrollbar
---@return flow.Widget.Scrollbar
function gui.Scrollbar(def) end

---@param def flow.Widget.ScrollbarOptions
---@return flow.Widget.ScrollbarOptions
function gui.ScrollbarOptions(def) end

---@param def flow.Widget.SetFocus
---@return flow.Widget.SetFocus
function gui.SetFocus(def) end

---@param def flow.Widget.Style
---@return flow.Widget.Style
function gui.Style(def) end

---@param def flow.Widget.StyleType
---@return flow.Widget.StyleType
function gui.StyleType(def) end

---@param def flow.Widget.Tabheader
---@return flow.Widget.Tabheader
function gui.Tabheader(def) end

---@param def flow.Widget.Table
---@return flow.Widget.Table
function gui.Table(def) end

---@param def flow.Widget.TableColumns
---@return flow.Widget.TableColumns
function gui.TableColumns(def) end

---@param def flow.Widget.TableOptions
---@return flow.Widget.TableOptions
function gui.TableOptions(def) end

---@param def flow.Widget.Textarea
---@return flow.Widget.Textarea
function gui.Textarea(def) end

---@param def flow.Widget.Textlist
---@return flow.Widget.Textlist
function gui.Textlist(def) end

---@param def flow.Widget.Tooltip
---@return flow.Widget.Tooltip
function gui.Tooltip(def) end

---@param def flow.Widget.Vertlabel
---@return flow.Widget.Vertlabel
function gui.Vertlabel(def) end

---@param def flow.Widget.VBox
---@return flow.Widget.VBox
function gui.VBox(def) end

---@param def flow.Widget.HBox
---@return flow.Widget.HBox
function gui.HBox(def) end

---@param def flow.Widget.Stack
---@return flow.Widget.Stack
function gui.Stack(def) end

---@param def flow.Widget.Padding
---@return flow.Widget.Padding
function gui.Padding(def) end

---@param def flow.Widget.Spacer
---@return flow.Widget.Spacer
function gui.Spacer(def) end

---@param def flow.Widget.ScrollableVBox
---@return flow.Widget.HBox
function gui.ScrollableVBox(def) end

---@param def flow.Widget.PaginatedVBox
---@return flow.Widget.VBox
function gui.PaginatedVBox(def) end

---@param def flow.Widget.Flow
---@return flow.Widget.VBox
function gui.Flow(def) end

---Invisible placeholder, useful for conditional elements:
---`condition and gui.Box{...} or gui.Nil{}`. Takes up no space.
---@param def? table
---@return flow.Widget.Tooltip
function gui.Nil(def) end
