---@meta equipment

---@class EquipmentInfo
---@field list string Slot list name
---@field index integer Slot number
---@field kind "storage"|"utility" Kind of the item
---@field joined boolean|nil Re-applied on join
---@field left boolean|nil Cleared on leave
---@field died boolean|nil Cleared on death
---@field respawned boolean|nil Re-applied on respawn
---@field toggled boolean|nil Switched with the On/Off button
---@field removed boolean|nil Removed by sbz_ui.collect_equipment

---Argument of `core.register_allow_player_inventory_action`; which fields are set depends on the action.
---@class PlayerInventoryActionInfo
---@field count integer Moves only
---@field from_list string|nil Moves only
---@field from_index integer|nil Moves only
---@field to_list string|nil Moves only
---@field listname string|nil Puts and takes only
---@field index integer|nil Puts and takes only
---@field stack ItemStack|nil Puts and takes only

---@class EquipmentDef
---@field kind "storage"|"utility"
---@field capacity integer|nil Storage slots (storage kind)
---@field item table|nil Tool definition; when set, the item is registered too
---@field toggleable boolean|nil Show an On/Off button (utility kind; default true)
---@field can_equip? fun(player: PlayerRef, stack: ItemStack, info: EquipmentInfo): boolean|nil
---@field on_equip fun(player: PlayerRef, stack: ItemStack, info: EquipmentInfo)|nil
---@field on_unequip fun(player: PlayerRef, stack: ItemStack, info: EquipmentInfo)|nil
---@field on_step fun(player: PlayerRef, stack: ItemStack, dtime: number)|nil Runs only for worn, switched-on items

---@class sbz_ui
