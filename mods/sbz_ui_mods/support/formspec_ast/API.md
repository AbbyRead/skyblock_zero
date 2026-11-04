# formspec_ast API

Function signatures and descriptions live in the LuaLS stubs in `lua_ls/` (start with `lua_ls/core.meta.lua` and `lua_ls/helpers.meta.lua`). This file only covers behavior that the stubs do not: the AST format and worked examples.

Special Note: Specifically for readability, the parse and unparse functions have been renamed to `formspec_to_ast` and `ast_to_formspec`, respectively.  This was done so that it didn't look like a stutter to read the namespace and function together, and renamed from parse/unparse because those were too vague and not immediately clear as to which does what.  The old names still work, but they will not be referenced further in the documentation, or in the code (apart from aliasing them).

## AST

The AST is similar (and generated from) the formspec element list, however all attributes are lowercase.

[the formspec element list](https://minetest.gitlab.io/minetest/formspec/#elements)

### Special cases

- `formspec_version` (provided it is the first element) is moved to `tree.formspec_version` (`1` by default).

### `formspec_ast.formspec_to_ast` example

*Note that the whitespace in the formspec is optional and exists for readability. Non-numeric table items in the `dump()` output are re-ordered for readability.*

```lua
> tree = formspec_ast.formspec_to_ast('size[5,2] '
>>     .. 'style[name;bgcolor=blue;textcolor=yellow]'
>>     .. 'container[1,1]'
>>     .. '    label[0,0;Containers are fun]'
>>     .. '    container[-1,-1]'
>>     .. '        button[0.5,0;4,1;name;Label]'
>>     .. '    container_end[]'
>>     .. '    label[0,1;Nested containers work too.]'
>>     .. 'container_end[]'
>>     .. ' image[0,1;1,1;air.png]')
> print(dump(tree))
{
    formspec_version = 1,
    {
        type = "size",
        w = 5,
        h = 2,
    },
    {
        type = "style",
        selectors = {"name"},
        props = {
            bgcolor = "blue",
            textcolor = "yellow",
        },
    },
    {
        type = "container",
        x = 1,
        y = 1,
        {
            type = "label",
            x = 0,
            y = 0,
            label = "Containers are fun",
        },
        {
            type = "container",
            x = -1,
            y = -1,
            {
                type = "button",
                x = 0.5,
                y = 0,
                w = 4,
                h = 1,
                name = "name",
                label = "Label",
            },
        },
        {
            type = "label",
            x = 0,
            y = 1,
            label = "Nested containers work too.",
        },
    },
    {
        type = "image",
        x = 0,
        y = 1,
        w = 1,
        h = 1,
        texture_name = "air.png",
    },
}
```

### `formspec_ast.flatten` example

```lua
> print(dump(formspec_ast.flatten(tree)))
{
    formspec_version = 1,
    {
        type = "size",
        w = 5,
        h = 2,
    },
    {
        type = "style",
        selectors = {"name"},
        props = {
            bgcolor = "blue",
            textcolor = "yellow",
        },
    },
    {
        type = "label",
        x = 1,
        y = 1,
        label = "Containers are fun",
    },
    {
        type = "button",
        x = 0.5,
        y = 0,
        w = 4,
        h = 1,
        name = "name",
        label = "Label",
    },
    {
        type = "label",
        x = 1,
        y = 2,
        label = "Nested containers work too.",
    },
    {
        type = "image",
        x = 0,
        y = 1,
        w = 1,
        h = 1,
        texture_name = "air.png",
    },
}
```

### `formspec_ast.ast_to_formspec` example

```lua
> print(formspec_ast.ast_to_formspec(tree))
size[5,2,]style[name;textcolor=yellow;bgcolor=blue]container[1,1]label[0,0;Containers are fun]container[-1,-1]button[0.5,0;4,1;name;Label]container_end[]label[0,1;Nested containers work too.]container_end[]image[0,1;1,1;air.png]

> print(formspec_ast.ast_to_formspec(formspec_ast.flatten(tree)))
size[5,2,]style[name;textcolor=yellow;bgcolor=blue]label[1,1;Containers are fun]button[0.5,0;4,1;name;Label]label[1,2;Nested containers work too.]image[0,1;1,1;air.png]
```
