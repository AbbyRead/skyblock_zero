---@meta popover

---Experimental. Side of the parent a popover appears on.
---@alias flow.PopoverSide
---| '"bottom"'
---| '"top"'
---| '"left"'
---| '"right"'

---@class flow.NodeBase
---@field side? flow.PopoverSide Popover side, set on the popover itself. Defaults to `bottom`.

---@class flow.ContainerBase
---@field popover? flow.Node Experimental. Element drawn over the others, anchored to this one.
---@field on_close_popover? flow.EventCallback Called when the player clicks outside the popover.
