---@meta embed

---@class flow.EmbedFields
---@field name? string Name of the embed. If set, the form gets its own context at `ctx[name]` and field names are prefixed.
---@field player? core.PlayerRef Only needed for flow versions before 2025-06-17.

---@class flow.Form
---@field embed fun(self: flow.Form, fields?: flow.EmbedFields): flow.Node Use the form as an element of another form. Experimental.
