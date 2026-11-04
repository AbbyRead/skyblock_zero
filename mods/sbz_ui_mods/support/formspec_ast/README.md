# formspec_ast

A Luanti mod library to make modifying formspecs easier. Parse a formspec string into an AST, edit it, and unparse it back.

## Dependencies

None.

## Basic Usage Example

``` lua
local tree = formspec_ast.formspec_to_ast("size[5,2]label[0,0;Hello]")
for elem in formspec_ast.find(tree, "label") do
    elem.label = "Hi"
end
local fs = formspec_ast.ast_to_formspec(tree)
```

## Documentation

- [API.md](API.md): AST format and worked examples.
- `lua_ls/`: function signatures and descriptions as LuaLS annotations.
- [docs/BACKWARDS_INCOMPATIBILITIES.md](docs/BACKWARDS_INCOMPATIBILITIES.md): changes that affect existing users.
- [COPYRIGHT.md](COPYRIGHT.md): fork notice, copyright and license.
