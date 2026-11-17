---@meta hotbar_switching

---Switch the hotbar to another row of the inventory.
---
---Every member is meant to be overridden by mods and games.
---@class hotbar_switching
---@field default_controls boolean Enable the default controls (needs the `controls` mod). Default: `true`.
---@field silent boolean Intended to control the chat announcement on switch. Default: `false`. Not read by `switch` yet (see docs/TODO.md).
---@field can_player_switch fun(player: PlayerRef): boolean Decide whether a player may switch their hotbar. Always `true` by default. Wrap it to add restrictions.
---@field switch fun(player: PlayerRef, row: integer) Shift the wield list so another row becomes the hotbar, then announce it in chat. `row` is usually `1` (move down) or `-1` (move up). Replacing it replaces the whole action, including the chat message. Does nothing if the list is smaller than two hotbar rows.
hotbar_switching = {}
