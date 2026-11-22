---@meta settings

---@class sbz_ui
---@field get_setting fun(player: PlayerRef|string|nil, key: string): boolean|number|string|nil Effective value: the player's stored choice, else the server default. A nil player (or name) gives the server default; the result is nil only for an unknown key.
---@field set_setting fun(player: PlayerRef, key: string, value: boolean|number|string): boolean Store a player's choice and redraw their inventory when the effective value changed. Returns whether it changed.
