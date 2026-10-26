---@meta

---Options inherited from upstream pipeworks. Nothing sets them here, so they read as nil.
---@class pipeworks
---@field enable_item_tags? boolean
---@field drop_on_routing_fail? boolean
---@field delete_item_on_clearobject? boolean

---Entity of the pipeworks luaentity system, attached to another one.
---@class pipeworks.AttachedEntity: core.Entity
---@field from_data fun(self: pipeworks.AttachedEntity, data: any)
---@field parent_id any Id of the owning luaentity.
---@field attached_id integer Index in the owner's attached list.

---One attached sub-entity slot of a `pipeworks.LuaEntity`.
---@class pipeworks.AttachedEntityDef
---@field name string
---@field data any Passed to the attached entity `from_data`.
---@field offset vector
---@field entity? core.ObjectRef Live engine object; nil while unloaded.

---Pipeworks tube entity. Not an engine entity: it is a plain table that the
---luaentity system persists to `<world>/luaentities`; methods come from the
---default prototype or the registered one.
---@class pipeworks.LuaEntity
---@field name string Registered entity name.
---@field _id integer
---@field _pos vector
---@field _velocity vector
---@field _acceleration vector
---@field _attached_entities table<integer, pipeworks.AttachedEntityDef>
---@field _attached_entities_master? integer
---@field start_pos? vector Clamped to the map limits on load.
---@field get_id fun(self: pipeworks.LuaEntity): integer
---@field get_pos fun(self: pipeworks.LuaEntity): vector
---@field set_pos fun(self: pipeworks.LuaEntity, pos: vector)
---@field get_velocity fun(self: pipeworks.LuaEntity): vector
---@field set_velocity fun(self: pipeworks.LuaEntity, velocity: vector)
---@field get_acceleration fun(self: pipeworks.LuaEntity): vector
---@field set_acceleration fun(self: pipeworks.LuaEntity, acceleration: vector)
---@field remove fun(self: pipeworks.LuaEntity)
---@field _add_attached fun(self: pipeworks.LuaEntity, index: integer)
---@field _remove_attached fun(self: pipeworks.LuaEntity, index: integer)
---@field _add_loaded fun(self: pipeworks.LuaEntity) Registers the entity as loaded for stepping.
---@field on_activate? fun(self: pipeworks.LuaEntity)
---@field on_step? fun(self: pipeworks.LuaEntity, dtime: number)

---One stack split off by a multi-mode tube routing result.
---@class pipeworks.TubeSplit
---@field velocity vector
---@field itemstack core.ItemStack|string

---The `pipeworks:tubed_item` entity.
---@class pipeworks.TubedItem: pipeworks.LuaEntity
---@field itemstring string
---@field owner? string
---@field tags? table<string, boolean>
---@field set_item fun(self: pipeworks.TubedItem, item: core.ItemStack|string)

---Data of a legacy `pipeworks:tubed_item` engine entity, as saved in its staticdata.
---@class pipeworks.LegacyTubedItemData
---@field start_pos vector
---@field velocity vector
---@field itemstring string

---Runtime state of `pipeworks.luaentity`; functions are defined in `luaentity.lua`.
---@class pipeworks.LuaEntitySystem
---@field entities? table<integer, pipeworks.LuaEntity> Nil until first loaded from disk.
---@field entities_index integer Next candidate id.
---@field registered_entities table<string, table>
