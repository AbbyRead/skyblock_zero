-- Widgets of the item browser column (categories, item grid, status row, search
-- controls) and the tab button strip, built from a layout style.

local S = core.get_translator("sbz_ui")
local gui = flow.widgets
local metrics = sbz_ui.metrics
local icons = sbz_ui.icons

local UNSELECTED_SCALE = 0.8 -- Size of a category button that is not the active one

---Clicking a tab button either displays the corresponding page or invokes an effect or state.
---@param player PlayerRef
---@param ctx PlayerUIState
---@param def ButtonDef
---@return boolean redraw
local function on_tab_click(player, ctx, def)
    local player_name = player:get_player_name()
    if def.condition and not def.condition(player) then
        sbz_ui.show_error(player, S("Action disallowed. Preconditions not met."))
        return true
    end
    sbz_ui.play_click(player_name)
    if def.action then
        -- Not a page change; still counts as a transition (clears the notice)
        sbz_ui.change_page(player, ctx, ctx.page)
        return def.action(player) == true
    end
    sbz_ui.change_page(player, ctx, def.name)
    return true
end

---Clear Inventory button for players allowed to use it, sized like a tab button.
---@param player PlayerRef
---@param style PerPlayerStyle
---@return table|nil widget nil when the player cannot clear their inventory
local function clear_inventory_button(player, style)
    if not sbz_ui.can_clear_inventory(player) then return nil end
    return gui.ImageButton {
        w = style.btn_size,
        h = style.btn_size,
        texture_name = icons.trash,
        tooltip = S("Clear inventory"),
        on_event = sbz_ui.clear_inventory,
    }
end

---Resolve a button field that is either a value or a function of the player.
---@param value string|fun(player: PlayerRef): string
---@param player PlayerRef
---@return string
local function resolve_field(value, player)
    if type(value) == "function" then return value(player) end
    return value
end

function sbz_ui.tab_buttons(player, ctx, style)
    local hide_disabled = sbz_ui.get_setting(player, "hide_disabled_buttons")
    local widgets = {}

    local buttons = table.copy(sbz_ui.buttons)
    table.sort(buttons, function(a, b)
        if a.name == "to_core" then return false end
        if b.name == "to_core" then return true end
        return false
    end)

    for _, def in ipairs(buttons) do
        if not (style.is_lite_mode and def.hide_lite) then
            local enabled = def.condition == nil or def.condition(player)
            local image = resolve_field(def.image, player)
            if enabled then
                widgets[#widgets + 1] = gui.ImageButton {
                    name = def.style and def.name or nil,
                    w = style.btn_size,
                    h = style.btn_size,
                    style = def.style,
                    pressed_texture_name = def.pressed_texture_name,
                    drawborder = def.drawborder,
                    texture_name = image,
                    tooltip = resolve_field(def.tooltip, player),
                    on_event = function(p, c)
                        return on_tab_click(p, c --[[@as PlayerUIState]], def)
                    end,
                }
            elseif not hide_disabled then
                widgets[#widgets + 1] = gui.Image {
                    w = style.btn_size,
                    h = style.btn_size,
                    texture_name = image .. "^[colorize:#808080:alpha",
                }
            end
        end
    end

    widgets[#widgets + 1] = clear_inventory_button(player, style)

    local strip = sbz_ui.grid(widgets, style.tab_cols, style.btn_size)
    local rows = math.ceil(#widgets / style.tab_cols)
    if rows <= style.tab_rows then return strip end
    return gui.ScrollableVBox {
        name = "tabbtnscroll",
        h = metrics.span(style.tab_rows, style.btn_size, metrics.btn_gap),
        strip,
    }
end

function sbz_ui.category_panel(player, ctx, style)
    local cols = style.pagecols
    local category_list = sbz_ui.get_visible_categories(player)
    local count = #category_list
    local scroll = count > cols and math.min(ctx.category_scroll, count - cols) or 0

    -- Smaller than a tab button, centered in the same footprint
    local function inset_button(image, scale, def)
        local size = style.btn_size * scale
        def.w, def.h = size, size
        def.padding = (style.btn_size - size) / 2
        -- Category symbols are item names or textures
        if core.registered_items[image] then
            def.item_name = image
            return gui.ItemImageButton(def)
        end
        def.texture_name = image:find(":", 1, true) and "unknown_item.png" or image
        return gui.ImageButton(def)
    end

    local row = gui.HBox { spacing = metrics.btn_gap }
    for index, category in ipairs(category_list) do
        local column = index - scroll
        if column > 0 and column <= cols then
            local tooltip = category.label
            if category.description ~= "" then tooltip = tooltip .. "\n" .. category.description end
            local button_name = "category_" .. category.name
            row[#row + 1] = inset_button(category.symbol, ctx.category == category.name and 1 or UNSELECTED_SCALE, {
                name = button_name,
                on_event = function(p, c)
                    if c.category == category.name then return false end
                    sbz_ui.play_click(p:get_player_name())
                    c.category = category.name
                    sbz_ui.apply_filter(p, c.form.searchbox or "")
                    return true
                end,
            })
            -- Not the `tooltip` parameter: that is emitted before the button, and an item button
            -- then replaces it with its item's description when Luanti parses the button. A
            -- gui.Tooltip placed after the button wins. It is invisible and takes no space.
            row[#row + 1] = gui.Tooltip { gui_element_name = button_name, tooltip_text = tooltip }
        end
    end

    local function scroll_button(image, step, tooltip, visible)
        return inset_button(image, UNSELECTED_SCALE, {
            tooltip = tooltip,
            visible = visible,
            on_event = function(p, c)
                local new = math.max(0, math.min(count - cols, c.category_scroll + step))
                local changed = new ~= c.category_scroll
                c.category_scroll = new
                if changed then sbz_ui.play_click(p:get_player_name()) end
                return changed
            end,
        })
    end

    -- The label takes the slack. Unusable arrows are hidden, not removed, so they keep their space.
    local header = gui.HBox {
        spacing = metrics.btn_gap,
        gui.Label { label = S("Category:"), expand = true, align_h = "left" },
    }
    if count > cols then
        header[#header + 1] = scroll_button(icons.prev, -1, S("Scroll categories left"), scroll > 0)
        header[#header + 1] = scroll_button(icons.next, 1, S("Scroll categories right"), count - scroll > cols)
    end

    return sbz_ui.panel(player, gui.VBox { spacing = metrics.btn_gap, header, row })
end

function sbz_ui.item_grid(ctx, style)
    local size = style.btn_size
    local buttons = {}
    for i = ctx.index, ctx.index + style.items_per_page - 1 do
        local name = ctx.items[i]
        local item = core.registered_items[name]
        if item then
            local tooltip = sbz_ui.get_item_description(name)
            if item.mod_origin then tooltip = tooltip .. " [" .. item.mod_origin .. "]" end
            buttons[#buttons + 1] = gui.ItemImageButton {
                w = size,
                h = size,
                item_name = name,
                tooltip = tooltip,
                on_event = function(p, c)
                    return sbz_ui.on_item_click(p, c --[[@as PlayerUIState]], name)
                end,
            }
        end
    end

    -- Blank cells keep a short last page from resizing the grid
    local cells = sbz_ui.grid(buttons, style.pagecols, size, { rows = style.pagerows })
    if #buttons > 0 then return cells end
    return gui.Stack {
        cells,
        gui.Label {
            label = style.is_lite_mode and S("No matches.") or S("No matching items"),
            align_h = "left",
            align_v = "top",
        },
    }
end

local STATUS_GAP = 0.4 -- Least space between the page text and the filter
local CHAR_WIDTH = 0.21 -- Flow's estimate of a label character
local FILTER_PREFIX_CHARS = 8 -- Room kept for "Filter: " (full mode)

---@param ctx PlayerUIState
---@param style PerPlayerStyle
---@return integer current
---@return integer total
local function page_info(ctx, style)
    local total = math.max(1, math.ceil(#ctx.items / style.items_per_page))
    return math.floor((ctx.index - 1) / style.items_per_page) + 1, total
end

---Page number on the left and active filter on the right, above the item grid.
function sbz_ui.status_row(ctx, style)
    local width = metrics.span(style.pagecols, style.btn_size, metrics.btn_gap)
    local current, total = page_info(ctx, style)
    local lite = style.is_lite_mode
    local page_text = lite and S("@1/@2", tostring(current), tostring(total))
        or S("Page") .. ": " .. S("@1 of @2", tostring(current), tostring(total))

    local row = gui.HBox { spacing = STATUS_GAP }
    -- The translated page text is escaped, so size by the plain form
    local page_chars = #tostring(current) + #tostring(total) + (lite and 1 or 11)
    row[#row + 1] = gui.Label { label = page_text }

    if ctx.filter ~= "" then
        local room = math.floor((width - page_chars * CHAR_WIDTH - STATUS_GAP) / CHAR_WIDTH)
        room = math.max(1, room - (lite and 0 or FILTER_PREFIX_CHARS))
        local text = ctx.filter
        if #text > room then text = text:sub(1, math.max(1, room - 3)) .. "..." end
        row[#row + 1] = gui.Label {
            label = lite and text or S("Filter") .. ": " .. text,
            tooltip = S("Filter") .. ": " .. ctx.filter,
            expand = true,
            align_h = "right",
        }
    end
    return row
end

function sbz_ui.search_controls(player, ctx, style)
    local size = style.btn_size

    local function button(image, tooltip, on_event)
        return gui.ImageButton { w = size, h = size, texture_name = image, tooltip = tooltip, on_event = on_event }
    end

    local function submit(p, c)
        local text = c.form.searchbox or ""
        if text == c.filter then return false end
        sbz_ui.apply_filter(p, text)
        sbz_ui.play_click(p:get_player_name())
        return true
    end

    local current_page, total_pages = page_info(ctx, style)

    local function go_to_page(delta, absolute)
        return function(p, c)
            local target = math.max(1, math.min(total_pages, absolute or (current_page + delta)))
            if target == current_page then return false end
            sbz_ui.play_click(p:get_player_name())
            c.index = (target - 1) * style.items_per_page + 1
            return true
        end
    end

    local function sort_button(image, tooltip, az)
        local active = (ctx.sort_az and true or false) == az
        return button(icons.dimmed(image, not active), tooltip, function(p, c)
            c.sort_az = az
            sbz_ui.play_click(p:get_player_name())
            sbz_ui.apply_filter(p, c.filter or "")
            return true
        end)
    end

    -- The field takes whatever width the two buttons beside it leave
    local search_row = gui.HBox {
        spacing = metrics.btn_gap,
        sbz_ui.themed_field(player, {
            name = "searchbox",
            h = size,
            expand = true,
            enter_after_edit = true,
            on_key_enter = submit,
        }),
        button("ui_search_icon.png", S("Search"), submit),
        button("ui_reset_icon.png", S("Reset search and display everything"), function(p, c)
            if c.filter == "" then return false end
            sbz_ui.play_click(p:get_player_name())
            sbz_ui.apply_filter(p, "")
            c.form.searchbox = ""
            return true
        end),
    }
    local nav_row = gui.HBox {
        spacing = metrics.btn_gap,
        button(icons.first, S("First page"), go_to_page(nil, 1)),
        button(icons.prev, S("Back one page"), go_to_page(-1)),
        button(icons.next, S("Forward one page"), go_to_page(1)),
        button(icons.last, S("Last page"), go_to_page(nil, total_pages)),
    }

    local sort_az = sort_button("sbz_az_sort_icon.png", S("Sort by Name, A-Z"), true)
    local sort_id = sort_button("sbz_id_sort_icon.png", S("Sort by Item ID (mod:item)"), false)

    -- Put sort buttons at the end of the navigation row in both modes.
    nav_row[#nav_row + 1] = sort_az
    nav_row[#nav_row + 1] = sort_id

    local below_items_list = {
        spacing = metrics.btn_gap,
        search_row,
        nav_row,
    }

    if style.is_lite_mode then
        local tabs = sbz_ui.tab_buttons(player, ctx, style)
        tabs.align_h = "left" -- Same cell pitch as the nav row, so the columns line up
        below_items_list[#below_items_list + 1] = tabs
    end

    return gui.VBox(below_items_list)
end
