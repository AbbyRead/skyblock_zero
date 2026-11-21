---@meta item_click

---@class sbz_ui
---@field on_item_click fun(player: PlayerRef, ctx: PlayerUIState, clicked_item: string): boolean Click on an item button: a `group:` item sets the search filter; otherwise opens the craft guide on the item (a second click on the guide's own item swaps recipe and usage), or in creative mode outside the guide gives a full stack. Returns true when the form needs a redraw.
