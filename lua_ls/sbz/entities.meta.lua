---@meta

---Fields set by fake-player mods.
---@class core.PlayerRef
---@field is_fake_player? boolean

---Thrown or timed entity that remembers who created it.
---@class sbz.OwnedEntity: core.Entity
---@field owner string Name of the player that created it.
---@field direction vector Throw direction.
---@field time number Seconds left before it detonates.
---@field _last_velocity? vector
---@field _object_collision_delay? number

---Static data passed to `add_entity` by thrown projectiles (serialized).
---@class sbz.ProjectileStatic
---@field owner string
---@field direction vector
---@field vel vector Thrower velocity, added to the launch speed.

---Engine entity for dropped items (`__builtin:item`).
---@class core.ItemEntity: core.Entity
---@field itemstring string
