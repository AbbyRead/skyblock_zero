---@meta tube_transport

---@class stube.TubedItem: table
---@field stack ItemStack
---@field owner? string
---@field entity? EntityRef

--- The state of any active tube
--- The node underneath a tube state can be anything, and it can change at any time
--- Therefore it is wise not to store things like direction
---@class stube.TubeState
---@field connections table<integer, stube.TubedItem?> items[wallmounted_dir]=item, items[6] = item at the center
---@field updated_at integer
---@field to_remove? boolean
