---@meta _

---@class sbz.AttractorEntity: Entity
---@field type 1|-1 `1` attracts, `-1` repels.
---@field particle_timer number Seconds since the last particle burst.

---@class sbz_meteorites
---@field get_attraction fun(from: vector, to: vector): vector Inverse-square pull of `from` towards `to`.
---@field attract fun(pos: vector, dtime: number, sign: 1|-1) Pull or push nearby players and meteorites.

---@class sbz_api
---@field get_attraction fun(from: vector, to: vector): vector Deprecated. Use `sbz_meteorites.get_attraction`.
---@field attract_meteorites fun(pos: vector, dtime: number, sign: 1|-1) Deprecated. Use `sbz_meteorites.attract`.
