---@meta _

-- luanti/doc/lua_api.md: Metadata
-- luanti/doc/lua_api.md: Class reference > `MetaDataRef`

-- ------------------- MetadataTable.*.node special fields ------------------ --

--[[
Keys of the node metadata key-value store that are handled specially.
]]
---@alias MetadataTable.fields.node.keys.special
--- | "formspec"
--- | "infotext"

--[[
Any node metadata key: a special key or an arbitrary string.
]]
---@alias MetadataTable.fields.node.keys
--- | MetadataTable.fields.node.keys.special
--- | string

--[[
Special node metadata keys that hold integers. None are defined.
]]
---@alias MetadataTable.fields.node.keys.integer.special
--- | string

--[[
Node metadata keys usable with integer accessors.
]]
---@alias MetadataTable.fields.node.keys.integer
--- | MetadataTable.fields.node.keys.integer.special
--- | string

--[[
Special node metadata keys that hold floats. None are defined.
]]
---@alias MetadataTable.fields.node.keys.number.special
--- | string

--[[
Node metadata keys usable with float accessors.
]]
---@alias MetadataTable.fields.node.keys.number
--- | MetadataTable.fields.node.keys.number.special
--- | string

-- --------------------------- MetadataTable.node --------------------------- --

--[[
Key-value store of node metadata. All values are stored as strings.
The fields below are handled specially.
]]
---@class MetadataTable.fields.node : {[string]:string?}
--[[
Defines an inventory menu that is opened with the 'place/use' key.
Only works if no `on_rightclick` was defined for the node.
]]
---@field formspec Formspec?
--[[
Text shown on the screen when the node is pointed at.
Line-breaks are applied automatically. Very long text is truncated.
]]
---@field infotext string?

--[[
Node metadata table accepted by `NodeMetaRef:from_table`.
]]
---@alias MetadataTable.node.set
--- | MetadataTable.node.get
--- | _.MetadataTable.node.set

---@class _.MetadataTable.node.set
--[[
Key-value storage of metadata fields. Numbers must be converted to strings.
]]
---@field fields MetadataTable.fields.node?
--[[
Node inventory in table form: keys are list names, values are item tables
(slot IDs starting at 1 mapped to ItemStacks or itemstrings).
]]
---@field inventory InventoryTable?

--[[
Node metadata table returned by `NodeMetaRef:to_table`.
]]
---@class MetadataTable.node.get
--[[
Key-value storage of metadata fields. All values are strings.
]]
---@field fields MetadataTable.fields.node?
--[[
Node inventory in table form: keys are list names, values are item tables
(slot IDs starting at 1 mapped to ItemStacks).
]]
---@field inventory InventoryTable.ItemStack?
