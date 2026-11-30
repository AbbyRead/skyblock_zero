-- What happens when an item is clicked in the browser grid; the craft guide reuses it for its own item buttons.

local GROUP_PREFIX = sbz_ui.GROUP_PREFIX
local GROUP_PREFIX_LEN = #GROUP_PREFIX

function sbz_ui.on_item_click(player, ctx, clicked_item)
    if clicked_item:sub(1, GROUP_PREFIX_LEN) == GROUP_PREFIX then
        sbz_ui.set_filter(player, ctx, clicked_item)
        return true
    end

    -- Ignore forged or stale item names
    if clicked_item == "" or not (core.registered_items[clicked_item] or core.registered_aliases[clicked_item]) then
        return false
    end

    local player_name = player:get_player_name()
    local selected = ctx.item
    -- ItemStack resolves aliases, so compare real names
    local clicked_name = ItemStack(clicked_item):get_name()
    if ctx.page == "recipe_page" and selected and selected:get_name() == clicked_name then
        ctx.craft_direction = ctx.craft_direction == "recipe" and "usage" or "recipe"
    end

    sbz_ui.play_click(player_name)
    local creative = core.is_creative_enabled(player_name)
    if not creative or ctx.page == "recipe_page" then
        ctx.item = ItemStack(clicked_item)
        ctx.alternate_index = 1
        sbz_ui.change_page(player, ctx, "recipe_page")
    else
        local inv = player:get_inventory()
        local stack = ItemStack(clicked_item)
        stack:set_count(stack:get_stack_max())
        if inv:room_for_item("main", stack) then inv:add_item("main", stack) end
    end
    return true
end
