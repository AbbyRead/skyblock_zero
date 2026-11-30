---@meta _

---@class sbz_asteroids
---@field explode fun(pos: vector, asteroid_type: string) Break nodes, form the rock, knock players back.

---@class sbz_api
---@field asteroid_explode fun(pos: vector, asteroid_type: string) Deprecated. Use `sbz_asteroids.explode`.
