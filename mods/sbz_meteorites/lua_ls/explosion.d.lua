---@meta _

---@class sbz_meteorites
---@field explode fun(pos: vector, meteorite_type: string) Break nodes, form the rock, knock players back.

---@class sbz_api
---@field meteorite_explode fun(pos: vector, meteorite_type: string) Deprecated. Use `sbz_meteorites.explode`.
