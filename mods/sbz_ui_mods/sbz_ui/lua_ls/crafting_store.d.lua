---@meta crafting_store

---Input item to replacement item pair, as in the engine's `replacements`.
---@alias CraftReplacement [Item.namelike, Item.name]

---A shaped/shapeless recipe as sbz_ui stores it internally, distinct from
---the engine's `CraftRecipe` union (`third_party/luanti_lsp_defs/library/defs/crafting/`),
---which can't be extended here since it's a discriminated alias, not a class.
---Passed to `sbz_ui.register_craft` with a looser shape (`output` may be a
---string, table, or ItemStack); once stored in `sbz_ui.crafts_for`, `output`
---has been normalized to `ItemStack[]`.
---@class UiCraftRecipe
---@field type? string Custom types like "digging", "fuel", "shaped", etc.
---@field method? string Expected by engine output, removed during normalization
---@field output any string|table|ItemStack|ItemStack[] before normalization
---@field replacements? CraftReplacement[]
---@field items string[] Input item/group specs
---@field width integer|nil Shaped recipe width; `0`/`nil` implies shapeless
---@field priority number|nil Higher priority recipes sort first
---@field canonical boolean|nil Main way to get the output; sorts before `priority` in recipe lists

---Private state shared between the crafting_* files; not public API.
---@class sbz_ui.CraftingInternal
---@field initialized boolean True once recipes are imported and indexed
---@field cache_item_sort_weights? fun() Set by crafting_sort.lua
---@field sort_all_craft_arrays? fun() Set by crafting_sort.lua

---@class sbz_ui
---@field CRAFT_GRID_WIDTH integer Width of the player's "craft" list
---@field CRAFT_GRID_HEIGHT integer Height of the player's "craft" list
---@field GROUP_PREFIX string Prefix of group ingredient specs (`"group:"`)
---@field MATCH_ALL_AMOUNT integer `amount` value meaning "as many as possible"
---@field DEFAULT_STACK_MAX integer The `default_stack_max` setting, or 256 when unset
---@field get_recipe_list fun(output: string): UiCraftRecipe[]|nil
---@field get_usage_list fun(output: string): UiCraftRecipe[]|nil
---@field get_registered_outputs fun(): string[]