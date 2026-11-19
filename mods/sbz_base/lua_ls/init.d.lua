---@meta _

--[[
Additional fields specific to SBZ: original_pos, owner (player name, "" if none), radius
]]
---@class NodeDef
---@field on_blast fun(pos:ivec, intensity:number?, original_pos:ivec?, owner:string?, radius:number?)?

---@class sbz_api
---@field activate_safetynet fun(player_name: string, pos: vector): boolean Return false to skip the abyss safety net. Defined by sbz_progression, wrapped by sbz_area_containers.

---@alias sbz_api.OnPlace ItemDef.on_place

---Timed key-value store cleared by the globalstep. Created by `sbz_api.make_cache`.
---@class sbz_api.Cache
---@field data table<any, any> Replaced with a new table when the cache expires.

---@class sbz_api.CacheEntry
---@field cache sbz_api.Cache
---@field timer_max number Seconds between clears.
---@field timer number Seconds since the last clear.
---@field expire_on_jump_or_move boolean? Also cleared when a jumpdrive or frame moves nodes.

---Per-player activity record used for AFK detection. Entries are created on first access.
---@class sbz_api.AfkState
---@field v_look number? Last vertical look angle.
---@field h_look number? Last horizontal look angle.
---@field control integer? Last control bits.
---@field action integer? `os.time()` of the last activity; 0 forces AFK.

---State of one explosion, shared by the effect and node-breaking steps.
---@class sbz_api.ExplosionCtx
---@field pos vector
---@field r number Radius.
---@field power number
---@field owner string Player name checked for protection, "" for none.
---@field extra_damage number
---@field knockback_strength number
---@field sound boolean? Play the explosion sound.
---@field i integer Next ray index.
---@field total number Number of rays.
---@field ray_dirs vector[] Unit direction per ray.

---@class sbz_api.CraftType: sbz_ui.CraftTypeOptions
---@field type string Unique name.
---@field description string?
---@field icon string? Texture of the machine.
---@field width integer? Input grid width. Forced to 1 for `single` types.
---@field height integer? Input grid height. Forced to 1 for `single` types.
---@field uses_crafting_grid boolean? Forced to false for `single` types.
---@field single boolean? One input stack per craft, looked up by item name.

---Craft type as stored: the input after `sbz_ui` filled in defaults. Not the table passed in.
---@class sbz_api.RegisteredCraftType: CraftTypeDef
---@field type string Unique name.
---@field single boolean? One input stack per craft, looked up by item name.

---Craft as passed to `sbz_api.recipe.register_craft`.
---@class sbz_api.CraftDef
---@field type string Name of a registered `CraftType`.
---@field output string|ItemStack|(string|ItemStack)[]
---@field items string|(string|ItemStack)[] Inputs. A lone string is wrapped in a list on registration.
---@field chance? number Used by random-output machines.
---@field width? integer Ignored for `single` types.
---@field height? integer Ignored for `single` types.

---Craft as stored in `sbz_api.recipe.registered_crafts*`: the `UiCraftRecipe` that
---`sbz_ui.register_craft` returns. The passed `CraftDef` is normalized, so `output`
---is no longer what was passed in.
---Machines read only `output[1]`; registering several outputs logs a warning.
---@class sbz_api.Craft: UiCraftRecipe
---@field type string Name of a registered `CraftType`.
---@field output sbz.ItemStackList Normalized, never empty; use `output[1]` for the result.
---@field chance number? Used by random-output machines.
---@field input_count integer? Set on registration for `single` types.
---@field input_name string? Set on registration for `single` types.

---@class sbz_api.RecipeApi
---@field registered_craft_types table<string, sbz_api.RegisteredCraftType>
---@field registered_crafts sbz_api.Craft[]
---@field registered_crafts_by_type_single table<string, table<string, sbz_api.Craft[]>> Type, then input item name.
---@field registered_crafts_by_type table<string, sbz_api.Craft[]>

---@class PointedThing.node
---@field switched boolean? Set by the pipeworks wielder: `under` and `above` are intentionally swapped.
