---@meta player_theme

---Resolved theme state of one player. Valid while the stored theme name and
---config strings and the theme table stay the same, so direct meta writes by
---other code are picked up without any invalidation call.
---@class ThemeSnapshot
---@field theme ThemeDef
---@field id string
---@field name_raw string
---@field config_raw string
---@field raw ThemeConfig
---@field config ThemeConfig
---@field colors table<string, ColorString>
---@field list_colors string[]
---@field box_border { width: number, color: string }|nil
---@field slot_icon_color string|false
---@field background string|nil Lazily filled
---@field hypertext string|nil Lazily filled

---@class sbz_ui
