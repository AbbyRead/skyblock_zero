--[[
Some of the recipe stuff:tm:

"Single" craft matching: O(1)
Other: O(n) (may change, only if needed)

Use this/extend this for crafts that are meant for machines.
Do not use for purely unified inventory crafts

This doesn't support any crafts with metadata or wear info
]]

---@class sbz_api.RecipeApi
sbz_api.recipe = {
    registered_craft_types = {},
    registered_crafts = {},
    registered_crafts_by_type_single = {},
    registered_crafts_by_type = {},
}

local reg_crafts = sbz_api.recipe.registered_crafts -- Unordered
local reg_crafts_by_type_single = sbz_api.recipe.registered_crafts_by_type_single
local reg_crafts_by_type = sbz_api.recipe.registered_crafts_by_type
local reg_craft_types = sbz_api.recipe.registered_craft_types

---@param def sbz_api.CraftType
function sbz_api.recipe.register_craft_type(def)
    assert(def.type, "It needs a name")

    -- Copy so the caller's table is not modified or given a metatable.
    ---@type sbz_api.CraftType
    local options = { type = def.type }
    for key, value in pairs(def) do
        options[key] = value
    end
    if def.single then
        reg_crafts_by_type_single[def.type] = {}
        options.width = 1
        options.height = 1
        options.uses_crafting_grid = false
    end
    reg_crafts_by_type[def.type] = {}

    -- Safe: sbz_ui stores and returns `options`, which already has `type` and `single`.
    reg_craft_types[def.type] = sbz_ui.register_craft_type(def.type, options) --[[@as sbz_api.RegisteredCraftType]]
end

---Non-empty stacks of a craft `output`, for validation before normalization.
---@param output string|ItemStack|(string|ItemStack)[]|nil
---@return ItemStack[]
local function non_empty_stacks(output)
    local list = type(output) == "table" and output or { output }
    local stacks = {}
    for _, entry in
        ipairs(list --[=[@as (string|ItemStack)[]]=])
    do
        local stack = ItemStack(entry)
        if not stack:is_empty() then stacks[#stacks + 1] = stack end
    end
    return stacks
end

---Register a craft. Takes effect on the next server step so crafts may precede their craft type.
---Errors if the craft has no output. Machines only use `output[1]`, so a warning is logged
---when there are more outputs.
---@param def sbz_api.CraftDef
function sbz_api.recipe.register_craft(def)
    -- Allow def.items to be passed as a single itemstring instead of a table of itemstrings
    if type(def.items) == "string" then def.items = { def.items } end

    local outputs = non_empty_stacks(def.output)
    if #outputs == 0 then error(("[sbz_api] Craft of type '%s' has no output"):format(tostring(def.type)), 2) end
    if #outputs > 1 then
        local names = {}
        for i, stack in ipairs(outputs) do
            names[i] = stack:to_string()
        end
        core.log(
            "warning",
            ("[sbz_api] Craft of type '%s' has %d outputs (%s); machines only use the first."):format(
                tostring(def.type),
                #outputs,
                table.concat(names, ", ")
            )
        )
    end

    -- I know I know its a HACK: - it allows for registering crafts for craft types which haven't loaded in yet
    core.after(0, function()
        -- `output` becomes `ItemStack[]`; `items` is a list by now
        local registered = sbz_ui.register_craft(def --[[@as sbz_ui.CraftDef]])
        assert(registered, "output was validated above")
        -- Adds the single-type fields below
        local craft = registered --[[@as sbz_api.Craft]]
        table.insert(reg_crafts, craft)

        local type = craft.type
        local craft_def = reg_craft_types[type]
        assert(craft_def, type .. " is not a valid craft type")

        table.insert(reg_crafts_by_type[type], craft)

        if craft_def.single then
            local item = ItemStack(craft.items[1]) -- the only item
            craft.input_count = item:get_count()
            craft.input_name = item:get_name()

            item:set_count(1)
            reg_crafts_by_type_single[type][item:get_name()] = reg_crafts_by_type_single[type][item:get_name()] or {}
            table.insert(reg_crafts_by_type_single[type][item:get_name()], craft)
        end
    end)
end

-- Back-crafting called "recycle" here because it may need to be lossy,
-- depending on the initial recipe.
---@class sbz_api.RecycleRecipeDef
---@field recycle_into string
---@field recycle_type string|string[]|nil

---@param item_names string|string[] Item name or list of item names.
---@param recycle_defs sbz_api.RecycleRecipeDef|sbz_api.RecycleRecipeDef[]|nil Optional custom recycle definitions.
function sbz_api.register_recycle_recipe(item_names, recycle_defs)
    local function register_one(item_name)
        if type(item_name) ~= "string" then
            core.log("warning", "Invalid item name passed to sbz_api.register_recycle_recipe.")
            return
        end

        local item = ItemStack(item_name)
        local def = item:get_definition()

        if def == nil then
            core.log(
                "warning",
                "sbz_api.register_recycle_recipe could not get a definition from ItemStack(" .. item_name .. ")."
            )
            return
        end

        -- Fall back to the item's registered definition.
        local recipes = recycle_defs
        if recipes == nil then
            recipes = {
                recycle_into = def.recycle_into,
                recycle_type = def.recycle_type,
            }
        end

        -- Allow a single definition or a list of definitions.
        if recipes.recycle_into then recipes = { recipes } end

        for _, recipe_def in ipairs(recipes) do
            local output = recipe_def.recycle_into

            if not output or output == "" then
                core.log("error", "Invalid recycle recipe for " .. item_name .. ": missing recycle_into.")
            else
                local recycle_types = recipe_def.recycle_type or "normal"
                if type(recycle_types) == "string" then recycle_types = { recycle_types } end

                for _, recycle_type in ipairs(recycle_types) do
                    if recycle_type == "normal" or recycle_type == "regular" then
                        core.register_craft({
                            output = output,
                            type = "shapeless",
                            recipe = { def.name },
                        })
                    else
                        sbz_api.recipe.register_craft({
                            type = recycle_type,
                            output = output,
                            items = { def.name },
                        })
                    end
                end
            end
        end
    end

    if type(item_names) == "string" then
        register_one(item_names)
    elseif type(item_names) == "table" then
        for _, item_name in ipairs(item_names) do
            register_one(item_name)
        end
    else
        core.log("warning", "sbz_api.register_recycle_recipe expects an item name or a table of item names.")
    end
end

---Resolve a `single` craft type: one input stack per craft.
---Only `output[1]` is used; extra outputs are ignored (see `register_craft`).
---@param item_or_list string|ItemStack|ItemStack[] Items to craft from.
---@param type string Name of a `single` craft type.
---@param is_list boolean? True when `item_or_list` is a list of stacks.
---@return ItemStack? output
---@return integer? count How many times the craft can run.
---@return integer? consumed Input count of one craft.
---@return integer? slot Index in the list; only set when `is_list` is true.
function sbz_api.recipe.resolve_single_craft(item_or_list, type, is_list)
    local craft_def = reg_craft_types[type]
    assert(craft_def, type .. " is not a valid craft type")
    assert(craft_def.single, type .. " is not a single craft type")

    if is_list then
        for slot, stack in
            pairs(item_or_list --[=[@as ItemStack[]]=])
        do
            local output, count, consumed = sbz_api.recipe.resolve_single_craft(stack, type, false)
            if output then return output, count, consumed, slot end
        end
        return
    end

    local item = ItemStack(item_or_list)
    local name = item:get_name()
    local count = item:get_count()
    local crafts = reg_crafts_by_type_single[type][name]
    if not crafts then return end

    local craft = crafts[math.random(1, #crafts)]
    local input_count = craft.input_count
    if input_count > count then return end
    return ItemStack(craft.output[1]), math.floor(count / input_count), input_count
end

---Resolve a non-`single` craft type against a list of stacks.
---Only `output[1]` is used; extra outputs are ignored (see `register_craft`).
---@param list ItemStack[] Items to craft from.
---@param type string Name of a non-`single` craft type.
---@return ItemStack? output
---@return integer? count How many times the craft can run.
---@return table<integer, string|ItemStack>? decremented Ingredient to remove per list slot, for one craft.
function sbz_api.recipe.resolve_multi_craft(list, type)
    local craft_def = reg_craft_types[type]
    assert(craft_def, type .. " is not a valid craft type")
    assert(not craft_def.single, type .. " is a single craft type")

    -- TODO: IF NEEDED: Optimize this
    ---@param craft sbz_api.Craft
    local function inner_loop(craft)
        -- Need to compare list to craft.items
        -- Is this O(n^2): Yes, but ehh whatever i'm no leetcoder
        -- jokes aside this genuinely sounds like a leetcode problem

        local decremented = {}
        local max_count = 65535 -- that's a lot ya know
        for ci, compare_item in pairs(craft.items) do
            compare_item = ItemStack(compare_item)
            local matched = false
            for li, item in pairs(list) do
                if item:get_name() == compare_item:get_name() then
                    matched = true
                    max_count = math.min(max_count, math.floor(item:get_count() / compare_item:get_count()))
                    if max_count < 1 then return end
                    decremented[li] = craft.items[ci]
                end
            end
            if not matched then return end
        end

        return ItemStack(craft.output[1]), max_count, decremented
    end
    for _, craft in ipairs(reg_crafts_by_type[type]) do
        local output, count, decremented = inner_loop(craft)
        if output and count then return output, count, decremented end
    end
end

---Dispatch to `resolve_single_craft` or `resolve_multi_craft` by craft type.
---Prefer those: `decremented` is an integer for `single` types and a table otherwise.
---@param item_or_list string|ItemStack|ItemStack[] Items to craft from.
---@param type string Craft type name.
---@param is_list boolean? True when `item_or_list` is a list of stacks.
---@return ItemStack? output
---@return integer? count
---@return integer|table<integer, string|ItemStack>? decremented
---@return integer? slot
function sbz_api.recipe.resolve_craft(item_or_list, type, is_list)
    local craft_def = reg_craft_types[type]
    assert(craft_def, type .. " is not a valid craft type")
    if craft_def.single then return sbz_api.recipe.resolve_single_craft(item_or_list, type, is_list) end
    return sbz_api.recipe.resolve_multi_craft(item_or_list --[=[@as ItemStack[]]=], type)
end

--- Gives you the possible crafts
--- Only "single" craft types supported for now
--- Optionally gives a slot as 3nd parameter, and success as 2nd
--- Useful for things like centrifuges
---@param item_or_list string|ItemStack|ItemStack[]
---@param type string
---@param is_list boolean?
---@return sbz_api.Craft[] crafts
---@return boolean success
---@return integer? slot
function sbz_api.recipe.resolve_craft_raw_single(item_or_list, type, is_list)
    local craft_def = reg_craft_types[type]
    assert(craft_def, type .. " is not a valid craft type")

    if is_list and craft_def.single then
        for slot, stack in
            pairs(item_or_list --[=[@as ItemStack[]]=])
        do
            local crafts, success = sbz_api.recipe.resolve_craft_raw_single(stack, type, false)
            if success then return crafts, true, slot end
        end
        return {}, false
    end

    local item = ItemStack(item_or_list)
    local name = item:get_name()
    local count = item:get_count()
    local crafts = reg_crafts_by_type_single[type][name]
    if not crafts then return {}, false end
    return crafts, true
end

---@param type string
---@return sbz_api.Craft[]
function sbz_api.recipe.get_all_crafts_of_type(type)
    return reg_crafts_by_type[type]
end
