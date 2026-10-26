---@meta item_filter

---@class sbz_ui
---@field set_filter fun(player: core.PlayerRef, ctx: PlayerUIState, text: string) Sets the search filter across all categories; call from `on_event` and return true
---@field is_itemdef_listable fun(def: table): boolean Whether an item definition should appear in the browser at all
---@field apply_filter fun(player: core.PlayerRef|nil, filter: string) Re-runs the item filter/sort; call `refresh` afterwards to redraw
