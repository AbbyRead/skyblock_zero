---@meta lookup_refill

---Engine ItemDef extensions read by the creative refill slot.
---@class ItemDef
---@field wear_represents? string What the wear bar shows (from unified_inventory); defaults to "mechanical_wear", the only kind the refill slot resets
---@field on_refill? fun(stack: ItemStack): ItemStack Replaces the default refill; returns the refilled stack

---@class sbz_ui
---@field build_refill_slot fun(player: PlayerRef): table Creative refill slot with its label, for pages that place it themselves. A stack dropped in it is refilled (creative mode only).
