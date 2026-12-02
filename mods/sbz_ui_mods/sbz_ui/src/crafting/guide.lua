local S = core.get_translator("sbz_ui")
local gui = flow.widgets

local GROUP_PREFIX = sbz_ui.GROUP_PREFIX
local CRAFT_GRID_WIDTH = sbz_ui.CRAFT_GRID_WIDTH -- The grid is square, so this is also its height
local MAX_AMOUNT = sbz_ui.DEFAULT_STACK_MAX
local CRAFT_ALL = sbz_ui.MATCH_ALL_AMOUNT -- Understood by sbz_ui.craftguide_match_craft as "as many as possible"
local config = sbz_ui.config

---Give-me amounts for an item: 1, 10 and a full stack, skipping any above the item's stack max.
---@param item_name string
---@return integer[]
local function give_amounts(item_name)
    local max = ItemStack(item_name):get_stack_max()
    local amounts = { 1 }
    if max > 10 then amounts[#amounts + 1] = 10 end
    if max > 1 then amounts[#amounts + 1] = max end
    return amounts
end
local CRAFT_AMOUNTS = { 1, 10 } -- Followed by an "All" button

---Whether the player may give themselves items: needs the "give" priv.
---@param player PlayerRef
---@return boolean
local function can_give_items(player)
    return core.check_player_privs(player, { give = true })
end

-- Visual tuning, in formspec units.
local SLOT_SIZE = 1.0 -- Result, "no recipe" and full-size grid slots
local SLOT_GAP = 0.1 -- Between ingredient slots
local MIN_SLOT_SIZE = 0.35 -- Hide the grid when its slots would be smaller
local ARROW_SIZE = 1.1
local ARROW_SPACING = 0.25
local TYPE_ICON_SIZE = 0.5
local RESULT_SPACING = 0.05
local RESULT_COLS = 2
local AMOUNT_BTN_MIN_W = 0.75
local ALT_BTN_SIZE = 0.5
local ALT_LABEL_MIN_W = 1.2 -- Fits "99/99"
-- A full-size ingredient grid; smaller crafts are centered in it, larger ones shrink to fit it
local GRID_SPAN = sbz_ui.metrics.span(CRAFT_GRID_WIDTH, SLOT_SIZE, SLOT_GAP)

---@param name string
---@return boolean
local function is_group_spec(name)
    return name:sub(1, #GROUP_PREFIX) == GROUP_PREFIX
end

---No-op marker for a translatable format string that is applied later.
---@param s string
---@return string
local function NS(s)
    return s
end

---Panel that takes whatever room its parent leaves, holding `text` wrapped to fit.
---A Textarea without a name is read-only and scrolls when the text is too tall.
---@param player PlayerRef
---@param text string
---@return table widget
local function description_panel(player, text)
    local panel = sbz_ui.panel(player, gui.Textarea { w = 1, h = 1, default = sbz_ui.plain_text(player, text) })
    panel.expand = true
    return panel
end

sbz_ui.register_button("recipe_page", {
    order = sbz_ui.button_order.recipe_page,
    texture_name = "ui_craftguide_icon.png",
    tooltip = S("Crafting Guide"),
})

local recipe_text = {
    recipe = NS("Recipe @1 of @2"),
    usage = NS("Usage @1 of @2"),
}
local no_recipe_text = {
    recipe = S("No recipes"),
    usage = S("No usages"),
}
local role_text = {
    recipe = S("Result"),
    usage = S("Ingredient"),
}
local next_alt_text = {
    recipe = S("Show next recipe"),
    usage = S("Show next usage"),
}
local prev_alt_text = {
    recipe = S("Show previous recipe"),
    usage = S("Show previous usage"),
}
local first_alt_text = {
    recipe = S("Show first recipe"),
    usage = S("Show first usage"),
}
local last_alt_text = {
    recipe = S("Show last recipe"),
    usage = S("Show last usage"),
}

---Item button for one craft ingredient/result. Group specs show a representative
---item, and a tooltip explains groups and replacements.
---@param size number
---@param item ItemStack
---@param replacement ItemStack|nil Item this input is replaced by after crafting (e.g. a bucket)
---@return table widget
local function stack_button(size, item, replacement)
    local name = item:get_name()
    local show_is_group = false
    local displayitem = item:to_string()
    local selectitem = name

    if is_group_spec(name) then
        local group_item = sbz_ui.get_group_item(name:sub(#GROUP_PREFIX + 1))
        show_is_group = not group_item.sole
        displayitem = group_item.item or name
        if item:get_count() > 1 then displayitem = displayitem .. " " .. item:get_count() end
        selectitem = group_item.sole and displayitem or name
    end

    local tooltip = item:get_meta():get_string("description")
    if show_is_group then
        local groupstring, count = sbz_ui.extract_groupnames(name)
        assert(groupstring, "extract_groupnames returned no groupstring for a group item")
        if count == 1 then
            tooltip = S("Any item belonging to the @1 group", groupstring)
        elseif count > 1 then
            tooltip = S("Any item belonging to the groups @1", groupstring)
        else
            tooltip = ""
        end
    end

    if replacement then
        tooltip = (tooltip == "" and item:get_description() or tooltip)
            .. "\n\n"
            .. S("Replaced by: @1", ("%s [%s]"):format(replacement:get_description(), replacement:get_name()))
    end

    local button = gui.ItemImageButton {
        w = size,
        h = size,
        item_name = displayitem,
        label = show_is_group and "G" or "",
        tooltip = tooltip ~= "" and tooltip or nil,
        on_event = function(player, ctx)
            return sbz_ui.on_item_click(player, ctx --[[@as PlayerUIState]], selectitem)
        end,
    }
    if not replacement then return button end

    return gui.Stack {
        button,
        gui.Label { label = "R", align_h = "right", align_v = "top" },
    }
end

---Row of buttons that run `on_press(amount)` for each amount.
---@param amounts integer[]
---@param on_press fun(player: PlayerRef, ctx: PlayerUIState, amount: integer): boolean|nil
---@return table row HBox, extendable with more buttons
local function amount_buttons(amounts, on_press)
    local row = gui.HBox { spacing = 0.05 }
    for _, amount in ipairs(amounts) do
        row[#row + 1] = gui.Button {
            min_w = AMOUNT_BTN_MIN_W,
            label = tostring(amount),
            on_event = sbz_ui.clicking(function(p, c)
                return on_press(p, c, amount)
            end),
        }
    end
    return row
end

---Alternate index to use for a list of `count` crafts: a stale index left from another item
---counts as the first. Pure; the builder and the handlers all read the index through it.
---@param ctx PlayerUIState
---@param count integer
---@return integer
local function effective_alternate(ctx, count)
    return ctx.alternate_index > count and 1 or ctx.alternate_index
end

---The selected item as the shown craft outputs it (keeps metadata such as wear), else as selected.
---@param ctx PlayerUIState
---@return ItemStack|nil
local function shown_item(ctx)
    local selected = ctx.item
    if not selected then return nil end
    local item_name = selected:get_name()
    local crafts = sbz_ui.crafts_for[ctx.craft_direction][item_name]
    local craft = crafts and crafts[effective_alternate(ctx, #crafts)]
    if craft then
        for _, output in ipairs(craft.output) do
            if output:get_name() == item_name then return output end
        end
    end
    return selected
end

---@param amount integer
local function craftguide_giveme(player, ctx, amount)
    local player_name = player:get_player_name()
    if not can_give_items(player) then
        core.log("action", "[sbz_ui] Denied give action to player " .. player_name)
        return
    end
    local item = shown_item(ctx)
    if not item then return end

    local to_give = ItemStack(item)
    if amount < 1 or amount > to_give:get_stack_max() then return end
    to_give:set_count(amount)
    player:get_inventory():add_item("main", to_give)
end

---@param player PlayerRef
---@param ctx PlayerUIState
---@param amount integer Number of crafts, or CRAFT_ALL
---@return boolean redraw
local function craftguide_craft(player, ctx, amount)
    if amount == 0 or amount < CRAFT_ALL or amount > MAX_AMOUNT then return false end
    if not ctx.item then return false end

    local crafts = sbz_ui.crafts_for[ctx.craft_direction][ctx.item:get_name()] or {}
    -- Act on the alternative currently shown
    local craft = crafts[effective_alternate(ctx, #crafts)]
    if not craft then return false end
    if not craft.width then
        local names = {}
        for i, stack in ipairs(craft.output) do
            names[i] = stack:to_string()
        end
        core.log("warning", ("[sbz_ui] Craft for '%s' has no width."):format(table.concat(names, ", ")))
        return false
    end
    if craft.width > CRAFT_GRID_WIDTH then return false end

    if sbz_ui.craftguide_match_craft(player, "main", "craft", craft, amount) < 1 then
        sbz_ui.show_error(player, S("Missing ingredients."))
        return true
    end

    sbz_ui.change_page(player, ctx, "crafting_grid")
    return true
end

---Ingredient grid of a craft, right-aligned to the span of a full-size grid.
---@param craft UiCraftRecipe
---@param craft_type CraftTypeDef
---@param display_size { width: integer, height: integer, items: table }
---@return table|nil widget nil when the slots would be too small
local function ingredient_grid(craft, craft_type, display_size)
    local source = display_size.items or craft.items or {}
    local row_width = display_size.items and display_size.width
        or craft_type.get_shaped_craft_width and craft_type.get_shaped_craft_width(craft)
        or display_size.width

    -- Bigger crafts shrink their slots to the span of a full-size grid
    local longest = math.max(CRAFT_GRID_WIDTH, display_size.width, display_size.height)
    local size = math.min(SLOT_SIZE, (GRID_SPAN - (longest - 1) * SLOT_GAP) / longest)
    if size <= MIN_SLOT_SIZE then return nil end

    local items = {}
    for i, item in pairs(source) do
        items[i] = ItemStack(item)
    end

    local replacements = {}
    for _, r in ipairs(craft.replacements or {}) do
        local candidates = sbz_ui.get_matching_items(r[1])
        for i = 1, table.maxn(items) do
            local stack = items[i]
            if stack and not replacements[stack] and candidates[stack:get_name()] then
                replacements[stack] = ItemStack(r[2])
                break
            end
        end
    end

    local buttons = {}
    for y = 1, display_size.height do
        for x = 1, display_size.width do
            local stack = x <= row_width and items[(y - 1) * row_width + x] or nil
            buttons[#buttons + 1] = stack and stack_button(size, stack, replacements[stack])
                or gui.ItemImageButton { w = size, h = size, item_name = "" }
        end
    end
    return gui.VBox {
        align_h = "right",
        expand = true,
        sbz_ui.grid(buttons, display_size.width, size, { spacing = SLOT_GAP }),
    }
end

---Arrow with the craft type icon on top. The whole arrow and the icon both
---apply the craft type filter and show the craft type as tooltip.
---@param craft UiCraftRecipe
---@param craft_type CraftTypeDef
---@param label string Craft type description
---@return table widget
local function craft_type_arrow(craft, craft_type, label)
    local filter_by_type = sbz_ui.clicking(function(p, c)
        sbz_ui.set_filter(p, c, "type:" .. craft.type)
        return true
    end)
    return gui.Stack {
        align_v = "center",
        gui.Image { w = ARROW_SIZE, h = ARROW_SIZE, texture_name = sbz_ui.icons.arrow },
        gui.ImageButton {
            w = TYPE_ICON_SIZE,
            h = TYPE_ICON_SIZE,
            texture_name = craft_type.icon,
            tooltip = label,
            align_h = "center",
            align_v = "center",
            on_event = filter_by_type,
        },
    }
end

---Horizontal alternate navigation: first, previous, position, next and last
---(no wrapping; buttons at the ends are dimmed). Hidden, not removed, when there is
---nothing to navigate, so the layout below never shifts.
---@param dir "recipe"|"usage"
---@param alternate integer Current index
---@param alternates integer Count
---@return table widget
local function alternate_controls(dir, alternate, alternates)
    -- Clamp to the valid range; redraw only when the index changed
    local function set_index(player, ctx, target)
        local new = math.max(1, math.min(alternates, target))
        if new == alternate then return false end
        sbz_ui.play_click(player:get_player_name())
        ctx.alternate_index = new
        return true
    end

    local at_start, at_end = alternate <= 1, alternate >= alternates
    local position = gui.Label {
        label = ("%d/%d"):format(alternate, alternates),
        tooltip = S(recipe_text[dir], alternate, alternates),
        min_w = ALT_LABEL_MIN_W,
        align_h = "center",
        style = { font = "mono" },
    }

    local row = gui.HBox { spacing = 0.05, align_h = "center", visible = alternates > 1 }
    local function nav_button(icon, dimmed, tooltip, target)
        return gui.ImageButton {
            w = ALT_BTN_SIZE,
            h = ALT_BTN_SIZE,
            texture_name = sbz_ui.icons.dimmed(icon, dimmed),
            tooltip = tooltip,
            on_event = function(p, c)
                return set_index(p, c, target(c))
            end,
        }
    end
    row[1] = nav_button(sbz_ui.icons.first, at_start, first_alt_text[dir], function()
        return 1
    end)
    row[2] = nav_button(sbz_ui.icons.prev, at_start, prev_alt_text[dir], function()
        return alternate - 1
    end)
    row[3] = position
    row[4] = nav_button(sbz_ui.icons.next, at_end, next_alt_text[dir], function()
        return alternate + 1
    end)
    row[5] = nav_button(sbz_ui.icons.last, at_end, last_alt_text[dir], function()
        return alternates
    end)
    return row
end

---Name, id and origin of the selected item.
---@param dir "recipe"|"usage"
---@param item_name string
---@return string text
local function description_text(dir, item_name)
    local def = core.registered_items[item_name]
    local shown = sbz_ui.get_item_description(item_name)
    local lines = { role_text[dir] .. ": " .. shown, "", S("ID: @1", item_name) }
    if def and def.mod_origin then lines[#lines + 1] = S("Mod: @1", def.mod_origin) end
    return table.concat(lines, "\n")
end

---Craft type description, plus cooking time and the "Main recipe" mark where they apply.
---@param craft UiCraftRecipe
---@param craft_type CraftTypeDef
---@return string
local function craft_type_label(craft, craft_type)
    local label = craft_type.description
    if craft.type == "cooking" or craft.type == "fuel" then
        -- Engine recipes carry `time` since 5.17.0; older engines need get_craft_result
        local time = craft.time
        if not time then
            local res = core.get_craft_result {
                method = craft.type,
                width = 1,
                items = { ItemStack(craft.items[1]) },
            }
            time = res and res.time
        end
        if time then label = label .. " " .. S("(@1 seconds)", tostring(time)) end
    end

    if craft.canonical then label = label .. "\n" .. S("Main recipe") end
    return label
end

---Row shown when the item has no recipe/usage: the item and a "no ..." marker around the arrow.
---@param dir "recipe"|"usage"
---@param item_name string
---@return table widget
local function no_craft_row(dir, item_name)
    -- Hug the arrow
    local near = dir == "recipe" and "right" or "left"
    local no_side = gui.VBox {
        align_h = near,
        align_v = "center",
        gui.Image { w = SLOT_SIZE, h = SLOT_SIZE, align_h = "center", texture_name = "ui_no.png" },
        gui.Label { label = no_recipe_text[dir], align_h = "center", style = { font = "mono" } },
    }
    local item_side = stack_button(SLOT_SIZE, ItemStack(item_name))
    item_side.align_h = dir == "usage" and "right" or "left"
    item_side.align_v = "center"
    local left, right = item_side, no_side
    if dir == "recipe" then
        left, right = no_side, item_side
    end
    return gui.HBox {
        spacing = ARROW_SPACING,
        min_h = GRID_SPAN,
        gui.VBox { min_w = GRID_SPAN, align_h = "right", align_v = "center", left },
        gui.Image { w = ARROW_SIZE, h = ARROW_SIZE, texture_name = sbz_ui.icons.arrow },
        gui.VBox { align_v = "center", right },
    }
end

---@param player PlayerRef
---@param ctx PlayerUIState
---@return table widget
local function build_body(player, ctx)
    local title = gui.Label { label = S("Crafting Guide"), align_v = "top" }
    local selected_stack = ctx.item
    if not selected_stack then return gui.VBox { title } end

    local item_name = selected_stack:get_name()

    local dir = ctx.craft_direction
    local crafts = sbz_ui.crafts_for[dir][item_name]
    local alternates = crafts and #crafts or 0
    local alternate = effective_alternate(ctx, alternates)
    local craft = alternates > 0 and crafts[alternate] or nil

    local has_give = can_give_items(player)

    ---@type flow.Node
    local give_widget = gui.Nil {}
    if has_give then
        give_widget = gui.VBox {
            spacing = 0,
            gui.Label { label = S("Give me:") },
            amount_buttons(give_amounts(item_name), function(p, c, amount)
                craftguide_giveme(p, c, amount)
                return false
            end),
        }
    end

    -- The rows above are as tall as their content; the description takes the rest
    local description = description_panel(player, description_text(dir, item_name))

    if not craft then
        return gui.VBox {
            title,
            no_craft_row(dir, item_name),
            alternate_controls(dir, 1, 1),
            give_widget,
            description,
        }
    end

    local outputs = {}
    for i, output in ipairs(craft.output) do
        outputs[i] = stack_button(SLOT_SIZE, output)
    end

    local results = gui.VBox {
        align_v = "center",
        gui.Flow {
            w = RESULT_COLS * (SLOT_SIZE + RESULT_SPACING),
            spacing = RESULT_SPACING,
            unpack(outputs),
        },
    }

    local craft_type = sbz_ui.registered_craft_types[craft.type] or sbz_ui.craft_type_defaults(craft.type, {})
    local label = craft_type_label(craft, craft_type)

    local display_size = craft_type.dynamic_display_size and craft_type.dynamic_display_size(craft)
        or { width = craft_type.width, height = craft_type.height }
    local grid = display_size.width and ingredient_grid(craft, craft_type, display_size)
    grid = grid
        or gui.Textarea { w = GRID_SPAN, h = GRID_SPAN / 2, default = S("This recipe is too large to be displayed.") }

    -- Stacked rather than side by side: info and actions together can exceed the body width
    local bottom = gui.VBox { spacing = 0.1 }

    local actions = gui.HBox { spacing = 0.4 }
    if config.enable_craftguide_craft and craft_type.uses_crafting_grid and display_size.width <= CRAFT_GRID_WIDTH then
        local row = amount_buttons(CRAFT_AMOUNTS, craftguide_craft)
        row[#row + 1] = gui.Button {
            min_w = AMOUNT_BTN_MIN_W,
            label = S("All"),
            on_event = sbz_ui.clicking(function(p, c)
                return craftguide_craft(p, c, CRAFT_ALL)
            end),
        }
        actions[#actions + 1] = gui.VBox { spacing = 0, gui.Label { label = S("To craft grid:") }, row }
    end
    if has_give then actions[#actions + 1] = give_widget end
    if #actions > 0 then bottom[#bottom + 1] = actions end

    return gui.VBox {
        title,
        gui.HBox {
            spacing = ARROW_SPACING,
            min_h = GRID_SPAN,
            gui.VBox { min_w = GRID_SPAN, align_v = "center", grid },
            craft_type_arrow(craft, craft_type, label),
            results,
        },
        alternate_controls(dir, alternate, alternates),
        #bottom > 0 and bottom or gui.Nil {},
        description,
    }
end

sbz_ui.register_page("recipe_page", {
    build = function(player, ctx)
        -- The description takes the space the inventory would
        return build_body(player, ctx), { draw_inventory = false }
    end,
})
