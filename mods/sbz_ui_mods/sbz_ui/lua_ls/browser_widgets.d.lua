---@meta browser_widgets

---@class sbz_ui
---@field tab_buttons fun(player: PlayerRef, ctx: PlayerUIState, style: PerPlayerStyle): table Buttons such as Crafting Grid, Equipment, Recipe Viewer, etc., followed by Clear Inventory for players allowed to use it. Scrolls when it needs more rows than `style.tab_rows`.
---@field category_panel fun(player: PlayerRef, ctx: PlayerUIState, style: PerPlayerStyle): table The recipe_page's item category buttons.
---@field item_grid fun(ctx: PlayerUIState, style: PerPlayerStyle): table The items listed below the category buttons, above the search controls.
---@field status_row fun(ctx: PlayerUIState, style: PerPlayerStyle): table Page counter and filter text; the filter is shortened to keep the row within the grid width.
---@field search_controls fun(player: PlayerRef, ctx: PlayerUIState, style: PerPlayerStyle): table Search and navigation buttons below the item grid; in lite mode the tab buttons follow the navigation row.
