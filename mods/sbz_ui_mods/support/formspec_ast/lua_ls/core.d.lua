---@meta

---Element split into raw parts by the tokenizer. Arguments are strings, and
---comma-separated groups are arrays of strings.
---@class formspec_ast.RawElement
---@field type string Element name, e.g. `button`.
---@field [integer] string|string[]

---Type converters passed to custom element handlers. Each accepts the raw
---argument (a string or a comma-separated group) and raises an error on bad
---input. Unknown names raise an error when called.
---@class formspec_ast.ParseTypes
---@field string fun(raw: string|string[]|nil): string
---@field number fun(raw: string|string[]|nil): number
---@field boolean fun(raw: string|string[]|nil): boolean|nil
---@field fullscreen fun(raw: string|string[]|nil): boolean|"both"|"neither"|nil
---@field table fun(raw: string|string[]|nil): table<string, string>|nil
---@field null fun(raw: string|string[]|nil)

---Parses one custom element. Must return a node with a `type`, otherwise the
---parse fails.
---@alias formspec_ast.CustomHandler
---| fun(raw: formspec_ast.RawElement, parse: formspec_ast.ParseTypes): formspec_ast.Node|formspec_ast.CustomNode

---Element name to handler, for elements formspec_ast does not know.
---@alias formspec_ast.CustomHandlers table<string, formspec_ast.CustomHandler>

---Parse a formspec string into an AST.<br>
---`formspec_version[]` becomes `tree.formspec_version`, and containers become
---nested nodes.
---@param fs string Formspec string.
---@param custom_handlers? formspec_ast.CustomHandlers Handlers for unknown elements.
---@return formspec_ast.Tree? tree
---@return string? err Reason the parse failed.
function formspec_ast.formspec_to_ast(fs, custom_handlers) end

---Convert an AST back into a formspec string. Picks the shortest element
---format that keeps every field.
---@param tree formspec_ast.Tree
---@return string? formspec
---@return string? err Reason the unparse failed.
function formspec_ast.ast_to_formspec(tree) end

---Register a parser for a formspec element. Several functions may be
---registered for one name and are tried in order.<br>
---Return one node, or a list of nodes to wrap in a container at `0,0`.<br>
---Not intended for use outside formspec_ast.
---@param name string Element name.
---@param parse_func fun(raw: formspec_ast.RawElement, parse: formspec_ast.ParseTypes): formspec_ast.Node|formspec_ast.Node[]
function formspec_ast.register_element(name, parse_func) end
