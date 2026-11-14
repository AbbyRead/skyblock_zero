---@meta hotbar_switching

---Switch the hotbar to another row of the inventory.
---
---Every member is meant to be overridden by mods and games.
---@class hotbar_switching
---@field default_controls boolean Enable the default controls (needs the `controls` mod). Default: `true`.
---@field silent boolean Intended to control the chat announcement on switch. Default: `false`. Not read by `switch` yet (see docs/TODO.md).
hotbar_switching = {}

---Decide whether a player may switch their hotbar. Always `true` by default.
---
---Wrap it to add your own restrictions:
---```lua
---local old_can_player_switch = hotbar_switching.can_player_switch
---function hotbar_switching.can_player_switch(player)
---    -- your code, may return false
---    return old_can_player_switch(player)
---end
---```
---@param player PlayerRef
---@return boolean
function hotbar_switching.can_player_switch(player) end

---Shift the player's `player:get_wield_list()` list so another row becomes the hotbar, then announce it in chat.
---
---The hotbar size is taken from `player:hud_get_hotbar_itemcount()`. Does nothing if the list is smaller than two hotbar rows.
---
---Replacing this function replaces the whole action, including the chat message.
---@param player PlayerRef
---@param row integer Usually `1` (move down) or `-1` (move up).
function hotbar_switching.switch(player, row) end
