---@meta _

---Progress of one item type in a Meteorite Maker.
---@class sbz_meteorites.Count
---@field current integer Items consumed so far.
---@field max integer Items needed.

---Meteorite Maker progress, keyed by item name; stored serialized in node meta `counts`.
---@alias sbz_meteorites.Counts table<string, sbz_meteorites.Count>

---@class sbz_meteorites.MakerRecipe
---@field type string Meteorite type produced.
---@field requires string[] Item strings, with the needed count.

---@class sbz.EmergingMeteorite.Static
---@field type string
---@field origin vector

---@class sbz.EmergingMeteorite: Entity
---@field type string Meteorite type, also the texture prefix.
---@field origin vector Position of the maker that spawned it.
