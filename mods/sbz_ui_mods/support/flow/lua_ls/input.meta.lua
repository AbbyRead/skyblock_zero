---@meta input

---Called when an element is used. Return `true` to redraw the form.
---@alias flow.EventCallback fun(player: core.PlayerRef, ctx: flow.Context): boolean?

---Called when the client closes the form. Must not return anything.
---@alias flow.QuitCallback fun(player: core.PlayerRef, ctx: flow.Context)

---@class flow.NodeBase
---@field on_event? flow.EventCallback Called when the element is clicked or submitted.

---@class flow.ContainerBase
---@field bgcolor? string Background color (ColorString). On the root element this sets the form background.
---@field bgimg? string Background image.
---@field bgimg_middle? number Nine-slice inset of `bgimg`.
---@field on_quit? flow.QuitCallback Called when the client closes the form. Not called when another form replaces it.
