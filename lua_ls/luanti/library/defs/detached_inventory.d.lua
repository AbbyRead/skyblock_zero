---@meta _

-- luanti/doc/lua_api.md: Definition tables > Detached inventory callbacks

--[[
Called when a player wants to move items inside the inventory.
Return value: amount of items allowed to move.
]]
---@alias DetachedInventoryCallbacks.allow_move fun(inv:InvRef, from_list:InventoryList, from_index:int, to_list:InventoryList, to_index:int, count:int, player:PlayerRef):int?

--[[
Called when a player wants to put something into the inventory.
Return value: amount of items allowed to put.
Return value -1: Allow and don't modify destination item.
]]
---@alias DetachedInventoryCallbacks.allow_put fun(inv:InvRef, listname:InventoryList, index:int, stack:ItemStack, player:PlayerRef):int?

--[[
Called when a player wants to take something out of the inventory.
Return value: amount of items allowed to take.
Return value -1: Allow and don't modify source item.
]]
---@alias DetachedInventoryCallbacks.allow_take fun(inv:InvRef, listname:InventoryList, index:int, stack:ItemStack, player:PlayerRef):int?

--[[
Called after the move happened, according to what was allowed.
No return value.
]]
---@alias DetachedInventoryCallbacks.on_move fun(inv:InvRef, from_list:InventoryList, from_index:int, to_list:InventoryList, to_index:int, count:int, player:PlayerRef)

--[[
Called after the put happened, according to what was allowed.
No return value.
]]
---@alias DetachedInventoryCallbacks.on_put fun(inv:InvRef, listname:InventoryList, index:int, stack:ItemStack, player:PlayerRef)

--[[
Called after the take happened, according to what was allowed.
No return value.
]]
---@alias DetachedInventoryCallbacks.on_take fun(inv:InvRef, listname:InventoryList, index:int, stack:ItemStack, player:PlayerRef)

--[[
Detached inventory callbacks

Used by `core.create_detached_inventory`.
]]
---@class DetachedInventoryCallbacks
--[[
See `DetachedInventoryCallbacks.allow_move`.
]]
---@field allow_move DetachedInventoryCallbacks.allow_move?
--[[
See `DetachedInventoryCallbacks.allow_put`.
]]
---@field allow_put DetachedInventoryCallbacks.allow_put?
--[[
See `DetachedInventoryCallbacks.allow_take`.
]]
---@field allow_take DetachedInventoryCallbacks.allow_take?
--[[
See `DetachedInventoryCallbacks.on_move`.
]]
---@field on_move DetachedInventoryCallbacks.on_move?
--[[
See `DetachedInventoryCallbacks.on_put`.
]]
---@field on_put DetachedInventoryCallbacks.on_put?
--[[
See `DetachedInventoryCallbacks.on_take`.
]]
---@field on_take DetachedInventoryCallbacks.on_take?
