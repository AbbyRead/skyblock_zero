---@meta

---One slot of a liquid inventory.
---@class sbz.LiquidStack
---@field name string Liquid source node name, or "any" when empty
---@field count integer

---Liquid inventory stored serialized in node meta key `liquid_inv`.
---Re-serialize with `core.serialize` and write back after changing it.
---@class sbz.LiquidInv: sbz.LiquidStack[]
---@field max_count_in_each_stack integer
