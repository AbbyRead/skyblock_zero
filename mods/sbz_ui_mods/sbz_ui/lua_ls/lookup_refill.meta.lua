---@meta lookup_refill

---Engine ItemDef extensions read by the creative refill slot.
---@class ItemDef
---@field wear_represents? string What the wear bar shows (from unified_inventory); defaults to "mechanical_wear", the only kind the refill slot resets
---@field on_refill? fun(stack: core.ItemStack): core.ItemStack Replaces the default refill; returns the refilled stack
