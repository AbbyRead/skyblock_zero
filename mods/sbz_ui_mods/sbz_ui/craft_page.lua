local S = core.get_translator("sbz_ui")
local gui = flow.widgets

-------------------------------------------------------------------------------
-- Configuration
-------------------------------------------------------------------------------

local enable_craft_organize = core.settings:get_bool("sbz_ui_enable_craft_organize", true)
local enable_craft_rotate = core.settings:get_bool("sbz_ui_enable_craft_rotate", false)
local enable_craft_clear = core.settings:get_bool("sbz_ui_enable_craft_clear", true)
local enable_craft_all = core.settings:get_bool("sbz_ui_enable_craft_all", true)

-- Stamina level needed for use of the Craft All button
local craft_all_min_saturation = tonumber(core.settings:get("sbz_ui_craft_all_min_saturation")) or 1

-- Uniform width and height of the window across pages
local width, height = sbz_ui.CRAFT_GRID_WIDTH, sbz_ui.CRAFT_GRID_HEIGHT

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
-- Craft Actions
-------------------------------------------------------------------------------

---@param player PlayerRef
local function craft_craftall(player)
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
    local blocked_by_stamina = false

    while true do
        if stamina.get_saturation and stamina.get_saturation(player) <= craft_all_min_saturation then
            sbz_ui.show_error(player, S("You are too hungry to use Craft All at this time."))
            blocked_by_stamina = true
            break
        end

        local output, decrement =
            core.get_craft_result({ method = "normal", width = inventory_width, items = craft_list })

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

        temporary_inv:set_list("craft", decrement.items)

        for _, callback in ipairs(core.registered_on_crafts) do
            output.item = ItemStack(callback(output.item, player, old_craft_list, temporary_inv) or output.item)
        end

        -- Preserve any leftover returned by add_item.
        local leftover = temporary_inv:add_item("main", output.item)
        if not leftover:is_empty() then
            -- Do not consume another recipe if the output cannot fit.
            temporary_inv:set_list("craft", old_craft_list)
            break
        end

        craft_list = assert(temporary_inv:get_list("craft"))
        count = count + 1
    end

    player_inv:set_list("craft", craft_list)
    player_inv:set_list("main", assert(temporary_inv:get_list("main")))

    if count > 0 then sbz_ui.play_click(player:get_player_name()) end

    return blocked_by_stamina
end

local function craft_organize(player, pattern_id)
    local player_inv = player:get_inventory()
    local craft_list = player_inv:get_list("craft")

    if not craft_list then
        sbz_ui.show_error(player, S("Craft inventory unavailable."))
        return true
    end

    local selected_pattern = craft_patterns[pattern_id]
    if not selected_pattern then
        sbz_ui.show_error(player, S("Invalid crafting pattern."))
        return true
    end

    local pattern = selected_pattern.pattern

    -- Patterns are designed for a 3x3 crafting grid.
    local inventory_width = player_inv:get_width("craft")
    if inventory_width ~= 3 or #craft_list < 9 then
        sbz_ui.show_error(player, S("Crafting pattern requires a 3x3 grid."))
        return true
    end

    local single
    for _, stack in ipairs(craft_list) do
        if not stack:is_empty() then
            single = ItemStack(stack)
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
    for _, stack in ipairs(craft_list) do
        if not stack:is_empty() then
            local item = ItemStack(stack)
            item:set_count(1)

            if item:to_string() ~= single:to_string() then
                sbz_ui.show_error(player, S("You can only organize one type of item."))
                return true
            end

            total = total + stack:get_count()
        end
    end

    local pattern_size = #pattern
    if total < pattern_size or total > single:get_stack_max() * pattern_size then
        sbz_ui.show_error(player, S("Invalid item count for pattern."))
        return true
    end

    -- Validate all pattern indices before modifying the inventory.
    for _, index in ipairs(pattern) do
        if index < 1 or index > #craft_list then
            sbz_ui.show_error(player, S("Pattern does not fit crafting grid."))
            return true
        end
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
    return false
end

local function craft_rotate_cw(player)
    local player_inv = player:get_inventory()
    local craft_list = player_inv:get_list("craft")
    if not craft_list then return end

    local inventory_width = player_inv:get_width("craft")
    local inventory_height = #craft_list / inventory_width

    -- A 90-degree rotation changes rectangular grid dimensions.
    -- Do not attempt an in-place rotation on a rectangular grid.
    if inventory_width ~= inventory_height then
        sbz_ui.show_error(player, S("Cannot rotate a rectangular crafting grid."))
        return
    end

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
    sbz_ui.play_click(player:get_player_name())
end

local function craft_clear(player)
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
    sbz_ui.play_click(player:get_player_name())
end

-------------------------------------------------------------------------------
-- GUI Builders
-------------------------------------------------------------------------------

local PATTERN_BTN = 1 / 3
local PATTERN_GAP = 1 / 6
local PATTERNS_PER_ROW = 6 -- Full layout

local function pattern_toolbar(style)
    local buttons = {}

    for index, pattern in ipairs(craft_patterns) do
        buttons[index] = gui.ImageButton {
            w = PATTERN_BTN,
            h = PATTERN_BTN,
            texture_name = pattern.ico,
            on_event = function(player) return craft_organize(player, index) end,
        }
    end

    local per_row = style.is_lite_mode and #craft_patterns or PATTERNS_PER_ROW
    return sbz_ui.grid(buttons, per_row, PATTERN_BTN, { spacing = PATTERN_GAP })
end

local function crafting_zone(player, style)
    local button_size = style.btn_size
    local side = { spacing = 0.2 }

    if enable_craft_rotate then
        table.insert(
            side,
            gui.ImageButton {
                w = button_size,
                h = button_size,
                texture_name = "pattern_rotate.png",
                on_event = sbz_ui.clicking(craft_rotate_cw),
            }
        )
    end

    if enable_craft_clear then
        table.insert(
            side,
            gui.ImageButton {
                w = button_size,
                h = button_size,
                texture_name = "pattern_clear.png",
                on_event = sbz_ui.clicking(craft_clear),
            }
        )
    end

    local arrow = enable_craft_all
            and gui.Stack {
                gui.Image {
                    w = 1,
                    h = 1,
                    align_v = "fill",
                    texture_name = "ui_crafting_long_arrow.png",
                },
                gui.Button {
                    label = S("All"),
                    align_h = "center",
                    align_v = "center",
                    w = 0.9,
                    on_event = craft_craftall,
                },
            }
        or gui.Image {
            w = 1,
            h = 1,
            texture_name = sbz_ui.icons.arrow,
            align_v = "top",
        }

    return gui.HBox {
        spacing = 0.1,
        padding = 0.1,
        #side > 0 and gui.VBox(side) or gui.Nil {},
        sbz_ui.list(player, {
            inventory_location = "current_player",
            list_name = "craft",
            w = width,
            h = height,
        }),
        arrow,
        sbz_ui.list(player, {
            inventory_location = "current_player",
            list_name = "craftpreview",
            w = 1,
            h = 1,
            align_v = "top",
        }),
    }
end

---Trash slot with its label, for pages that place it themselves.
---@param player PlayerRef
---@return table widget
function sbz_ui.trash_slot(player)
    return gui.VBox {
        spacing = 0.2,
        padding = 0,

        gui.Label {
            label = S("Trash"),
            align_h = "start",
        },

        gui.Stack({
            align_h = "start",
            align_v = "end",
            tooltip = S("Drop an item stack here to destroy it completely."),

            [1] = sbz_ui.list(player, {
                inventory_location = "detached:trash",
                list_name = "main",
                w = 1,
                h = 1,
                bgimg = false,
                align_h = "start",
                align_v = "center",
            }),

            [2] = gui.Image({
                w = sbz_ui.metrics.slot_size,
                h = sbz_ui.metrics.slot_size,
                padding = -(sbz_ui.metrics.slot_size - 1) / 2,
                texture_name = sbz_ui.get_slot_icon_texture(player, "ui_trash_slot_icon.png"),
            }),
        }),
    }
end

local function build_refill_slot(player)
    local player_name = player:get_player_name() or ""

    return gui.VBox {
        spacing = 0.2,
        padding = 0,
        align_h = "start",
        align_v = "end",

        gui.Label {
            label = S("Refill"),
            align_h = "end",
        },

        gui.List {
            align_h = "start",
            align_v = "end",
            w = 1,
            h = 1,
            inventory_location = "detached:" .. player_name .. "_refill_slot",
            list_name = "main",
        },
    }
end

local metrics = sbz_ui.metrics

local function build_lookup_slot(player)
    local player_name = player:get_player_name() or ""

    return gui.VBox {
        spacing = 0,
        align_h = "end",
        align_v = "end",

        gui.Label {
            label = S("Lookup"),
            align_h = "end",
            align_v = "end",
        },

        gui.Stack {
            tooltip = S("Drop an item here to look up its recipes."),
            align_h = "end",
            align_v = "end",

            sbz_ui.list(player, {
                inventory_location = "detached:" .. player_name .. "_lookup_slot",
                list_name = "main",
                w = 1,
                h = 1,
                bgimg = false,
                align_h = "end",
                align_v = "end",
            }),

            gui.Image {
                w = 1,
                h = 1,
                align_h = "center",
                align_v = "center",
                texture_name = sbz_ui.get_slot_icon_texture(player, "sbz_lookup_slot_icon.png"),
            },
        },
    }
end

-------------------------------------------------------------------------------
-- Registration
-------------------------------------------------------------------------------

-- "To Crafting Grid" button
sbz_ui.register_button("craft", {
    image = "ui_craft_icon.png",
    tooltip = S("Crafting Grid"),
})

sbz_ui.register_page("craft", {
    build = function(player, _, style)
        local player_name = player:get_player_name()

        local trash_slot_enabled = sbz_ui.trash_enabled
            or core.is_creative_enabled(player_name)
            or core.get_player_privs(player_name).give

        local trash_slot = trash_slot_enabled and sbz_ui.trash_slot(player) or nil

        local refill_slot_enabled = core.is_creative_enabled(player_name)
        local refill_slot = refill_slot_enabled and build_refill_slot(player) or nil

        local lookup_slot = build_lookup_slot(player)

        return gui.VBox {
            padding = 0,
            gui.Label {
                label = S("Crafting"),
            },

            enable_craft_organize and pattern_toolbar(style) or nil,

            gui.VBox {
                gui.HBox {
                    gui.VBox {
                        align_v = "center",
                        trash_slot,
                        refill_slot,
                    },
                    crafting_zone(player, style),
                    lookup_slot,
                },

                gui.Listring {
                    inventory_location = "current_player",
                    list_name = "main",
                },
            },
        }
    end,
})
