---@meta crafting_store

---Input item (name or group) to replacement item name pair, as in the engine's `replacements`.
---@alias CraftReplacement [string, string]

---Recipe `output` as engine recipes and `sbz_ui.register_craft` take it, before
---normalization into `sbz.ItemStackList`.
---@alias sbz_ui.OutputSpec string|ItemStack|sbz.ItemStackList|(string|ItemStack)[]

---Recipe ingredients: an item or group name, or a list of these (rows of a shaped
---recipe nest one level deeper). Stack strings (`"name 2"`) are allowed.
---@alias sbz_ui.IngredientSpec string|sbz_ui.IngredientSpec[]

---Recipe as passed to `sbz_ui.register_craft`. `output` is loose here;
---registration normalizes it in place into `UiCraftRecipe.output`, so the
---same table must be read as `UiCraftRecipe` (or a subclass) afterwards.
---@class sbz_ui.CraftDef
---@field type? string Custom types like "digging", "fuel", "shaped", etc.
---@field method? string Expected by engine output, removed during normalization
---@field output string|ItemStack|(string|ItemStack)[]
---@field replacements? CraftReplacement[]
---@field items (string|ItemStack)[] Input item/group specs (stacks carry count and metadata)
---@field width? integer Shaped recipe width; `0`/`nil` implies shapeless
---@field priority? number Higher priority recipes sort first
---@field canonical? boolean Main way to get the output
---@field [string] any Further keys read by the crafting UI (e.g. `ui_category`).

---A recipe as sbz_ui stores it (`sbz_ui.crafts_for`), distinct from the
---engine's `CraftRecipe` union, which can't be extended here since it's a
---discriminated alias, not a class. Never an itemstring: read `output[1]`,
---not `output`, when a single result is needed.
---@class UiCraftRecipe
---@field type? string Custom types like "digging", "fuel", "shaped", etc.
---@field output sbz.ItemStackList Normalized by registration. May be empty.
---@field replacements? CraftReplacement[]
---@field items (string|ItemStack)[] Input item/group specs (stacks carry count and metadata)
---@field width integer|nil Shaped recipe width; `0`/`nil` implies shapeless
---@field priority number|nil Higher priority recipes sort first
---@field canonical boolean|nil Main way to get the output; sorts before `priority` in recipe lists
---@field time number|nil Cooking or burning time in seconds, set by newer engines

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
