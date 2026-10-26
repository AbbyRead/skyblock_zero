local S = core.get_translator("sbz_ui")
local gui = flow.widgets

-------------------------------------------------------------------------------
-- Configuration
-------------------------------------------------------------------------------

local have_fakelib = core.get_modpath("fakelib") ~= nil
local have_stamina = core.get_modpath("stamina") ~= nil

local enable_craft_organize = core.settings:get_bool("sbz_ui_enable_craft_organize", true)
local enable_craft_rotate = core.settings:get_bool("sbz_ui_enable_craft_rotate", false)
local enable_craft_clear = core.settings:get_bool("sbz_ui_enable_craft_clear", true)
local enable_craft_all = have_fakelib and core.settings:get_bool("sbz_ui_enable_craft_all", true)

local craft_all_min_saturation = tonumber(core.settings:get("sbz_ui_craft_all_min_saturation")) or 1
local w, h = sbz_ui.CRAFT_GRID_WIDTH, sbz_ui.CRAFT_GRID_HEIGHT

local craft_patterns = {
    { ico = "pattern_1.png", pattern = { 1 } },
    { ico = "pattern_4.png", pattern = { 1, 2, 4, 5 } },
    { ico = "pattern_9.png", pattern = { 1, 2, 3, 4, 5, 6, 7, 8, 9 } },
    { ico = "pattern_3.png", pattern = { 1, 2, 3 } },
    { ico = "pattern_3b.png", pattern = { 1, 4, 7 } },
    { ico = "pattern_5.png", pattern = { 1, 3, 5, 7, 9 } },
    { ico = "pattern_6.png", pattern = { 1, 4, 5, 7, 8, 9 } },
    { ico = "pattern_6b.png", pattern = { 1, 2, 3, 4, 5, 6 } },
    { ico = "pattern_6c.png", pattern = { 1, 3, 4, 6, 7, 9 } },
    { ico = "pattern_7.png", pattern = { 1, 2, 3, 4, 5, 6, 8 } },
    { ico = "pattern_8.png", pattern = { 1, 2, 3, 4, 6, 7, 8, 9 } },
    { ico = "pattern_10.png", pattern = { 1, 2, 3, 4, 5 } },
}

-------------------------------------------------------------------------------
-- Craft Actions
-------------------------------------------------------------------------------

local function craft_craftall(player)
    local player_inv = player:get_inventory()
    local craft_list = player_inv:get_list("craft")
    local expected = player_inv:get_stack("craftpreview", 1)

    local width
    for i = 1, w do
        local res = core.get_craft_result({ method = "normal", width = i, items = craft_list })
        if res and res.item:to_string() == expected:to_string() then
            width = i
            break
        end
    end
    if not width then return false end

    local tmp_inv = fakelib.create_inventory()
    tmp_inv:set_list("main", player_inv:get_list("main"))
    tmp_inv:set_list("craft", craft_list)

    local count = 0
    while true do
        if have_stamina and stamina.get_saturation and stamina.get_saturation(player) <= craft_all_min_saturation then
            sbz_ui.show_error(player, S("You are too hungry to use Craft All at this time."))
            return true
        end

        local out, dec = core.get_craft_result({ method = "normal", width = width, items = craft_list })
        if
            not out
            or not dec
            or out.item:get_name() ~= expected:get_name()
            or not tmp_inv:room_for_item("main", out.item)
        then
            break
        end

        tmp_inv:set_list("craft", dec.items)
        for _, cb in ipairs(core.registered_on_crafts) do
            out.item = ItemStack(cb(out.item, player, craft_list, tmp_inv) or out.item)
        end

        tmp_inv:add_item("main", out.item)
        craft_list = tmp_inv:get_list("craft")
        count = count + 1
    end

    player_inv:set_list("craft", craft_list)
    player_inv:set_list("main", tmp_inv:get_list("main"))
    if count > 0 then sbz_ui.play_click(player:get_player_name()) end
    return false
end

local function craft_organize(player, pattern_id)
    local player_inv = player:get_inventory()
    local craft_list = player_inv:get_list("craft")
    local pattern = craft_patterns[pattern_id].pattern

    local single
    for _, stk in ipairs(craft_list) do
        if not stk:is_empty() then
            single = ItemStack(stk)
            single:set_count(1)
            break
        end
    end
    if not single then
        sbz_ui.show_error(player, S("Inventory empty."))
        return true
    end

    -- Verify identical items & count
    local total = 0
    for _, stk in ipairs(craft_list) do
        if not stk:is_empty() then
            local item = ItemStack(stk)
            item:set_count(1)
            if item:to_string() ~= single:to_string() then
                sbz_ui.show_error(player, S("You can only organize one type of item."))
                return true
            end
            total = total + stk:get_count()
        end
    end

    local p_size = #pattern
    if total < p_size or total > single:get_stack_max() * p_size then
        sbz_ui.show_error(player, S("Invalid item count for pattern."))
        return true
    end

    local base_sz, rem = math.floor(total / p_size), total % p_size
    local new_list = {}
    for i = 1, w * h do
        new_list[i] = ItemStack("")
    end

    for _, idx in ipairs(pattern) do
        local item = ItemStack(single)
        item:set_count(base_sz + (rem > 0 and 1 or 0))
        if rem > 0 then rem = rem - 1 end
        new_list[idx] = item
    end

    player_inv:set_list("craft", new_list)
    sbz_ui.play_click(player:get_player_name())
    return false
end

local function craft_rotate_cw(player)
    local inv = player:get_inventory()
    local list = inv:get_list("craft")
    local rotated = {}
    for i = 1, w * h do
        local r, c = math.floor((i - 1) / w) + 1, (i - 1) % w + 1
        local new_idx = (c - 1) * w + (h - r + 1)
        rotated[new_idx] = list[i]
    end
    inv:set_list("craft", rotated)
end

local function craft_clear(player)
    local inv = player:get_inventory()
    local list = inv:get_list("craft")
    for i, stk in ipairs(list) do
        if inv:room_for_item("main", stk) then
            inv:add_item("main", stk)
            list[i]:clear()
        end
    end
    inv:set_list("craft", list)
end

-------------------------------------------------------------------------------
-- GUI Builders
-------------------------------------------------------------------------------

local PATTERN_BTN = 1 / 3
local PATTERN_GAP = 1 / 6
local PATTERNS_PER_ROW = 6 -- Full layout

local function pattern_toolbar(style)
    local buttons = {}
    for i, pat in ipairs(craft_patterns) do
        buttons[i] = gui.ImageButton{
            w = PATTERN_BTN,
            h = PATTERN_BTN,
            texture_name = pat.ico,
            on_event = function(p) return craft_organize(p, i) end,
        }
    end
    local per_row = style.is_lite_mode and #craft_patterns or PATTERNS_PER_ROW
    return sbz_ui.grid(buttons, per_row, PATTERN_BTN, { spacing = PATTERN_GAP })
end

local function craft_grid(player, style)
    local btn = style.btn_size
    local side = { spacing = 0.2 }
    if enable_craft_rotate then
        table.insert(
            side,
            gui.ImageButton {
                w = btn,
                h = btn,
                texture_name = "pattern_rotate.png",
                on_event = sbz_ui.clicking(craft_rotate_cw),
            }
        )
    end
    if enable_craft_clear then
        table.insert(
            side,
            gui.ImageButton {
                w = btn,
                h = btn,
                texture_name = "pattern_clear.png",
                on_event = sbz_ui.clicking(craft_clear),
            }
        )
    end

    local arrow = enable_craft_all
            and gui.Stack {
                gui.Image { w = 1, h = 1, align_v = "fill", texture_name = "ui_crafting_long_arrow.png" },
                gui.Button {
                    label = S("All"),
                    align_h = "center",
                    align_v = "center",
                    on_event = craft_craftall,
                },
            }
        or gui.Image { w = 1, h = 1, texture_name = sbz_ui.icons.arrow, align_v = "top" }

    return gui.HBox {
        spacing = 0.25,
        #side > 0 and gui.VBox(side) or gui.Nil {},
        sbz_ui.list(player, { inventory_location = "current_player", list_name = "craft", w = w, h = h }),
        arrow,
        sbz_ui.list(
            player,
            { inventory_location = "current_player", list_name = "craftpreview", w = 1, h = 1, align_v = "top" }
        ),
    }
end

-------------------------------------------------------------------------------
-- Registration
-------------------------------------------------------------------------------

sbz_ui.register_button("craft", { image = "ui_craft_icon.png", tooltip = S("Crafting Grid") })

sbz_ui.register_page("craft", {
    build = function(player, _, style)
        local pname = player:get_player_name()
        local left = { spacing = 0.3, align_v = "end" }

        if sbz_ui.can_use_trash(player) then
            table.insert(left, sbz_ui.labeled(S("Trash"), sbz_ui.trash_slot(player)))
        end
        if core.is_creative_enabled(pname) then
            table.insert(
                left,
                gui.VBox {
                    spacing = 0,
                    gui.Label { label = "Refill" },
                    gui.List {
                        w = 1, h = 1,
                        inventory_location =  "detached:" .. pname .. "_refill_slot",
                        list_name = "main",
                    },
                }
            )
        end

        return gui.VBox {
            gui.Label { label = S("Crafting") },
            gui.HBox {
                spacing = 0.25,
                #left > 0 and gui.VBox(left) or gui.Nil {},
                gui.VBox {
                    enable_craft_organize and pattern_toolbar(style) or nil,
                    craft_grid(player, style),
                },
                sbz_ui.icon_slot(player, {
                    tooltip = S("Drop an item here to look up its recipes."),
                    expand = true,
                    align_h = "start",
                    align_v = "end",
                    inventory_location = "detached:" .. pname .. "_lookup_slot",
                    icon = "sbz_lookup_slot_icon.png",
                    icon_size = 1.2,
                }),
            },
            gui.Listring { inventory_location = "current_name", list_name = "craft" },
            gui.Listring { inventory_location = "current_player", list_name = "main" },
        }
    end,
})
