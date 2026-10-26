---@meta item_browser

---Leaf sizes the inventory shell is built around; Flow works the window size out from them (`STYLES.full` / `STYLES.lite` in item_browser.lua).
---@class PerPlayerStyle
---@field is_lite_mode boolean
---@field pagecols integer Item grid columns
---@field pagerows integer Item grid rows
---@field items_per_page integer Computed: pagecols * pagerows
---@field btn_size number Side of the square tab/browser buttons
---@field tab_cols integer Tab buttons per row
---@field tab_rows integer Tab button rows shown before the strip scrolls

---@class sbz_ui
---@field form table Flow form of the whole inventory
---@field get_style fun(player: PlayerLike): PerPlayerStyle
