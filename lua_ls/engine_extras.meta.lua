---@meta

-- Engine API documented in lua_api.md that the stubs in third_party lack.

---Maximum light level (14).
---@type integer
core.LIGHT_MAX = 14

---Remove color and formatting escape sequences from `str`.
---@param str string
---@return string
function core.strip_escapes(str) end

---@param path string
---@return boolean exists
function core.path_exists(path) end

---Whether `ptype` is a param type that carries a color (`color`, `colorfacedir`, ...).
---@param ptype string
---@return boolean
function core.is_colored_paramtype(ptype) end

---Defaults applied to every registered node.
---@type table<string, any>
core.nodedef_default = {}

---`core` as seen by mapgen scripts: same table, but `register_on_generated` takes the
---mapgen-environment callback. Permissive: functions missing in that environment are not flagged.
---@class sbz.MapgenCore: corelib
---@field register_on_generated fun(f: mapgen.fn.on_generated)

---Reported by MultiCraft based clients.
---@class core.PlayerInfo
---@field platform? string

---Engine internal: the mod that registered each global callback.
---@type table<function, { mod: string }>
core.callback_origins = {}

---Engine internal: set the mod name used in error messages.
---@param mod_name string
function core.set_last_run_mod(mod_name) end

-- `core.get_craft_recipe` returns `type` as well as the documented `method`.

---@class core.CraftRecipe.unknown
---@field type "unknown"

---@class core.CraftRecipe.normal.get
---@field type "normal"

---@class core.CraftRecipe.cooking
---@field type "cooking"

---@class core.CraftRecipe.fuel
---@field type "fuel"
