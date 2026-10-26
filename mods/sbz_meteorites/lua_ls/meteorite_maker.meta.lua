---@meta

---Progress of one item type in a Meteorite Maker.
---@class sbz_meteorites.Count
---@field current integer Items consumed so far.
---@field max integer Items needed.

---Meteorite Maker progress, keyed by item name; stored serialized in node meta `counts`.
---@alias sbz_meteorites.Counts table<string, sbz_meteorites.Count>
