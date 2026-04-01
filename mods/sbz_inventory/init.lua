local modname = core.get_current_modname()
local S = core.get_translator(modname)
local ui = unified_inventory

-- Lazy init for item lookups
local ui_items_set = nil
local function get_ui_items_set()
    if ui_items_set then return ui_items_set end
    ui_items_set = {}
    for _, name in ipairs(ui.items_list) do
        ui_items_set[name] = true
    end
    return ui_items_set
end

local function is_safe_ui_item(itemname)
    if not itemname or itemname == "" or itemname == "unknown" then return false end
    return get_ui_items_set()[itemname] == true
end

-- Navigate to the craftguide page for the given item name
-- current_item must be a plain string, not an ItemStack.
-- core.registered_items[item_name] expects a string key.
local function lookup_item(player, itemname)
    local player_name = player:get_player_name()
    ui.current_item[player_name] = itemname
    ui.alternate[player_name] = 1
    ui.set_inventory_formspec(player, "craftguide")
    core.sound_play("ui_click", { to_player = player_name, gain = 0.1 })
end

local function create_lookup_inv(player)
    local player_name = player:get_player_name()
    local inv = core.create_detached_inventory("lookup_slot_" .. player_name, {
        allow_put = function(inv, listname, index, stack, player)
            return stack:get_count()
        end,
        allow_take = function(inv, listname, index, stack, player)
            return 0
        end,
        on_put = function(inv, listname, index, stack, player)
            inv:set_stack(listname, index, nil)
            player:get_inventory():add_item("main", stack)

            local name = stack:get_name()
            if is_safe_ui_item(name) then
                lookup_item(player, name)
            else
                ui.set_inventory_formspec(player, "craft")
            end
        end,
    }, player_name)
    inv:set_size("main", 1)
end

core.register_on_joinplayer(function(player)
    create_lookup_inv(player)
end)

core.register_on_leaveplayer(function(player)
    core.remove_detached_inventory("lookup_slot_" .. player:get_player_name())
end)

local _prev_get_formspec = ui.pages["craft"].get_formspec

ui.pages["craft"] = {
    get_formspec = function(player, perplayer_formspec)
        local result = _prev_get_formspec(player, perplayer_formspec)
        local player_name = player:get_player_name()
        local slot_x = perplayer_formspec.craft_x + 6.25
        local slot_y = perplayer_formspec.craft_y + 2.5

        result.formspec = result.formspec
            .. ui.single_slot(slot_x, slot_y)
            .. ("image[%f,%f;1.2,1.2;sbz_lookup_slot_icon.png]"):format(slot_x + 0.0321, slot_y)
            .. ("list[detached:lookup_slot_%s;main;%f,%f;1,1;]"):format(
                core.formspec_escape(player_name),
                slot_x + ui.list_img_offset,
                slot_y + ui.list_img_offset
            )
            .. ("tooltip[%f,%f;%f,%f;%s]"):format(
                slot_x,
                slot_y,
                ui.imgscale,
                ui.imgscale,
                core.formspec_escape(S("Drop an item here to look up its recipes."))
            )
        return result
    end,
}
