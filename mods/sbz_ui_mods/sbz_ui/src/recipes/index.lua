-- Recipe import pipeline: engine recipes, fuel, mapgen, dig drops, usage index.
local GROUP_PREFIX = sbz_ui.GROUP_PREFIX
local SHAPELESS_CRAFT_WIDTH = 0

local internal = sbz_ui._crafting

---@param recipe sbz_ui.CraftDef
---@return boolean
local function is_recipe_craftable(recipe)
    for _, spec in pairs(recipe.items) do
        local itemname = ItemStack(spec):get_name()
        if string.find(itemname, GROUP_PREFIX) then
            local items = sbz_ui.get_matching_items(itemname)
            if not next(items) then return false end
        else
            local def = core.registered_items[itemname]
            if not def then return false end
            if (def.groups.not_in_craft_guide or 0) ~= 0 then return false end
        end
    end
    return true
end

---Registers every engine craft recipe (`core.get_all_craft_recipes`) for each
---listable item and its aliases, skipping ones with non-listable ingredients.
local function register_normal_craft_recipes()
    local rev_aliases = {}
    for original, newname in pairs(core.registered_aliases) do
        if not rev_aliases[newname] then rev_aliases[newname] = {} end
        table.insert(rev_aliases[newname], original)
    end

    for _, name in ipairs(sbz_ui.items_list) do
        local all_names = {}
        for i, alias in ipairs(rev_aliases[name] or {}) do
            all_names[i] = alias
        end
        table.insert(all_names, name)
        for _, itemname in ipairs(all_names) do
            local recipes = core.get_all_craft_recipes(itemname)
            for _, recipe in ipairs(recipes or {}) do
                -- Engine recipes carry the fields of `sbz_ui.CraftDef` (see its `method` field).
                local ui_recipe = recipe --[[@as sbz_ui.CraftDef]]
                if is_recipe_craftable(ui_recipe) then sbz_ui.register_craft(ui_recipe) end
            end
        end
    end
end

---Registers every engine fuel recipe, if the engine supports enumerating them.
local function register_fuel_recipes()
    if not core.has_feature("get_all_craft_recipes_fuel") then return end

    local recipes = core.get_all_craft_recipes("")
    for i, recipe in ipairs(recipes or {}) do
        sbz_ui.register_craft(recipe --[[@as sbz_ui.CraftDef]])
    end
end

---Records `input` (a name or list of names) as a known input for each name in
---`output`, deduplicating via a `list[output][input] = true` set.
---@param list table<string, table<string, boolean>>
---@param output string|string[]
---@param input string|string[]
local function add_unique_inputs(list, output, input)
    if type(output) == "table" then
        for _, name in pairs(output) do
            add_unique_inputs(list, name, input)
        end
        return
    end

    assert(type(output) == "string")
    local known_inputs = list[output]
    if not known_inputs then
        known_inputs = {}
        list[output] = known_inputs
    end

    if type(input) == "table" then
        for _, name in pairs(input) do
            known_inputs[name] = true
        end
    elseif type(input) == "string" then
        known_inputs[input] = true
    end
end

---@param list table<string, table<string, boolean>> output name to input name set, as built by `add_unique_inputs`
---@param craft_type string
local function register_unique_recipes(list, craft_type)
    for output, inputs in pairs(list) do
        local items = {}
        for k in pairs(inputs) do
            items[#items + 1] = k
        end
        table.sort(items)

        sbz_ui.register_craft {
            type = craft_type,
            items = items,
            output = output,
        }
    end
end

---Registers synthetic recipes for simple decorations and ores so the craft
---guide can show what a mapgen feature can appear on/in.
local function register_mapgen_recipes()
    local decorations = {}
    for _, def in pairs(core.registered_decorations) do
        if def.deco_type == "simple" then add_unique_inputs(decorations, def.decoration, def.place_on) end
    end
    register_unique_recipes(decorations, "mapgen_deco")

    local ores = {}
    for _, def in pairs(core.registered_ores) do
        add_unique_inputs(ores, def.ore, def.wherein)
    end
    register_unique_recipes(ores, "mapgen_ore")
end

---Populates `sbz_ui.items_by_craft_type` from `sbz_ui.crafts_for`.
local function build_craft_type_index()
    local by_type = {}
    sbz_ui.items_by_craft_type = by_type

    local function index_item(type_name, item_name)
        local set = by_type[type_name]
        if not set then
            set = {}
            by_type[type_name] = set
        end
        set[item_name] = true
    end

    for output, recipes in pairs(sbz_ui.crafts_for.recipe) do
        for _, recipe in ipairs(recipes) do
            if recipe.type ~= "fuel" then index_item(recipe.type, output) end
        end
    end
    for ingredient, recipes in pairs(sbz_ui.crafts_for.usage) do
        for _, recipe in ipairs(recipes) do
            if recipe.type == "fuel" then index_item("fuel", ingredient) end
        end
    end
end

---Registers synthetic "digging"/"digging_chance" recipes from a node's `drop` field.
---Parsed by hand: core.get_node_drops returns one random roll, while the guide
---needs every possible drop and whether it is guaranteed or chance-based.
---@param name string
local function register_dig_drops(name)
    local def = core.registered_items[name] --[[@as table]]
    if not def or def.type ~= "node" then return end
    if type(def.drop) == "string" then
        local dstack = ItemStack(def.drop)
        if not dstack:is_empty() and dstack:get_name() ~= name then
            sbz_ui.register_craft {
                type = "digging",
                items = { name },
                output = def.drop,
                width = SHAPELESS_CRAFT_WIDTH,
            }
        end
    elseif type(def.drop) == "table" then
        local drop_guaranteed = {}
        local drop_maybe = {}
        local max_items_left = def.drop.max_items
        local max_start = true
        local drop_items = def.drop.items or {}
        for i = 1, #drop_items do
            if max_items_left ~= nil and max_items_left <= 0 then break end
            local itit = drop_items[i]
            for j = 1, #itit.items do
                local dstack = ItemStack(itit.items[j])
                if not dstack:is_empty() and dstack:get_name() ~= name then
                    local dname = dstack:get_name()
                    local dcount = dstack:get_count()
                    if #itit.items == 1 and itit.rarity == 1 and max_start then
                        if drop_guaranteed[dname] == nil then drop_guaranteed[dname] = 0 end
                        drop_guaranteed[dname] = drop_guaranteed[dname] + dcount

                        if max_items_left ~= nil then
                            max_items_left = max_items_left - 1
                            if max_items_left <= 0 then break end
                        end
                    else
                        if max_items_left ~= nil then max_start = false end
                        if drop_maybe[dname] == nil then drop_maybe[dname] = 0 end
                        drop_maybe[dname] = drop_maybe[dname] + dcount
                    end
                end
            end
        end
        for itemstring, count in pairs(drop_guaranteed) do
            sbz_ui.register_craft {
                type = "digging",
                items = { name },
                output = itemstring .. " " .. count,
                width = SHAPELESS_CRAFT_WIDTH,
            }
        end
        for itemstring, count in pairs(drop_maybe) do
            sbz_ui.register_craft {
                type = "digging_chance",
                items = { name },
                output = itemstring .. " " .. count,
                width = SHAPELESS_CRAFT_WIDTH,
            }
        end
    end
end

--------------------------------------------------------------------------------
-- Startup steps
--------------------------------------------------------------------------------

---Collect the sorted names of every listable item.
local function build_item_list()
    sbz_ui.items_list = {}
    for name, def in pairs(core.registered_items) do
        if sbz_ui.is_itemdef_listable(def) then table.insert(sbz_ui.items_list, name) end
    end

    table.sort(sbz_ui.items_list)
    core.log("info", "[sbz_ui] Inventory size: " .. #sbz_ui.items_list)
end

---Fill `crafts_for.usage` (item -> recipes that use it) and drop recipes whose
---ingredients match no item.
local function build_usage_index()
    -- A recipe is listed under each of its output names; index its usage once.
    ---@type table<UiCraftRecipe, table<string, true>>
    local ingredients_of = {}

    for output_name, recipes in pairs(sbz_ui.crafts_for.recipe) do
        local kept = {}
        for _, recipe in ipairs(recipes) do
            local ingredient_items = ingredients_of[recipe]
            if not ingredient_items then
                ingredient_items = {}
                ingredients_of[recipe] = ingredient_items
                for _, spec in pairs(recipe.items) do
                    local spec_name = ItemStack(spec):get_name()
                    for item_name in pairs(sbz_ui.get_matching_items(spec_name)) do
                        ingredient_items[item_name] = true
                    end
                end
                for item_name in pairs(ingredient_items) do
                    if not sbz_ui.crafts_for.usage[item_name] then sbz_ui.crafts_for.usage[item_name] = {} end
                    table.insert(sbz_ui.crafts_for.usage[item_name], recipe)
                end
            end

            if next(ingredient_items) then table.insert(kept, recipe) end
        end
        -- Drop empty lists so get_recipe_list() is nil for items without recipes
        sbz_ui.crafts_for.recipe[output_name] = next(kept) and kept or nil
    end
end

---Copy `source` (name -> list) into `target`, replacing its contents in place so that
---other holders of `target` keep seeing it.
---@param target table<string, UiCraftRecipe[]>
---@param source table<string, UiCraftRecipe[]>
local function restore_lists(target, source)
    for key in pairs(target) do
        target[key] = nil
    end
    for key, list in pairs(source) do
        target[key] = list
    end
end

---@param lists table<string, UiCraftRecipe[]>
---@return table<string, UiCraftRecipe[]>
local function copy_lists(lists)
    local copy = {}
    for key, list in pairs(lists) do
        local items = {}
        for i, recipe in ipairs(list) do
            items[i] = recipe
        end
        copy[key] = items
    end
    return copy
end

local function import_all_recipes()
    build_item_list()
    sbz_ui.init_matching_cache()
    internal.cache_item_sort_weights()

    -- Gather recipes from the engine registry and from the world definitions
    register_normal_craft_recipes()
    register_fuel_recipes()
    register_mapgen_recipes()
    for _, name in ipairs(sbz_ui.items_list) do
        register_dig_drops(name)
    end

    build_usage_index()
    internal.initialized = true
    internal.sort_all_craft_arrays()
    build_craft_type_index()
end

---Import and index every recipe. Run once by the bootstrap `recipes` phase, after all mods
---registered their recipes. On error the recipe store is rolled back to what it held before
---the call (recipes other mods registered earlier stay), so the phase can be retried.
function sbz_ui.build_recipe_index()
    local recipes_before = copy_lists(sbz_ui.crafts_for.recipe)
    local usage_before = copy_lists(sbz_ui.crafts_for.usage)
    local ok, err = pcall(import_all_recipes)
    if ok then return end
    restore_lists(sbz_ui.crafts_for.recipe, recipes_before)
    restore_lists(sbz_ui.crafts_for.usage, usage_before)
    internal.initialized = false
    error(err, 0)
end
