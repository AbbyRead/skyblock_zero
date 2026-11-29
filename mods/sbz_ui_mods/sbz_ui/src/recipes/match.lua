-- Inventory counting, matching and moving for the crafting pages.
local MATCH_ALL_AMOUNT = sbz_ui.MATCH_ALL_AMOUNT

---Counts items by name across the given inventory lists
---@param inv InvRef
---@param lists string[]
---@return table<string, integer>
function sbz_ui.count_items(inv, lists)
    local counts = {}

    for _, listname in ipairs(lists) do
        local items = inv:get_list(listname) or {}

        for _, stack in ipairs(items) do
            if not stack:is_empty() then
                local item = stack:get_name()
                local count = stack:get_count()

                counts[item] = (counts[item] or 0) + count
            end
        end
    end

    return counts
end

---Maps each input item/group spec to the 1-9 crafting-grid positions it occupies
---@param craft UiCraftRecipe
---@return table<string, table<integer, boolean>>
function sbz_ui.count_craft_positions(craft)
    local positions = {}
    local craft_items = craft.items
    local craft_type = sbz_ui.registered_craft_types[craft.type] or sbz_ui.craft_type_defaults(craft.type, {})
    local display_width = craft_type.dynamic_display_size and craft_type.dynamic_display_size(craft).width
        or craft_type.width
    local craft_width = craft_type.get_shaped_craft_width and craft_type.get_shaped_craft_width(craft) or display_width
    local i = 0

    -- Positions index the player's fixed 3x3 "craft" list, not the (possibly larger) display grid.
    for y = 1, sbz_ui.CRAFT_GRID_HEIGHT do
        for x = 1, craft_width do
            i = i + 1
            local item = craft_items[i]

            if item ~= nil then
                local pos = sbz_ui.CRAFT_GRID_WIDTH * (y - 1) + x
                local set = positions[item]

                if set ~= nil then
                    set[pos] = true
                else
                    positions[item] = { [pos] = true }
                end
            end
        end
    end

    return positions
end

---@param inv_items table<string, integer>
---@param craft_items table<string, table<integer, boolean>> Craft grid positions per ingredient spec
---@return table<string, table<string, boolean>>
function sbz_ui.find_usable_items(inv_items, craft_items)
    local result = {}

    for craft_item in pairs(craft_items) do
        local items = sbz_ui.get_matching_items(craft_item)

        local found = {}
        for itemname, _ in pairs(items) do
            if inv_items[itemname] then found[itemname] = true end
        end
        result[craft_item] = found
    end

    return result
end

---@param inv_counts table<string, integer>
---@param craft_positions table<string, table<integer, boolean>>
---@return table<string, table<integer, boolean>>|nil
---@return integer|nil
function sbz_ui.match_items(inv_counts, craft_positions)
    local usable = sbz_ui.find_usable_items(inv_counts, craft_positions)
    local match_table = {}
    local match_count
    local matches = {}

    for craft_item, pos_set in pairs(craft_positions) do
        local use_set = usable[craft_item]

        for pos in pairs(pos_set) do
            local pos_item
            local pos_count

            for use_item in pairs(use_set) do
                local count = inv_counts[use_item]
                local times_matched = matches[use_item] or 0
                local new_pos_count = math.floor(count / (times_matched + 1))

                if pos_count == nil or pos_count < new_pos_count then
                    pos_item = use_item
                    pos_count = new_pos_count
                end
            end

            if pos_item == nil or pos_count == 0 then return nil end

            local set = match_table[pos_item]

            if set ~= nil then
                set[pos] = true
            else
                match_table[pos_item] = { [pos] = true }
            end

            matches[pos_item] = (matches[pos_item] or 0) + 1
        end
    end

    for match_item, times_matched in pairs(matches) do
        local count = match_item and inv_counts[match_item]
        local item_count = math.floor(count / times_matched)

        if match_count == nil or item_count < match_count then match_count = item_count end
    end

    return match_table, match_count
end

---Removed amount
---@param inv InvRef
---@param lists string[]
---@param stack ItemStack
---@return ItemStack
function sbz_ui.remove_item(inv, lists, stack)
    local removed = ItemStack("")
    local leftover = ItemStack(stack)

    for i = 1, #lists do
        if leftover:is_empty() then break end

        local cur_removed = inv:remove_item(lists[i], leftover)
        removed:add_item(cur_removed)
        leftover:take_item(cur_removed:get_count())
    end

    return removed
end

---Leftover that didn't fit
---@param inv InvRef
---@param lists string[]
---@param stack ItemStack
---@return ItemStack
function sbz_ui.add_item(inv, lists, stack)
    local leftover = ItemStack(stack)

    for i = 1, #lists do
        if leftover:is_empty() then break end

        leftover = inv:add_item(lists[i], leftover)
    end

    return leftover
end

---@param inv InvRef
---@param src_list string
---@param dst_list string
---@param exclude table<integer, boolean>|nil
function sbz_ui.swap_items(inv, src_list, dst_list, exclude)
    local size = inv:get_size(src_list)
    local empty = ItemStack(nil)

    for i = 1, size do
        if exclude == nil or exclude[i] == nil then
            local stack = inv:get_stack(src_list, i)

            if not stack:is_empty() then
                inv:set_stack(src_list, i, empty)
                local leftover = inv:add_item(dst_list, stack)

                if not leftover:is_empty() then inv:set_stack(src_list, i, leftover) end
            end
        end
    end
end

---@param player PlayerLike
---@param src_list string
---@param dst_list string
---@param match_table table<string, table<integer, boolean>>
---@param amount integer
function sbz_ui.move_match(player, src_list, dst_list, match_table, amount)
    local inv = player:get_inventory()
    local item_drop = core.item_drop
    local src_dst_list = { src_list, dst_list }
    local dst_src_list = { dst_list, src_list }

    local needed = {}
    local moved = {}

    for item, pos_set in pairs(match_table) do
        local stack = ItemStack(item)
        local stack_max = stack:get_stack_max()
        local bounded_amount = math.min(stack_max, amount)
        stack:set_count(bounded_amount)

        for pos in pairs(pos_set) do
            needed[pos] = sbz_ui.remove_item(inv, dst_src_list, stack)
        end
    end

    for pos, stack in pairs(needed) do
        local occupied = inv:get_stack(dst_list, pos)
        inv:set_stack(dst_list, pos, stack)

        if not occupied:is_empty() then
            local leftover = sbz_ui.add_item(inv, src_dst_list, occupied)

            if not leftover:is_empty() then
                inv:set_stack(dst_list, pos, leftover)
                local oversize = sbz_ui.add_item(inv, src_dst_list, stack)

                ---@cast player PlayerRef
                if not oversize:is_empty() then item_drop(oversize, player, player:get_pos()) end
            end
        end

        moved[pos] = true
    end

    sbz_ui.swap_items(inv, dst_list, src_list, moved)
end

---`amount == -1` means craft as many as possible
---@param player PlayerLike
---@param src_list string
---@param dst_list string
---@param craft UiCraftRecipe
---@param amount integer
---@return integer placed Sets moved to `dst_list`; 0 when the inventory lacks an ingredient
function sbz_ui.craftguide_match_craft(player, src_list, dst_list, craft, amount)
    local inv = player:get_inventory()

    local counts = sbz_ui.count_items(inv, { src_list, dst_list })
    local positions = sbz_ui.count_craft_positions(craft)
    local match_table, match_count = sbz_ui.match_items(counts, positions)

    if not match_table or not match_count or match_count < 1 then return 0 end

    if amount == MATCH_ALL_AMOUNT or match_count < amount then amount = match_count end

    sbz_ui.move_match(player, src_list, dst_list, match_table, amount)
    return amount
end
