---@meta util

---Any player reference the API accepts.
---@alias PlayerLike PlayerRef

---@class sbz_ui
---@field plain_text fun(player: PlayerRef, text: string): string Text with translation and color escapes resolved. Sizing or wrapping must not split an escape: the client logs an error for each.
---@field default_palette Palette Gruvbox-derived fallback color palette
---@field play_click fun(player_name: string)
---@field play_page_turn fun(player_name: string)
---@field play_error fun(player_name: string) Low-pitched click for failures.
---@field clicking fun(handler: fun(player: PlayerRef, ctx: table, ...): boolean|nil): fun(player: PlayerRef, ctx: table, ...): boolean|nil Wrap an on_event handler so it plays the click sound first.
---@field can_give fun(player: PlayerRef): boolean
---@field can_use_trash fun(player: PlayerRef): boolean
---@field can_clear_inventory fun(player: PlayerRef): boolean Follows core.is_creative_enabled so the button matches the rest of the creative UI.
---@field clear_inventory fun(player: PlayerRef) Empty the main inventory.
