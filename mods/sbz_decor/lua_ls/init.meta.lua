---@meta _

---`on_place` extension for ladders
---@alias LadderPlaceCallback fun(
---    itemstack: core.ItemStack,
---    placer: core.ObjectRef?,
---    pointed_thing: core.PointedThing,
---    recursed?: integer) -- added
---    :core.ItemStack?

---@class LadderDef: core.NodeDef
---@field on_place LadderPlaceCallback