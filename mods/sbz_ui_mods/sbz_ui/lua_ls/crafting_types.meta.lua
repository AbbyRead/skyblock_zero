---@meta crafting_types

---A single craft type's dynamic sizing override; overrides the static
---`width`/`height` on `CraftTypeDef` for a particular recipe.
---@class CraftDisplaySize
---@field width integer
---@field height integer
---@field items? table<integer, string> Row-major display cells (`width` per row); defaults to the craft's own items

---@class CraftTypeDef
---@field description string
---@field icon string|nil
---@field width integer
---@field height integer
---@field uses_crafting_grid boolean|nil
---@field get_shaped_craft_width? fun(craft: UiCraftRecipe): integer|nil Overrides shaped-recipe width detection
---@field dynamic_display_size? fun(craft: UiCraftRecipe): CraftDisplaySize|nil Overrides the static width/height for display
