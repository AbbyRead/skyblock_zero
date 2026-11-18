---@meta

-- Engine API documented in lua_api.md that the stubs in third_party lack.

---Scripting environment the code runs in. Set by the engine, undocumented in `lua_api.md`.
---@type "game"|"client"|"mainmenu"|"emerge"|"async"|"async_game"
INIT = "game"

---Maximum light level (14).
---@type integer
core.LIGHT_MAX = 14

---Defaults applied to every registered node.
---@type table<string, any>
core.nodedef_default = {}

---`core` as seen by mapgen scripts: same table, but `register_on_generated` takes the
---mapgen-environment callback. Permissive: functions missing in that environment are not flagged.
---@class sbz.MapgenCore: corelib
---@field register_on_generated fun(f: mapgen.fn.on_generated)

---Reported by MultiCraft based clients.
---@class PlayerInfo
---@field platform? string

---Engine internal: the mod that registered each global callback.
---@type table<function, { mod: string }>
core.callback_origins = {}

---Engine internal: set the mod name used in error messages.
---@param mod_name string
function core.set_last_run_mod(mod_name) end

-- `core.get_craft_recipe` returns `type` as well as the documented `method`.

---@class CraftRecipe.unknown
---@field type "unknown"

---@class CraftRecipe.normal.get
---@field type "normal"

---@class CraftRecipe.cooking
---@field type "cooking"

---@class CraftRecipe.fuel
---@field type "fuel"
