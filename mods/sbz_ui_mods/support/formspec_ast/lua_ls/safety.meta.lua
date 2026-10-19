---@meta

---@class formspec_ast
---Parse and sanitize an untrusted formspec. Unknown elements, elements that
---fail validation, and elements that may crash clients are dropped, and the
---result is flattened. Only a small set of elements is allowed.<br>
---Loads safety.lua on first use. A non-table, non-string `tree` gives an
---empty tree.
---@field safe_parse fun(tree: string|formspec_ast.Tree|any, custom_handlers?: formspec_ast.CustomHandlers): formspec_ast.Tree
