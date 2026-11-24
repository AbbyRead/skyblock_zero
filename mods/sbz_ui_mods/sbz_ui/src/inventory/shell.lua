-- The inventory window: one Flow form with the registered page on the left, the
-- item browser on the right and the tab buttons along the bottom. The shell owns the form, so
-- it also owns redrawing it (`refresh`).

local gui = flow.widgets
local metrics = sbz_ui.metrics

--------------------------------------------------------------------------------
-- Shell
--------------------------------------------------------------------------------

---Look up the page for `ctx.page`. An unknown page falls back to the default
---(and is corrected in `ctx`, so the warning is not repeated on every redraw).
---@param ctx PlayerUIState
---@return PageDef|nil
local function resolve_page(ctx)
    local page = sbz_ui.pages[ctx.page]
    if page then return page end
    core.log(
        "warning",
        "[sbz_ui] Unknown page '" .. tostring(ctx.page) .. "', falling back to '" .. sbz_ui.default .. "'"
    )
    page = sbz_ui.pages[sbz_ui.default]
    if page then
        ctx.page = sbz_ui.default
        return page
    end
    core.log("error", "[sbz_ui] Default page '" .. sbz_ui.default .. "' is not registered")
end

---Left column: the page body fills what the main inventory and the tab strip leave.
---@param player PlayerRef
---@param ctx PlayerUIState
---@param style PerPlayerStyle
---@param body table Page widget
---@param options { draw_inventory: boolean? }
---@return table widget
local function page_column(player, ctx, style, body, options)
    local with_inventory = options.draw_inventory ~= false
    body.expand = true

    local dock = gui.VBox { spacing = metrics.gap }
    if with_inventory then
        local inventory = sbz_ui.main_inventory(player)
        inventory.align_h = "left"
        dock[#dock + 1] = inventory
    end
    if not style.is_lite_mode then dock[#dock + 1] = sbz_ui.tab_buttons(player, ctx, style) end

    return gui.VBox {
        spacing = metrics.gap,
        min_w = metrics.page_w,
        body,
        #dock > 0 and dock or gui.Nil {},
    }
end

---Right column: categories on top, then the item grid with its status row, and the
---search controls (plus the tab strip in lite mode) at the bottom.
---@param player PlayerRef
---@param ctx PlayerUIState
---@param style PerPlayerStyle
---@return table widget
local function browser_column(player, ctx, style)
    local grid = sbz_ui.item_grid(ctx, style)
    grid.expand = true
    local browse = gui.VBox {
        spacing = metrics.btn_gap,
        expand = true,
        sbz_ui.status_row(ctx, style),
        grid,
    }

    local controls = sbz_ui.search_controls(player, ctx, style)
    controls.align_h = "center"

    return gui.VBox {
        spacing = metrics.btn_gap,
        sbz_ui.category_panel(player, ctx, style),
        -- Rows below the category panel line up with the item grid, which is
        -- narrower than the panel by the panel's padding
        gui.VBox {
            spacing = metrics.gap,
            expand = true,
            align_h = "center",
            browse,
            controls,
        },
    }
end

---One Flow form for the whole inventory: the registered page's body on the
---left, the item browser on the right, and the tab buttons along the bottom.
---flow.make_gui runs the builder function again on every redraw; the context
---table (`PlayerUIState` here) is passed in and kept between redraws.
sbz_ui.form = flow.make_gui(function(player, flow_ctx)
    local state = flow_ctx --[[@as PlayerUIState]]
    local style = sbz_ui.get_style(player)
    local page = resolve_page(state)
    if not page then return gui.Nil {} end
    local body, options = page.build(player, state, style)

    local left = page_column(player, state, style, body, options or {})
    -- Overlaid, so showing or hiding it never shifts the page
    if state.notice then left = gui.Stack { left, sbz_ui.notice_banner(player, state.notice, metrics.page_w) } end

    return gui.HBox {
        spacing = metrics.column_gap,
        left,
        browser_column(player, state, style),
    }
end)

---Redraws the player's inventory form
---@param player PlayerRef
function sbz_ui.refresh(player)
    sbz_ui.form:set_as_inventory_for(player, sbz_ui.get_context(player))
end
