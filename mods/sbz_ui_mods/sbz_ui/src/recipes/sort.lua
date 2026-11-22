-- Item sort weights and recipe list ordering.
local GROUP_PREFIX = sbz_ui.GROUP_PREFIX
local GROUP_PREFIX_LEN = string.len(GROUP_PREFIX)
local DEFAULT_SORT_WEIGHT = 0

---@param def ItemDef|nil
---@param context "browser"|"recipe"
---@return number
local function compute_item_sort_weight(def, context)
    if not def then return DEFAULT_SORT_WEIGHT end
    local specific = context == "recipe" and def.ui_sort_recipe or def.ui_sort_browser
    if specific ~= nil then return specific end
    return def.ui_sort_order or DEFAULT_SORT_WEIGHT
end

---@type { browser: table<string, number>, recipe: table<string, number> }
sbz_ui.item_sort_weight = {
    browser = {},
    recipe = {},
}

---Populates `sbz_ui.item_sort_weight` for every registered item.
local function cache_item_sort_weights()
    for name, def in pairs(core.registered_items) do
        sbz_ui.item_sort_weight.browser[name] = compute_item_sort_weight(def, "browser")
        sbz_ui.item_sort_weight.recipe[name] = compute_item_sort_weight(def, "recipe")
    end
end

---@param craft UiCraftRecipe
---@param use_output boolean
---@return string|nil
local function recipe_sort_item(craft, use_output)
    if use_output then
        local out = craft.output[1]
        return out and out:get_name()
    end
    local first_item = craft.items[1]
    if not first_item then return nil end
    local specname = ItemStack(first_item):get_name()
    if specname:sub(1, GROUP_PREFIX_LEN) == GROUP_PREFIX then return nil end
    return specname
end

---@param craft UiCraftRecipe
---@param use_output boolean
---@return number
local function recipe_sort_weight(craft, use_output)
    local item = recipe_sort_item(craft, use_output)
    return item and sbz_ui.item_sort_weight.recipe[item] or DEFAULT_SORT_WEIGHT
end

---@param recipes UiCraftRecipe[]
---@param use_output boolean
local function sort_recipe_array(recipes, use_output)
    local helper = {}
    for i, recipe in ipairs(recipes) do
        helper[i] = {
            recipe = recipe,
            order = i,
            canonical = not use_output and recipe.canonical and 1 or 0,
            priority = recipe.priority or 0,
            weight = recipe_sort_weight(recipe, use_output),
        }
    end
    table.sort(helper, function(a, b)
        if a.canonical ~= b.canonical then return a.canonical > b.canonical end
        if a.priority ~= b.priority then return a.priority > b.priority end
        if a.weight ~= b.weight then return a.weight < b.weight end
        return a.order < b.order
    end)
    for i = 1, #helper do
        recipes[i] = helper[i].recipe
    end
end

---Sorts every entry of `sbz_ui.crafts_for.recipe`/`.usage` in place.
local function sort_all_craft_arrays()
    for _, recipes in pairs(sbz_ui.crafts_for.recipe) do
        sort_recipe_array(recipes, false)
    end
    for _, recipes in pairs(sbz_ui.crafts_for.usage) do
        sort_recipe_array(recipes, true)
    end
end

-- Called by crafting_index during deferred init.
sbz_ui._crafting.cache_item_sort_weights = cache_item_sort_weights
sbz_ui._crafting.sort_all_craft_arrays = sort_all_craft_arrays
