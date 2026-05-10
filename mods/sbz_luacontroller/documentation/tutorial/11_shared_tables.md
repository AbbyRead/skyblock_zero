# Shared tables
Two or more **luacontrollers** can communicate by sharing tables.

Example:
```lua
-- == In the first luacontroller == --
local shared = {}
share_table(shared, links.luac_b)
share_table(shared, links.luac_c)

repeat until shared.meow -- do nothing until shared.meow exists
print(shared.meow)

-- == In other luacontrollers (links.luac_b and links.luac_c) == --
-- (they have to be turned on before the first luacontroller)
local shared = wait_for_shared_table()
shared.meow = ":3"
```

Shared tables cannot have functions in them, or other things that cannot be serialized.
When a luacontroller calls `share_table`, the luacontroller it is calling it on must be running.
`wait_for_shared_table()` will wait infinitely until it gets a shared table.

