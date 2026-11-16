---@meta _

---`on_place` extension for ladders
---@alias LadderPlaceCallback fun(
---    itemstack: ItemStack,
---    placer: ObjectRef?,
---    pointed_thing: PointedThing,
---    recursed?: integer) -- added
---    :ItemStack?

---@class LadderDef: NodeDef
---@field on_place LadderPlaceCallback
