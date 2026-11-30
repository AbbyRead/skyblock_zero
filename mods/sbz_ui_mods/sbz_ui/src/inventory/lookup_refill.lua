local S = core.get_translator("sbz_ui")
local gui = flow.widgets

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

---@param player PlayerRef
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
                -- Open the craft guide on the dropped item
                local ctx = sbz_ui.get_context(user)
                ctx.item = ItemStack(name)
                ctx.alternate_index = 1
                sbz_ui.play_click(user:get_player_name())
                sbz_ui.set_page(user, "recipe_page")
            else
                sbz_ui.set_page(user, "crafting_grid")
            end
        end,
    }, player_name)
    inv:set_size("main", 1)
end

---@param stack ItemStack
---@return ItemStack
local function default_refill(stack)
    stack:set_count(stack:get_stack_max())
    local itemdef = core.registered_items[stack:get_name()]
    if itemdef and (itemdef.wear_represents or "mechanical_wear") == "mechanical_wear" and stack:get_wear() ~= 0 then
        stack:set_wear(0)
    end
    return stack
end

---@param player PlayerRef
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

function sbz_ui.build_refill_slot(player)
    local player_name = player:get_player_name() or ""

    return gui.VBox {
        spacing = 0.1,
        padding = 0,
        align_h = "start",
        align_v = "end",

        gui.Label {
            label = S("Refill"),
            w = 1,
            align_h = "start",
        },

        gui.List {
            align_h = "start",
            align_v = "end",
            w = 1,
            h = 1,
            inventory_location = "detached:" .. player_name .. "_refill_slot",
            list_name = "main",
        },
        gui.Spacer {},
    }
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
