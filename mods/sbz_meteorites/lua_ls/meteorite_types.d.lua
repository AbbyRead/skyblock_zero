---@meta _

---@alias sbz_meteorites.TypeName
---| "matter_blob"
---| "emitter"
---| "antimatter_blob"
---| "strange_blob"
---| string

---Outer and inner materials are [1] and [2]; extra entries are random picks.
---@class sbz_meteorites.TypeDef
---@field [integer] string Node names used for random replacement.
---@field core? string Node placed at the impact point.

---@class sbz_meteorites.MeteoriteTypes
---@field get fun(name: string): sbz_meteorites.TypeDef?
---@field exists fun(name: string): boolean
---@field register fun(name: string, definition: sbz_meteorites.TypeDef)
---@field random fun(pos: vector): sbz_meteorites.TypeName Rare types spawn outside the protected area.

---@class sbz_meteorites
---@field meteorite_types sbz_meteorites.MeteoriteTypes
---@field register_type fun(name: string, definition: sbz_meteorites.TypeDef)

---@class sbz_api
---@field register_meteorite_type fun(name: string, def: sbz_meteorites.TypeDef) Deprecated, use `register_type`.
