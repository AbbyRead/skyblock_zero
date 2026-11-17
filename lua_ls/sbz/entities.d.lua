---@meta

---Fields set by fake-player mods.
---@class PlayerRef
---@field is_fake_player? boolean

---Thrown or timed entity that remembers who created it.
---@class sbz.OwnedEntity: Entity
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
---@class ItemEntity: Entity
---@field itemstring string

---Invisible entity attached to a player that renders their wielded item.
---@class visible_wielditem.Entity: Entity
---@field _player PlayerRef Player the entity is attached to.
---@field _item ItemStack Item currently displayed.
---@field _force_resend fun(self: visible_wielditem.Entity)
---@field _update_attachment fun(self: visible_wielditem.Entity)
---@field _set_player fun(self: visible_wielditem.Entity, player: PlayerRef)
---@field _set_item fun(self: visible_wielditem.Entity, item: ItemStack)
---@field _refresh fun(self: visible_wielditem.Entity)
---@field _remove fun(self: visible_wielditem.Entity)
