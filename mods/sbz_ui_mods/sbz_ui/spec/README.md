# sbz_ui specs

Run from the mod root: `busted`. `.busted` loads `spec/helper.lua`.

Needs LuaJIT, like Luanti: the mock uses `newproxy` and the mod uses `unpack`, which plain
Lua 5.2+ lacks. Install busted and luafilesystem for LuaJIT (Lua 5.1 ABI), then either run
`busted --lua=luajit` or make sure `busted` itself is the LuaJIT one. The helper stops with
a clear message when it is not running under LuaJIT.

- `spec/support/engine.lua`: minimal Luanti mock (core, ItemStack, inventories, players, flow stub).
- `spec/helper.lua`: `sbz_env.load(opts)` builds a fresh mock and runs the real `init.lua`.
- Typical spec: `load`, register items/crafts, `env.initialize()`, then assert.
- `pending("TODO: ...")` entries mark tests still to write.
