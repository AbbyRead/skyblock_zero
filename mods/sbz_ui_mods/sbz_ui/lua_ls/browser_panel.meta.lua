---@meta browser_panel

---Builders for the item browser column and the tab strip; item_browser.lua composes them.
---@class sbz_ui.Browser
---@field tab_buttons fun(player: core.PlayerRef, ctx: PlayerUIState, style: PerPlayerStyle): table Tab button strip, ending with Clear Inventory when permitted
---@field categories fun(player: core.PlayerRef, ctx: PlayerUIState, style: PerPlayerStyle): table Category panel
---@field item_grid fun(ctx: PlayerUIState, style: PerPlayerStyle): table Page of item buttons
---@field status_row fun(ctx: PlayerUIState, style: PerPlayerStyle): table Page number (left) and active filter (right) above the item grid
---@field search_controls fun(player: core.PlayerRef, ctx: PlayerUIState, style: PerPlayerStyle): table Search field (takes the width the buttons leave), paging and sort buttons

---@class sbz_ui
---@field browser sbz_ui.Browser
---@field on_item_click fun(player: core.PlayerRef, ctx: PlayerUIState, name: string): boolean
