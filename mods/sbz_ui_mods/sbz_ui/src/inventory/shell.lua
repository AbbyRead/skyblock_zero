-- The inventory window: one Flow form with the registered page on the left, the
-- item browser on the right and the tab buttons along the bottom.

local gui = flow.widgets
local metrics = sbz_ui.metrics

--------------------------------------------------------------------------------
-- Layout styles
--------------------------------------------------------------------------------

-- Only leaf sizes live here: Flow works the window size out from them.
local STYLES = {
    full = {
        is_lite_mode = false,
        pagecols = 8,
        pagerows = 9,
        btn_size = 0.75,
        tab_cols = 12,
        tab_rows = 1,
    },
    lite = {
        is_lite_mode = true,
        -- 6 columns = the nav row (4 page buttons + 2 sort buttons), so the
        -- grid, categories and tabs are as wide as the controls below
        pagecols = 6,
        pagerows = 6,
        btn_size = 0.7, -- Note: not currently used
        tab_cols = 6,
        tab_rows = 2,
    },
}
for _, style in pairs(STYLES) do
    style.items_per_page = style.pagecols * style.pagerows
end

function sbz_ui.get_style(player)
    return sbz_ui.get_setting(player, "lite") and STYLES.lite or STYLES.full
end

-- One-off adjustments, not derived: in lite mode the width they imply is narrower than the item
-- grid it frames, so they cannot be a content measure. Change them only against the real window.
local MIN_SIZE_ADJUSTMENT = {
    full = { width = 2.6, height = 0.3 },
    lite = { width = 2.9, height = 0.15 },
}

function sbz_ui.window_min_size(style)
    if style.is_lite_mode then
        return {
            w = metrics.slots(metrics.inv_cols)
                + metrics.column_gap
                + metrics.slots(style.pagecols)
                - MIN_SIZE_ADJUSTMENT.lite.width,
            h = metrics.slots(style.pagerows)
                + metrics.slots(style.tab_rows)
                + metrics.gap
                + (2 * metrics.panel_pad)
                + MIN_SIZE_ADJUSTMENT.lite.height,
        }
    else
        return {
            w = metrics.slots(metrics.inv_cols)
                + metrics.column_gap
                + metrics.slots(style.pagecols)
                - MIN_SIZE_ADJUSTMENT.full.width,
            h = metrics.slots(style.pagerows) + (2 * metrics.panel_pad) + MIN_SIZE_ADJUSTMENT.full.height,
        }
    end
end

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

--------------------------------------------------------------------------------
-- Redraw triggers
--------------------------------------------------------------------------------

-- Lite mode, hidden groups and the like change which items the browser lists.
sbz_ui.register_on_setting_changed(function(player)
    local ctx = sbz_ui.get_context(player)
    sbz_ui.apply_filter(player, ctx.form.searchbox or "")
    sbz_ui.refresh(player)
end)

-- Runs after all mods are loaded so every item is registered for the filter.
core.register_on_mods_loaded(function()
    core.register_on_joinplayer(function(player)
        sbz_ui.apply_filter(player, "")
        sbz_ui.refresh(player)
    end)
end)
