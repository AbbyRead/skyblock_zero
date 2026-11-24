---@meta shell

---Leaf sizes the inventory shell is built around; Flow works the window size out from them (`STYLES.full` / `STYLES.lite` in ui/layout.lua).
---@class PerPlayerStyle
---@field is_lite_mode boolean
---@field pagecols integer Item grid columns
---@field pagerows integer Item grid rows
---@field items_per_page integer Computed: pagecols * pagerows
---@field btn_size number Side of the square tab/browser buttons
---@field tab_cols integer Tab buttons per row
---@field tab_rows integer Tab button rows shown before the strip scrolls

---@class sbz_ui
---@field get_layout_style fun(lite: boolean): PerPlayerStyle Layout style for a lite-mode flag; reads no settings (ui/layout.lua)
---@field get_style fun(player: PlayerLike): PerPlayerStyle Layout style for the player: lite or full, by their `lite` setting (inventory/settings.lua)
---@field window_min_size fun(style: PerPlayerStyle): { w: number, h: number } Minimum size of the inventory window, from the metrics and the style; both windows use it (ui/layout.lua)
---@field form flow.Form The inventory window, owned by inventory/shell.lua
