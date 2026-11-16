---@meta _

-- luanti/doc/lua_api.md: Metadata
-- luanti/doc/lua_api.md: Class reference > `MetaDataRef`

--[[
Vector stored in metadata as a string, as produced by `vector.to_string`.
]]
---@alias MetadataTable.vector string

--[[
Any metadata key, across all metadata kinds (item, node, player, storage).
]]
---@alias MetadataTable.fields.keys
--- | MetadataTable.fields.item.keys
--- | MetadataTable.fields.node.keys
--- | MetadataTable.fields.player.keys
--- | MetadataTable.fields.storage.keys

--[[
Any metadata key usable with integer accessors (`set_int`/`get_int`),
across all metadata kinds.
Integers are limited to the s32 range for portability.
]]
---@alias MetadataTable.fields.keys.integer
--- | MetadataTable.fields.item.keys.integer
--- | MetadataTable.fields.node.keys.integer
--- | MetadataTable.fields.player.keys.integer
--- | MetadataTable.fields.storage.keys.integer

--[[
Any metadata key usable with float accessors (`set_float`/`get_float`),
across all metadata kinds. Stored as 64-bit floating-point numbers.
]]
---@alias MetadataTable.fields.keys.number
--- | MetadataTable.fields.item.keys.number
--- | MetadataTable.fields.node.keys.number
--- | MetadataTable.fields.player.keys.number
--- | MetadataTable.fields.storage.keys.number

--[[
Metadata table accepted by `MetaDataRef:from_table`.
Importing replaces all metadata of the target. Any non-table value clears all
metadata. Item table values of the `inventory` field may also be itemstrings.
]]
---@alias MetadataTable.set
--- | MetadataTable.get
--- | MetadataTable.node.set
--- | MetadataTable.item

--[[
Metadata table returned by `MetaDataRef:to_table`.
Has the keys `fields` (key-value storage; all values are strings) and, for
`NodeMetaRef` only, `inventory`.
]]
---@alias MetadataTable.get
--- | MetadataTable.node.get
--- | MetadataTable.item
