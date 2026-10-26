---@meta

---Display entity attached to a shop node.
---@class smartshop.Entity: core.Entity
---@field pos? vector Shop node position. Set before calling `api.get_entity`.
---@field index? integer Slot index.
---@field item? string Displayed item name.
---@field items? string[] Displayed item names, for the quad sprite.

---Serialized staticdata of the display entities. Empty or corrupt data deserializes to nil.
---@alias smartshop.QuadSpriteData [vector, string[]] Shop position, item names.
---@alias smartshop.SingleSpriteData [vector, integer, string] Shop position, slot index, item name.
---@alias smartshop.SingleUprightSpriteData [vector, string] Shop position, item name.
