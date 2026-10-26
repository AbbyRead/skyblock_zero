---@meta

---Escape text for use inside a formspec. Outside Luanti this stands in for
---`core.formspec_escape`.
---@overload fun(text: nil): nil
---@param text string
---@return string
function formspec_ast.formspec_escape(text) end

---Parse (if needed) and unparse a formspec.
---@param spec string|formspec_ast.Tree Formspec string or AST.
---@param custom_handlers? formspec_ast.CustomHandlers Handlers for unknown elements, used when `spec` is a string.
---@return string? formspec
---@return string? err
function formspec_ast.interpret(spec, custom_handlers) end

---Iterate over all nodes in depth-first order, including those inside
---containers.<br>
---Yields the node, its parent list and its index in that list.
---@param tree formspec_ast.NodeList
---@param container_elems? table<string, true> Types treated as containers. Defaults to `container` and `scroll_container`.
---@return fun(): formspec_ast.Node, formspec_ast.NodeList, integer
function formspec_ast.walk(tree, container_elems) end

---Iterate over all nodes of one type, including those inside containers.
---@overload fun(tree: formspec_ast.NodeList, node_type: "anchor"): fun(): formspec_ast.Node.anchor
---@overload fun(tree: formspec_ast.NodeList, node_type: "animated_image"): fun(): formspec_ast.Node.animated_image
---@overload fun(tree: formspec_ast.NodeList, node_type: "background"): fun(): formspec_ast.Node.background
---@overload fun(tree: formspec_ast.NodeList, node_type: "background9"): fun(): formspec_ast.Node.background9
---@overload fun(tree: formspec_ast.NodeList, node_type: "bgcolor"): fun(): formspec_ast.Node.bgcolor
---@overload fun(tree: formspec_ast.NodeList, node_type: "box"): fun(): formspec_ast.Node.box
---@overload fun(tree: formspec_ast.NodeList, node_type: "button"): fun(): formspec_ast.Node.button
---@overload fun(tree: formspec_ast.NodeList, node_type: "button_exit"): fun(): formspec_ast.Node.button_exit
---@overload fun(tree: formspec_ast.NodeList, node_type: "button_url"): fun(): formspec_ast.Node.button_url
---@overload fun(tree: formspec_ast.NodeList, node_type: "button_url_exit"): fun(): formspec_ast.Node.button_url_exit
---@overload fun(tree: formspec_ast.NodeList, node_type: "checkbox"): fun(): formspec_ast.Node.checkbox
---@overload fun(tree: formspec_ast.NodeList, node_type: "container"): fun(): formspec_ast.Node.container
---@overload fun(tree: formspec_ast.NodeList, node_type: "dropdown"): fun(): formspec_ast.Node.dropdown
---@overload fun(tree: formspec_ast.NodeList, node_type: "field"): fun(): formspec_ast.Node.field
---@overload fun(tree: formspec_ast.NodeList, node_type: "field_close_on_enter"): fun(): formspec_ast.Node.field_close_on_enter
---@overload fun(tree: formspec_ast.NodeList, node_type: "field_enter_after_edit"): fun(): formspec_ast.Node.field_enter_after_edit
---@overload fun(tree: formspec_ast.NodeList, node_type: "formspec_version"): fun(): formspec_ast.Node.formspec_version
---@overload fun(tree: formspec_ast.NodeList, node_type: "hypertext"): fun(): formspec_ast.Node.hypertext
---@overload fun(tree: formspec_ast.NodeList, node_type: "image"): fun(): formspec_ast.Node.image
---@overload fun(tree: formspec_ast.NodeList, node_type: "image_button"): fun(): formspec_ast.Node.image_button
---@overload fun(tree: formspec_ast.NodeList, node_type: "image_button_exit"): fun(): formspec_ast.Node.image_button_exit
---@overload fun(tree: formspec_ast.NodeList, node_type: "item_image"): fun(): formspec_ast.Node.item_image
---@overload fun(tree: formspec_ast.NodeList, node_type: "item_image_button"): fun(): formspec_ast.Node.item_image_button
---@overload fun(tree: formspec_ast.NodeList, node_type: "label"): fun(): formspec_ast.Node.label
---@overload fun(tree: formspec_ast.NodeList, node_type: "list"): fun(): formspec_ast.Node.list
---@overload fun(tree: formspec_ast.NodeList, node_type: "listcolors"): fun(): formspec_ast.Node.listcolors
---@overload fun(tree: formspec_ast.NodeList, node_type: "listring"): fun(): formspec_ast.Node.listring
---@overload fun(tree: formspec_ast.NodeList, node_type: "model"): fun(): formspec_ast.Node.model
---@overload fun(tree: formspec_ast.NodeList, node_type: "no_prepend"): fun(): formspec_ast.Node.no_prepend
---@overload fun(tree: formspec_ast.NodeList, node_type: "padding"): fun(): formspec_ast.Node.padding
---@overload fun(tree: formspec_ast.NodeList, node_type: "position"): fun(): formspec_ast.Node.position
---@overload fun(tree: formspec_ast.NodeList, node_type: "pwdfield"): fun(): formspec_ast.Node.pwdfield
---@overload fun(tree: formspec_ast.NodeList, node_type: "real_coordinates"): fun(): formspec_ast.Node.real_coordinates
---@overload fun(tree: formspec_ast.NodeList, node_type: "scroll_container"): fun(): formspec_ast.Node.scroll_container
---@overload fun(tree: formspec_ast.NodeList, node_type: "scrollbar"): fun(): formspec_ast.Node.scrollbar
---@overload fun(tree: formspec_ast.NodeList, node_type: "scrollbaroptions"): fun(): formspec_ast.Node.scrollbaroptions
---@overload fun(tree: formspec_ast.NodeList, node_type: "set_focus"): fun(): formspec_ast.Node.set_focus
---@overload fun(tree: formspec_ast.NodeList, node_type: "size"): fun(): formspec_ast.Node.size
---@overload fun(tree: formspec_ast.NodeList, node_type: "style"): fun(): formspec_ast.Node.style
---@overload fun(tree: formspec_ast.NodeList, node_type: "style_type"): fun(): formspec_ast.Node.style_type
---@overload fun(tree: formspec_ast.NodeList, node_type: "tabheader"): fun(): formspec_ast.Node.tabheader
---@overload fun(tree: formspec_ast.NodeList, node_type: "table"): fun(): formspec_ast.Node.table
---@overload fun(tree: formspec_ast.NodeList, node_type: "tablecolumns"): fun(): formspec_ast.Node.tablecolumns
---@overload fun(tree: formspec_ast.NodeList, node_type: "tableoptions"): fun(): formspec_ast.Node.tableoptions
---@overload fun(tree: formspec_ast.NodeList, node_type: "textarea"): fun(): formspec_ast.Node.textarea
---@overload fun(tree: formspec_ast.NodeList, node_type: "textlist"): fun(): formspec_ast.Node.textlist
---@overload fun(tree: formspec_ast.NodeList, node_type: "tooltip"): fun(): formspec_ast.Node.tooltip
---@overload fun(tree: formspec_ast.NodeList, node_type: "vertlabel"): fun(): formspec_ast.Node.vertlabel
---@param tree formspec_ast.NodeList
---@param node_type string
---@return fun(): formspec_ast.Node
function formspec_ast.find(tree, node_type) end

---Find the first node with the given `name`.
---@param tree formspec_ast.NodeList
---@param name string
---@return formspec_ast.Node?
function formspec_ast.get_element_by_name(tree, name) end

---Find every node with the given `name`.
---@param tree formspec_ast.NodeList
---@param name string
---@return formspec_ast.Node[]
function formspec_ast.get_elements_by_name(tree, name) end

---Shift every node that has numeric `x` and `y`. Nested nodes are not
---visited.
---@param elems formspec_ast.NodeList
---@param x? number Defaults to `0`.
---@param y? number Defaults to `0`.
function formspec_ast.apply_offset(elems, x, y) end

---Remove `container` nodes and offset their children. `scroll_container`
---nodes are kept. Returns a new tree and leaves `tree` untouched.
---@param tree formspec_ast.Tree
---@return formspec_ast.Tree
function formspec_ast.flatten(tree) end

---Like `core.show_formspec`, but takes a player object or name, and
---accepts an AST as well as a string.
---@param player string|table Player name or `core.PlayerRef`.
---@param formname string
---@param formspec string|formspec_ast.Tree
---@return string? err Set when the player is invalid or the formspec fails to parse.
function formspec_ast.show_formspec(player, formname, formspec) end
