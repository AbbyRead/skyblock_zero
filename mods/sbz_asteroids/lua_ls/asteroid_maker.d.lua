---@meta _

---Progress of one item type in a Asteroid Maker.
---@class sbz_asteroids.Count
---@field current integer Items consumed so far.
---@field max integer Items needed.

---Asteroid Maker progress, keyed by item name; stored serialized in node meta `counts`.
---@alias sbz_asteroids.Counts table<string, sbz_asteroids.Count>

---@class sbz_asteroids.MakerRecipe
---@field type string Asteroid type produced.
---@field requires string[] Item strings, with the needed count.

---@class sbz.EmergingAsteroid.Static
---@field type string
---@field origin vector

---@class sbz.EmergingAsteroid: Entity
---@field type string Asteroid type, also the texture prefix.
---@field origin vector Position of the maker that spawned it.
