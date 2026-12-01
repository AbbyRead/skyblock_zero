---@meta _

---@class sbz.AttractorEntity: Entity
---@field type 1|-1 `1` attracts, `-1` repels.
---@field particle_timer number Seconds since the last particle burst.

---@class sbz_asteroids
---@field get_attraction fun(from: vector, to: vector): vector Inverse-square pull of `from` towards `to`.
---@field attract fun(pos: vector, dtime: number, sign: 1|-1, show_particles?: boolean) Pull or push nearby players and asteroids.

---@class sbz_api
---@field get_attraction fun(from: vector, to: vector): vector Deprecated. Use `sbz_asteroids.get_attraction`.
---@field attract_asteroids fun(pos: vector, dtime: number, sign: 1|-1, show_particles?: boolean) Deprecated. Use `sbz_asteroids.attract`.
