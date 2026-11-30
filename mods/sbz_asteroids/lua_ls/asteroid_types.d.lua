---@meta _

---@alias sbz_asteroids.TypeName
---| "matter_blob"
---| "emitter"
---| "antimatter_blob"
---| "strange_blob"
---| string

---Outer and inner materials are [1] and [2]; extra entries are random picks.
---@class sbz_asteroids.TypeDef
---@field [integer] string Node names used for random replacement.
---@field core? string Node placed at the impact point.

---@class sbz_asteroids.AsteroidTypes
---@field get fun(name: string): sbz_asteroids.TypeDef?
---@field exists fun(name: string): boolean
---@field register fun(name: string, definition: sbz_asteroids.TypeDef)
---@field random fun(pos: vector): sbz_asteroids.TypeName Rare types spawn outside the protected area.

---@class sbz_asteroids
---@field asteroid_types sbz_asteroids.AsteroidTypes
---@field register_type fun(name: string, definition: sbz_asteroids.TypeDef)

---@class sbz_api
---@field register_asteroid_type fun(name: string, def: sbz_asteroids.TypeDef) Deprecated, use `register_type`.
