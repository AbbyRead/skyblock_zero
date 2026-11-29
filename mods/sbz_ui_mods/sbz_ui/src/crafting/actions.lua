local S = core.get_translator("sbz_ui")

-- Craft grid actions behind the crafting page buttons. No Flow here.
-- Failures are returned as translated text for the caller to show.

local craft_actions = {}
sbz_ui.craft_actions = craft_actions

-- Patterns are designed for a 3x3 crafting grid
local PATTERN_GRID_WIDTH = 3
local PATTERN_GRID_CELLS = PATTERN_GRID_WIDTH * PATTERN_GRID_WIDTH

-- Fill arrangement to grid by predetermined shape
--stylua: ignore
local craft_patterns = {
    { ico = "pattern_1.png",  pattern = { 1 } },
    { ico = "pattern_4.png",  pattern = { 1, 2, 4, 5 } },
    { ico = "pattern_9.png",  pattern = { 1, 2, 3, 4, 5, 6, 7, 8, 9 } },
    { ico = "pattern_3.png",  pattern = { 1, 2, 3 } },
    { ico = "pattern_3b.png", pattern = { 1, 4, 7 } },
    { ico = "pattern_5.png",  pattern = { 1, 3, 5, 7, 9 } },
    { ico = "pattern_6.png",  pattern = { 1, 4, 5, 7, 8, 9 } },
    { ico = "pattern_6b.png", pattern = { 1, 2, 3, 4, 5, 6 } },
    { ico = "pattern_6c.png", pattern = { 1, 3, 4, 6, 7, 9 } },
    { ico = "pattern_7.png",  pattern = { 1, 2, 3, 4, 5, 6, 8 } },
    { ico = "pattern_8.png",  pattern = { 1, 2, 3, 4, 6, 7, 8, 9 } },
    { ico = "pattern_10.png", pattern = { 1, 2, 3, 4, 5 } },
}

-------------------------------------------------------------------------------
-- Actions
-------------------------------------------------------------------------------

-- Craft All simulates the grid in a scratch inventory, which needs the optional fakelib mod
craft_actions.craft_all_available = rawget(_G, "fakelib") ~= nil

function craft_actions.craft_all(player)
    if not craft_actions.craft_all_available then return false end
    local player_inv = player:get_inventory()
    local craft_list = player_inv:get_list("craft")
    local main_list = player_inv:get_list("main")
    if not craft_list or not main_list then return false end

    local expected = player_inv:get_stack("craftpreview", 1)
    if expected:is_empty() then return false end

    local inventory_width = player_inv:get_width("craft")
    if inventory_width <= 0 then return false end

    local temporary_inv = fakelib.create_inventory()
    temporary_inv:set_list("main", main_list)
    temporary_inv:set_list("craft", craft_list)

    local count = 0

    while true do
        local output, decrement =
            core.get_craft_result { method = "normal", width = inventory_width, items = craft_list }

        if
            not output
            or not decrement
            or output.item:is_empty()
            or output.item:get_name() ~= expected:get_name()
            or not temporary_inv:room_for_item("main", output.item)
        then
            break
        end

        -- Preserve the original grid for on_craft callbacks.
        local old_craft_list = {}
        for index, stack in ipairs(craft_list) do
            old_craft_list[index] = ItemStack(stack)
        end
        local old_main_list = assert(temporary_inv:get_list("main"))

        temporary_inv:set_list("craft", decrement.items)

        for _, callback in ipairs(core.registered_on_crafts) do
            output.item = ItemStack(callback(output.item, player, old_craft_list, temporary_inv) or output.item)
        end

        -- Preserve any leftover returned by add_item.
        local fits = temporary_inv:add_item("main", output.item):is_empty()

        -- Replacements go back to the grid first (the engine does the same), then to main.
        for _, replacement in ipairs(output.replacements or {}) do
            if not fits then break end
            local rest = temporary_inv:add_item("craft", replacement)
            if not rest:is_empty() then fits = temporary_inv:add_item("main", rest):is_empty() end
        end

        if not fits then
            -- Do not consume another recipe if the result cannot fit.
            temporary_inv:set_list("craft", old_craft_list)
            temporary_inv:set_list("main", old_main_list)
            break
        end

        craft_list = assert(temporary_inv:get_list("craft"))
        count = count + 1
    end

    player_inv:set_list("craft", craft_list)
    player_inv:set_list("main", assert(temporary_inv:get_list("main")))

    if count > 0 then sbz_ui.play_click(player:get_player_name()) end

    return false
end

function craft_actions.organize(player, pattern_id)
    local player_inv = player:get_inventory()
    local craft_list = player_inv:get_list("craft")

    if not craft_list then return S("Craft inventory unavailable.") end

    local selected_pattern = craft_patterns[pattern_id]
    if not selected_pattern then return S("Invalid crafting pattern.") end

    local pattern = selected_pattern.pattern

    local inventory_width = player_inv:get_width("craft")
    if inventory_width ~= PATTERN_GRID_WIDTH or #craft_list < PATTERN_GRID_CELLS then
        return S("Crafting pattern requires a 3x3 grid.")
    end

    local single
    for _, stack in ipairs(craft_list) do
        if not stack:is_empty() then
            single = ItemStack(stack)
            single:set_count(1)
            break
        end
    end

    if not single then return S("Inventory empty.") end

    -- Verify identical items & count
    local total = 0
    for _, stack in ipairs(craft_list) do
        if not stack:is_empty() then
            local item = ItemStack(stack)
            item:set_count(1)

            if item:to_string() ~= single:to_string() then return S("You can only organize one type of item.") end

            total = total + stack:get_count()
        end
    end

    local pattern_size = #pattern
    if total < pattern_size or total > single:get_stack_max() * pattern_size then
        return S("Invalid item count for pattern.")
    end

    -- Validate all pattern indices before modifying the inventory.
    for _, index in ipairs(pattern) do
        if index < 1 or index > #craft_list then return S("Pattern does not fit crafting grid.") end
    end

    local base_size, remainder = math.floor(total / pattern_size), total % pattern_size

    ---@type ItemStack[]
    local new_list = {}
    for index = 1, #craft_list do
        new_list[index] = ItemStack("")
    end

    for _, index in ipairs(pattern) do
        local item = ItemStack(single)
        item:set_count(base_size + (remainder > 0 and 1 or 0))

        if remainder > 0 then remainder = remainder - 1 end

        new_list[index] = item
    end

    player_inv:set_list("craft", new_list)
    sbz_ui.play_click(player:get_player_name())
end

function craft_actions.rotate_clockwise(player)
    local player_inv = player:get_inventory()
    local craft_list = player_inv:get_list("craft")
    if not craft_list then return end

    local inventory_width = player_inv:get_width("craft")
    local inventory_height = #craft_list / inventory_width

    -- A 90-degree rotation changes rectangular grid dimensions.
    -- Do not attempt an in-place rotation on a rectangular grid.
    if inventory_width ~= inventory_height then return S("Cannot rotate a rectangular crafting grid.") end

    local rotated = {}
    for index = 1, #craft_list do
        rotated[index] = ItemStack("")
    end

    for index = 1, #craft_list do
        local row = math.floor((index - 1) / inventory_width) + 1
        local column = (index - 1) % inventory_width + 1

        local new_index = (column - 1) * inventory_width + (inventory_height - row + 1)

        rotated[new_index] = craft_list[index]
    end

    player_inv:set_list("craft", rotated)
end

function craft_actions.clear(player)
    local player_inv = player:get_inventory()
    local craft_list = player_inv:get_list("craft")
    if not craft_list then return end

    for index, stack in ipairs(craft_list) do
        if not stack:is_empty() then
            -- add_item may only transfer part of a stack.
            -- Keep whatever could not fit in the crafting grid.
            craft_list[index] = player_inv:add_item("main", stack)
        end
    end

    player_inv:set_list("craft", craft_list)
end

craft_actions.patterns = craft_patterns
