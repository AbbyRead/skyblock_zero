# Luanti LuaLS Annotation Rubric: Library vs Game Code

Derived from `skyblock_zero/lua_ls/luanti/` (engine stubs, plus its GUIDE.md and MAINTENANCE.md), `lua_ls/sbz/` (game defs) and `mods/sbz_ui_mods/support/flow/lua_ls/` (flow mod defs). Rules marked *(observed)* come from what the files actually do, not from a written doc.

## 1. The layers

| Layer | Path | Describes | Audience |
| --- | --- | --- | --- |
| Library | `lua_ls/luanti/library/` | Luanti engine API, arranged like `lua_api.md` | Any Luanti project |
| Game defs | `lua_ls/sbz/*.d.lua` | Game-wide types, engine gaps, patches to library types | This game |
| Mod defs | `<mod>/lua_ls/*.d.lua` (flow) | One mod's public API | Users of that mod |

## 2. Style side by side

| Aspect | Library | Game / mod defs (sbz, flow) |
| --- | --- | --- |
| File | `*.d.lua`, always `---@meta _` | `*.d.lua`; flow uses `---@meta <module>`, sbz bare `---@meta` |
| Split | By `lua_api.md` section (`classes/`, `core/`, `defs/`, `vector/`) | flow: one file per source module (init, widgets, expand, input, layout, popover, embed); sbz: by topic |
| File header | Short description + `-- luanti/doc/lua_api.md: <section>` pointer | One-line comment at most |
| Section markers | 80-column banners: `-- ---- Name ---- --` | None |
| Doc text | `--[[ ... ]]` block above the symbol; max 32 lines, 80 cols; terse, for experienced devs | `---` lines directly above, 1-3 sentences; field and param docs trail on the same line |
| Extra tags | `@see`, `@added`, `@deprecated`, `@breaking`, `@internal`, inline `@default()` (about 340 uses) | None; says it in prose: `Deprecated.`, `Experimental.`, `Defaults to 0.2.` |
| `@nodiscard` | On pure getters and constructors (471 uses) *(observed)* | Not used |
| Naming | `Type.member`; `_.Hidden`; `.__base`, `.__partial`, `.special`, `.keys` suffixes | Own namespace: `flow.*`, `sbz.*`; `flow.Widget.<Name>`; `*Base` classes |
| Class composition | Named partial classes in the inheritance list | Same base class reopened in each feature file (`flow.NodeBase` gains `expand` in expand.d.lua, `padding` in layout.d.lua, `on_event` in input.d.lua) |
| Callbacks | One `@alias` per callback (`EntityDef.on_step`), fields reference the alias | Aliases only for shared signatures (`flow.EventCallback`, `flow.QuitCallback`, `flow.BuildFunc`); otherwise inline `fun()` |
| Enums | `@alias` with `--- \| "x"` lines, never `@enum`; ends in `\| string` if open | `@alias` with `---\| '"auto"'` lines |
| Strictness | Soft: unspecified behavior stays unspecified | Hard: required vs optional fields are explicit (`w number` vs `w? number`) *(observed)* |
| Casts and suppression | None (1 `@diagnostic` in the whole library) | None in the defs |

## 3. Library rules

- `lua_api.md` and the other primary docs are the source of truth. Anything they do not specify is undefined behavior; do not invent restrictions.
- Do not annotate implicit coercion as valid (for example number to string in `set_string`).
- Do not annotate undocumented internals, unless they are common practice in mods or useful; then tag them `@internal`.
- Hide implementation details behind opaque types (`SoundID` instead of `integer`).
- Give a nominal type or alias only when it has rules the type system cannot express: alias enums, special values, params with conversion rules (`Param2`), engine-specific units (`Tool.wear`). Name syntax, plain ranges and simple units do not qualify.
- Ranges and extras go in the doc block as a trailing `*` list, one item per line. `@see` can be a URL, a `[path > Heading](link)` or a `` `symbol` ``.
- Types are `PascalCase` with `snake_case` members. Reserved: `_.*`, `core.*`, `corelib.*`, the vector types, `OneOrMany`, `SparseList`.
- Checks after editing: `cspell`, update the commit hash in README, grep for the Luanti version tag.
- Recommended LuaLS settings for consumers: `hover.expandAlias=false`, `type.checkTableShape=true`, `type.castNumberToInteger=false`.

Example:

```lua
--[[
* `get_name()`: returns item name (e.g. `"default:stone"`).
]]
---@nodiscard
---@return Item.name item_name
function ItemStack:get_name() end
```

## 4. Game and mod def rules (flow pattern)

- Put the API surface in separate meta files and keep code nearly annotation-free. flow's code has 4 `---@` lines in total.
- Document each public field or param on its own line, short and in plain language.
- Constructors: `function gui.Button(def) end` with `@param def flow.Widget.Button` and `@return` the same class.
- Object methods: `---@class flow.Form`, `local Form = {}`, then `function Form:show(player, ctx) end`.
- Module table: `---@class flow` plus `flow = {}`; function-valued fields use `fun(...)` with a trailing description.
- Widgets carry a literal discriminator (`type? "button"`) and join the big union alias `flow.Node`.
- Use `@overload` only when the return shape depends on a flag (`render_to_formspec_string`).
- Test stubs stay minimal and say what they cover (`Subset of busted/luassert used by test.lua`).

Example:

```lua
---Clickable button. Sized to fit its label if `w` and `h` are unset.
---@class flow.Widget.Button: flow.NodeBase
---@field type? "button"
---@field w? number Width (automatic if unset).
---@field label? string Text label.
```

## 5. Restrictions between the layers

1. **One-way dependency.** The library only knows the engine; a search found no game or mod references in it. Game and mod defs reference library types freely and never copy them.
2. **Extend, do not fork.** Add fields by reopening the library class (`---@class PlayerRef` gaining `is_fake_player`) or subclass it (`sbz.OwnedEntity: Entity`). For alias and `fun()` types, union your alias into the library alias (GUIDE.md, Extending the Luadef).
3. **Fix at the lowest layer that owns the fact.** A wrong or missing engine type is patched in the library after checking the engine or `lua_api.md`. If it cannot be patched yet, put it in `engine_extras.d.lua` and delete it when the library catches up.
4. **Namespace everything of yours** as `<ns>.Type`. Never use `_.`, `core.` or `corelib.`, and do not shadow library names.
5. **No suppression.** The library says no project-wide diagnostics in a game or mod, only file or line scoped. The stricter rule from your lua-annotate skill is no `@diagnostic` at all, and no cast that hides a probable bug. flow's init.lua keeps 3 `disable-next-line` comments (vendored upstream code, an exception).
6. **Strictness belongs to the game layer.** The library stays soft on the engine contract. Your game and mod defs own their contract, so mark required fields and narrow unions there.
7. **Overriding functions.** A function literal assigned to a declared field triggers `duplicate-set-field`; use a local function with the full engine signature, then assign it.

## 6. Checklist

- [ ] Is the fact engine-level (library) or game-level (sbz or mod defs)?
- [ ] Does a type already exist? Reuse or extend it.
- [ ] Header, `@meta` form and file split match the layer.
- [ ] Naming and namespace match the layer; no reserved prefix.
- [ ] Docs use the layer's form (`--[[ ]]` block vs trailing `---`).
- [ ] Callbacks and enums follow the layer's alias pattern.
- [ ] No casts or diagnostics hiding a bug.
- [ ] Library edits: `@see` pointer, cspell run, version and commit hash updated.
