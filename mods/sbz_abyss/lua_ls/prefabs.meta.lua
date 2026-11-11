---@meta _

---Saved contents of one node position.
---@class sbz_realms.PrefabNode
---@field node core.Node.get
---@field meta { fields: table<string, string>, inventory: table<string, string[]> } Inventory lists as itemstrings.

---A saved room interior. Serialized with `core.serialize`, compressed and base64 encoded.
---@class sbz_realms.Prefab: sbz_realms.PrefabBuffer
---@field version 1 Other versions are rejected on load.
---@field size vector Interior plus border, in nodes.
---@field nodes table<vector, sbz_realms.PrefabNode> Keyed by offset from the room's minimum corner.

---Per-player buffer. Holds a `Prefab` (prefab wand) or a copied node configuration (configuration wand);
---an empty table means nothing is buffered yet.
---@class sbz_realms.PrefabBuffer
---@field version 1?
---@field size vector?
---@field nodes table<vector, sbz_realms.PrefabNode>?
---@field node string? Node name the copied configuration belongs to.
---@field data string? Serialized configuration.
