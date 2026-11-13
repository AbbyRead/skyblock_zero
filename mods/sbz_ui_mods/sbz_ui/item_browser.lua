local gui = flow.widgets
local browser = sbz_ui.browser
local metrics = sbz_ui.metrics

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
        -- 5 columns = the 4 nav buttons + the sort column beside them, so the
        -- grid, categories and tabs are as wide as the controls below
        pagecols = 5,
        pagerows = 5,
        btn_size = 0.7,
        tab_cols = 5,
        tab_rows = 2,
    },
}
for _, style in pairs(STYLES) do
    style.items_per_page = style.pagecols * style.pagerows
end

---@param player PlayerLike
---@return PerPlayerStyle
function sbz_ui.get_style(player)
    return sbz_ui.get_setting(player, "lite") and STYLES.lite or STYLES.full
end

local creative = rawget(_G, "creative") or rawget(_G, "creative_inventory")
if creative then
    function creative.set_creative_formspec(player, start_i, pagenum)
        return
    end
end

-- Compute minimum window size from metrics and style
---@param style PerPlayerStyle
---@return { w: number, h: number }
function sbz_ui.get_inventory_size(style)
    if style.is_lite_mode then
        return {
            w = metrics.slots(metrics.inv_cols) + metrics.column_gap + metrics.slots(style.pagecols) - 1.65,
            h = metrics.slots(style.pagerows) + metrics.slots(style.tab_rows) + metrics.gap + (2 * metrics.panel_pad) + 0.15,
        }
    else
        return {
            w = metrics.slots(metrics.inv_cols) + metrics.column_gap + metrics.slots(style.pagecols) - 2.6,
            h = metrics.slots(style.pagerows) + (2 * metrics.panel_pad) + 0.3,
        }
    end
end

-- Shell

---Look up the page for `ctx.page`. An unknown page falls back to the default
---(and is corrected in `ctx`, so the warning is not repeated on every redraw).
---@param ctx PlayerUIState
---@return PageDef|nil
local function resolve_page(ctx)
    local page = sbz_ui.pages[ctx.page]
    if page then return page end
    core.log("warning", "[sbz_ui] Unknown page '" .. tostring(ctx.page) .. "', falling back to '" .. sbz_ui.default .. "'")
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

    local dock = gui.VBox{ spacing = metrics.gap }
    if with_inventory then
        local inventory = sbz_ui.main_inventory(player)
        inventory.align_h = "left"
        dock[#dock + 1] = inventory
    end
    if not style.is_lite_mode then dock[#dock + 1] = browser.tab_buttons(player, ctx, style) end

    return gui.VBox{
        spacing = metrics.gap,
        min_w = metrics.page_w,
        body,
        #dock > 0 and dock or gui.Nil{},
    }
end

---Right column: categories on top, then the item grid with its status row, and the search
---controls (plus the tab strip in lite mode) at the bottom.
---@param player PlayerRef
---@param ctx PlayerUIState
---@param style PerPlayerStyle
---@return table widget
local function browser_column(player, ctx, style)
    local grid = browser.item_grid(ctx, style)
    grid.expand = true
    local browse = gui.VBox{
        spacing = metrics.btn_gap,
        expand = true,
        browser.status_row(ctx, style),
        grid,
    }

    local controls = browser.search_controls(player, ctx, style)
    controls.align_h = "center"
    local dock = gui.VBox{ spacing = metrics.btn_gap, controls }
    if style.is_lite_mode then
        local tabs = browser.tab_buttons(player, ctx, style)
        tabs.align_h = "center"
        dock[#dock + 1] = tabs
    end

    return gui.VBox{
        spacing = metrics.btn_gap,
        browser.categories(player, ctx, style),
        -- Rows below the category panel line up with the item grid, which is
        -- narrower than the panel by the panel's padding
        gui.VBox{
            spacing = metrics.gap,
            expand = true,
            align_h = "center",
            browse,
            dock,
        },
    }
end

---One Flow form for the whole inventory: the registered page's body on the
---left, the item browser on the right, and the tab buttons along the bottom.
---Flow form of the whole inventory
---@type flow.Form
sbz_ui.form = flow.make_gui(function(player, flow_ctx)
    local state = flow_ctx --[[@as PlayerUIState]]
    local style = sbz_ui.get_style(player)
    local page = resolve_page(state)
    if not page then return gui.Nil{} end
    local body, options = page.build(player, state, style)

    local left = page_column(player, state, style, body, options or {})
    -- Overlaid, so showing or hiding it never shifts the page
    if state.notice then left = gui.Stack{ left, sbz_ui.notice_banner(player, state.notice, metrics.page_w) } end

    return gui.HBox{
        spacing = metrics.column_gap,
        left,
        browser_column(player, state, style),
    }
end)
