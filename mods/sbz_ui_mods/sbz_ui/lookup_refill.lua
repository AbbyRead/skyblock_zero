---@type table<string, boolean>|nil
local ui_items_set

---@param itemname string|nil
---@return boolean
local function is_safe_ui_item(itemname)
    if not itemname or itemname == "" or itemname == "unknown" then return false end
    if not ui_items_set then
        ui_items_set = {}
        for _, name in ipairs(sbz_ui.items_list) do
            ui_items_set[name] = true
        end
    end
    return ui_items_set[itemname] == true
end

---@param player core.PlayerRef
---@param itemname string
local function lookup_item(player, itemname)
    local ctx = sbz_ui.get_context(player)
    ctx.item = ItemStack(itemname)
    ctx.alternate_index = 1
    sbz_ui.play_click(player:get_player_name())
    sbz_ui.set_page(player, "craftguide")
end

---@param player core.PlayerRef
local function create_lookup_inv(player)
    local player_name = player:get_player_name()
    local inv = core.create_detached_inventory(player_name .. "_lookup_slot", {
        allow_put = function(_, _, _, stack)
            return stack:get_count()
        end,
        allow_take = function()
            return 0
        end,
        on_put = function(inv, listname, _, stack, user)
            inv:set_stack(listname, 1, ItemStack())
            user:get_inventory():add_item("main", stack)

            local name = stack:get_name()
            if is_safe_ui_item(name) then
                lookup_item(user, name)
            else
                sbz_ui.set_page(user, "craft")
            end
        end,
    }, player_name)
    inv:set_size("main", 1)
end

---@param stack core.ItemStack
---@return core.ItemStack
local function default_refill(stack)
    stack:set_count(stack:get_stack_max())
    local itemdef = core.registered_items[stack:get_name()]
    if itemdef and (itemdef.wear_represents or "mechanical_wear") == "mechanical_wear" and stack:get_wear() ~= 0 then
        stack:set_wear(0)
    end
    return stack
end

---@param player core.PlayerRef
local function create_refill_inv(player)
    local player_name = player:get_player_name()
    local inv = core.create_detached_inventory(player_name .. "_refill_slot", {
        allow_put = function(_, _, _, stack)
            return core.is_creative_enabled(player_name) and stack:get_count() or 0
        end,
        on_put = function(inv, listname, index, stack)
            local handle_refill = (core.registered_items[stack:get_name()] or {}).on_refill or default_refill
            inv:set_stack(listname, index, handle_refill(stack))
            core.sound_play("electricity", { to_player = player_name })
        end,
    }, player_name)
    inv:set_size("main", 1)
end

core.register_on_joinplayer(function(player)
    create_refill_inv(player)
    create_lookup_inv(player)
end)

core.register_on_leaveplayer(function(player)
    local player_name = player:get_player_name()
    core.remove_detached_inventory(player_name .. "_refill_slot")
    core.remove_detached_inventory(player_name .. "_lookup_slot")
end)
