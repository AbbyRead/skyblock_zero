---@meta home

---@class sbz_ui.HomePos
---@field x number
---@field y number
---@field z number

---@class sbz_ui
---@field home_pos table<string, sbz_ui.HomePos> Player name to saved home position
---@field home_filename string Path to the plain-text home-position save file
---@field set_home fun(player: core.PlayerRef, pos: vector) Persists a player's home position, rewriting the whole save file
---@field go_home fun(player: core.PlayerRef): boolean Teleports the player to their saved home; false if none is set
