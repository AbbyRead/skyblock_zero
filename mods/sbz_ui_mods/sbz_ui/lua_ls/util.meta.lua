---@meta util

---Any player reference the API accepts.
---@alias PlayerLike core.PlayerRef

---@class sbz_ui
---@field strip_escapes fun(s: string): string Alias of `core.strip_escapes`
---@field plain_text fun(player: core.PlayerRef, text: string): string Text with translation and color escapes resolved, for sizing and wrapping
