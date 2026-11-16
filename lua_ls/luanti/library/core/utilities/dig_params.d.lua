---@meta _

-- luanti/doc/lua_api.md: Helper functions

--[[
Result of `core.get_dig_params` for a node that cannot be dug.
]]
---@class DigParams.not_diggable
--[[
False if the node cannot be dug with the given tool.
`time` and `wear` are meaningless in this case.
]]
---@field diggable false

--[[
Result for a diggable node, for an item that is not a tool (no wear).
]]
---@class DigParams.item.diggable
--[[
True if the node can be dug.
]]
---@field diggable true
--[[
Time it would take to dig the node, in seconds.
]]
---@field time number

--[[
Result for a diggable node, for a tool.
]]
---@class DigParams.tool.diggable : DigParams.item.diggable
--[[
How much wear would be added to the tool (ignored for non-tools).
]]
---@field wear Tool.wear

--[[
Result of `core.get_dig_params`.
]]
---@alias DigParams
--- | DigParams.not_diggable
--- | DigParams.item.diggable
--- | DigParams.tool.diggable

-- ---------------------------- core.* functions ---------------------------- --

--[[
Simulates an item that digs a node.

* `groups`: node groups of the node that would be dug
* `tool_capabilities`: tool capabilities table of the item
* `wear`: amount of wear the tool starts with. Default: 0
]]
---@nodiscard
---@param groups Groups.node
---@param tool_capabilities ToolCapabilities
---@param wear Tool.wear?
---@return DigParams
function core.get_dig_params(groups, tool_capabilities, wear) end
