-- Recipe store: shared constants, canonical tagging, register_craft, getters,
-- and the core.register_craft hook that accepts `canonical = true`.
local GROUP_PREFIX = "group:"
local SHAPELESS_CRAFT_WIDTH = 0
local DEFAULT_GRID_SIZE = 3
local MATCH_ALL_AMOUNT = -1

-- Private state shared between the crafting_* files; not public API.
---@type sbz_ui.CraftingInternal
sbz_ui._crafting = { initialized = false }
local internal = sbz_ui._crafting

-- Shared with craft_page.lua and craftguide_page.lua.
sbz_ui.CRAFT_GRID_WIDTH = DEFAULT_GRID_SIZE -- Size of the player's "craft" list
sbz_ui.CRAFT_GRID_HEIGHT = DEFAULT_GRID_SIZE
sbz_ui.GROUP_PREFIX = GROUP_PREFIX -- Prefix of group ingredient specs, e.g. "group:wood"
sbz_ui.MATCH_ALL_AMOUNT = MATCH_ALL_AMOUNT -- `amount` meaning "as many as possible"
-- Upper bound for give/craft amounts. No API exposes the engine default (99 per
-- the API docs), so read the same setting; the 256 fallback is SBZ's own value.
-- Per-item limits use ItemStack:get_stack_max() instead.
sbz_ui.DEFAULT_STACK_MAX = tonumber(core.settings:get("default_stack_max")) or 256

---Recipes producing/consuming each item name
---@type { recipe: table<string, UiCraftRecipe[]>, usage: table<string, UiCraftRecipe[]> }
sbz_ui.crafts_for = { usage = {}, recipe = {} }
---Sorted list of all listable item names
---@type string[]
sbz_ui.items_list = {}

-- Canonical recipes: the main way(s) to get an output. Matched by output plus ingredient multiset.
---@type table<string, true>
local canonical_keys = {}

---@param value sbz_ui.OutputSpec|nil
---@param out string[]?
---@return string[]
local function stack_strings(value, out)
    out = out or {}
    if type(value) == "table" then
        for _, v in pairs(value) do
            stack_strings(v, out)
        end
    elseif value ~= nil and value ~= "" then
        -- Only a string or ItemStack is left; LuaLS cannot drop the nominal `sbz.ItemStackList` via type().
        out[#out + 1] = ItemStack(value --[[@as string|ItemStack]]):to_string()
    end
    return out
end

---Item or group names of the ingredients; nesting is flattened.
---@param recipe sbz_ui.IngredientSpec|nil
---@param out string[]?
---@return string[]
local function ingredient_names(recipe, out)
    out = out or {}
    if type(recipe) == "table" then
        for _, v in pairs(recipe) do
            ingredient_names(v, out)
        end
    elseif type(recipe) == "string" and recipe ~= "" then
        out[#out + 1] = recipe:match("^%S+")
    end
    return out
end

---@param output sbz_ui.OutputSpec|nil
---@param ingredients sbz_ui.IngredientSpec|nil
---@return string
local function craft_key(output, ingredients)
    local outs, ins = stack_strings(output), ingredient_names(ingredients)
    table.sort(outs)
    table.sort(ins)
    return table.concat(outs, ",") .. "|" .. table.concat(ins, ",")
end

---Mark a recipe as canonical without editing its registration. `def` takes the same
---`output` and `recipe` (or `items`) fields as core.register_craft.
---@param def { output?: sbz_ui.OutputSpec, recipe?: sbz_ui.IngredientSpec, items?: sbz_ui.IngredientSpec }
function sbz_ui.tag_canonical_craft(def)
    canonical_keys[craft_key(def.output, def.recipe or def.items)] = true
end

---Register a recipe. Normalizes `output` into an `ItemStack` list.
---@param options sbz_ui.CraftDef
---@return UiCraftRecipe? recipe The stored recipe; nil when `options.output` is missing.
function sbz_ui.register_craft(options)
    if not options.output then return end

    options.method = nil
    assert(type(options.items) == "table")

    if internal.initialized then
        core.log(
            "warning",
            "[sbz_ui] Recipe registered too late: "
                .. dump(options.output):gsub("[\t\n]", " ")
                .. ". It might not show up correctly."
        )
    end

    -- The engine reports shapeless recipes as type "normal" with width 0
    if options.type == "normal" and options.width == SHAPELESS_CRAFT_WIDTH then
        ---@type sbz_ui.CraftDef
        local shapeless = { output = options.output, items = options.items }
        for key, value in pairs(options) do
            shapeless[key] = value
        end
        shapeless.type = "shapeless"
        shapeless.width = SHAPELESS_CRAFT_WIDTH
        options = shapeless
    end

    ---@type ItemStack[]
    local stacks = {}
    do
        local outputs = options.output
        if type(outputs) == "string" then
            outputs = { outputs }
        elseif type(outputs) == "userdata" then
            outputs = {
                outputs --[[@as ItemStack]],
            }
        end
        assert(type(outputs) == "table", "Invalid 'output' field: " .. type(options.output))

        for _, itemstack in
            ipairs(outputs --[=[@as (string|ItemStack)[]]=])
        do
            local stack = ItemStack(itemstack)
            if not stack:is_empty() then table.insert(stacks, stack) end
        end
    end
    options.output = stacks
    -- Stored as-is, so the caller's table is normalized in place; only the
    -- shapeless conversion above stores a copy.
    local recipe = options --[[@as UiCraftRecipe]]

    if not recipe.canonical and canonical_keys[craft_key(recipe.output, recipe.items)] then recipe.canonical = true end

    local fake_output = #recipe.output > 0 and recipe.output or { ItemStack("") }

    for _, itemstack in ipairs(fake_output) do
        local item_name = itemstack:get_name()
        if not sbz_ui.crafts_for.recipe[item_name] then sbz_ui.crafts_for.recipe[item_name] = {} end
        table.insert(sbz_ui.crafts_for.recipe[item_name], recipe)
    end

    for _, itemstack in ipairs(fake_output) do
        local item_name = itemstack:get_name()
        for _, callback in ipairs(sbz_ui.craft_registered_callbacks) do
            callback(item_name, recipe)
        end
    end

    return recipe
end

--  Based on get_recipe_list2 from unified_inventory (requires table indexing)
function sbz_ui.get_recipe_list(output)
    assert(type(output) == "string")
    return sbz_ui.crafts_for.recipe[output]
end

function sbz_ui.get_usage_list(output)
    return sbz_ui.crafts_for.usage[output]
end

function sbz_ui.get_registered_outputs()
    local outputs = {}
    for item_name, _ in pairs(sbz_ui.crafts_for.recipe) do
        table.insert(outputs, item_name)
    end
    return outputs
end

-- Hook into core.register_craft

-- Let core.register_craft accept `canonical = true`; the engine never sees the field.
local engine_register_craft = core.register_craft
---@param def CraftingRecipeDef|{ canonical?: boolean }
local function register_craft(def)
    if def.canonical then
        -- canonical is only meaningful on recipes that have an output
        sbz_ui.tag_canonical_craft(def)
        def = table.copy(def)
        def.canonical = nil
    end
    return engine_register_craft(def)
end
core.register_craft = register_craft
