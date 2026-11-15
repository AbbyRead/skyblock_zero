---@meta crafting_types

---A single craft type's dynamic sizing override; overrides the static
---`width`/`height` on `CraftTypeDef` for a particular recipe.
---@class CraftDisplaySize
---@field width integer
---@field height integer
---@field items? table<integer, string> Row-major display cells (`width` per row); defaults to the craft's own items

---Craft type as passed to `sbz_ui.register_craft_type`; omitted fields get defaults.
---@class sbz_ui.CraftTypeOptions
---@field description? string Defaults to the type name
---@field icon? string Defaults to the craft guide icon
---@field width? integer Defaults to the standard display size
---@field height? integer Defaults to the standard display size
---@field uses_crafting_grid? boolean Defaults to false
---@field get_shaped_craft_width? fun(craft: UiCraftRecipe): integer|nil Overrides shaped-recipe width detection
---@field dynamic_display_size? fun(craft: UiCraftRecipe): CraftDisplaySize|nil Overrides the static width/height for display

---Registered craft type, with defaults filled in.
---@class CraftTypeDef
---@field description string
---@field icon string|nil
---@field width integer
---@field height integer
---@field uses_crafting_grid boolean|nil
---@field get_shaped_craft_width? fun(craft: UiCraftRecipe): integer|nil Overrides shaped-recipe width detection
---@field dynamic_display_size? fun(craft: UiCraftRecipe): CraftDisplaySize|nil Overrides the static width/height for display
