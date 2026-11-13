---@meta categories

---Config accepted by `sbz_ui.register_category`; any field may be omitted to
---leave that aspect of an already-registered category unchanged.
---@class CategoryDef
---@field symbol string|nil Item name shown as the category's button icon
---@field label string|nil Display name; defaults to the category's internal name
---@field description string|nil Second tooltip line explaining what belongs here
---@field index number|nil Sort position among categories
---@field condition (fun(player: PlayerRef): boolean)|nil Returns false to hide the button for that player
---@field items string[]|nil Item names to add to the category immediately

---A registered category's own stored fields (as kept in `sbz_ui.registered_categories`).
---`index` is only present once `sbz_ui.set_category_index` (or `register_category`'s
---`config.index`) has been called; until then `update_category_list` uses index 0 and sorts by name.
---@class RegisteredCategoryDef
---@field symbol string
---@field label string
---@field description string|nil
---@field index number|nil
---@field condition (fun(player: PlayerRef): boolean)|nil

---A resolved entry in `sbz_ui.category_list`, always fully populated
---(unlike `CategoryDef`, whose fields are optional overrides).
---@class CategoryListEntry
---@field name string
---@field label string
---@field description string
---@field symbol string
---@field index number
---@field condition (fun(player: PlayerRef): boolean)|nil

---Result of `sbz_ui.get_group_item` for a given `group:`-style spec.
---@class GroupItemResult
---@field item string|nil The best representative item for the group, if any match
---@field sole boolean Whether `item` is the only matching item

---@class sbz_ui
