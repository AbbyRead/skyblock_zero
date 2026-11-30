-- Widgets of the item browser column (inventory/browser_widgets.lua): the tab strip's
-- layout, category panel, item grid, status row and search controls.

describe("browser widgets", function()
    local env, player, ctx, full, lite
    local W

    ---@param tree table
    ---@param query table
    local function first(tree, query)
        return W.first(tree, query)
    end

    ---Button of a widget tree by tooltip.
    local function by_tooltip(tree, tooltip)
        return assert(first(tree, { tooltip = tooltip }), "no widget with tooltip " .. tooltip)
    end

    ---Replace every category with `names` (in that order); returns the names.
    ---@param names string[]
    ---@param extra? table<string, table> per-category config
    local function use_categories(names, extra)
        for _, entry in ipairs(table.copy(sbz_ui.category_list)) do
            sbz_ui.remove_category(entry.name)
        end
        for i, name in ipairs(names) do
            local config = { index = i, symbol = "zz_" .. name .. ".png" }
            for k, v in pairs(extra and extra[name] or {}) do
                config[k] = v
            end
            sbz_ui.register_category(name, config)
        end
    end

    ---@param count integer
    ---@return string[]
    local function item_names(count)
        local names = {}
        for i = 1, count do
            names[i] = ("zz:item%03d"):format(i)
            core.register_node(names[i], { description = "Item " .. i })
        end
        return names
    end

    before_each(function()
        W = sbz_env.widgets
        env = sbz_env.load()
        player = env.add_player("alice")
        env.initialize()
        ctx = sbz_ui.get_context(player)
        full, lite = sbz_ui.get_layout_style(false), sbz_ui.get_layout_style(true)
    end)

    describe("tab strip layout", function()
        ---Register enough always-visible buttons to overflow any strip.
        local function overflow()
            for i = 1, 30 do
                sbz_ui.register_button("zz_btn" .. i, { texture_name = "blank.png", tooltip = "B" .. i })
            end
        end

        it("is a grid as wide as the style's tab columns when everything fits", function()
            local roomy = table.copy(full)
            roomy.tab_cols = 100

            local strip = sbz_ui.tab_buttons(player, ctx, roomy)

            assert.equal("Grid", strip.type)
            assert.equal(100, strip.w)
            assert.equal(1, strip.h)
        end)

        it("scrolls when the buttons need more rows than the style allows", function()
            overflow()

            local strip = sbz_ui.tab_buttons(player, ctx, full)

            assert.equal("ScrollableVBox", strip.type)
            assert.equal("tabbtnscroll", strip.name)
            assert.equal(sbz_ui.metrics.span(full.tab_rows, full.btn_size, sbz_ui.metrics.btn_gap), strip.h)
            local grid = assert(first(strip, { type = "Grid" }))
            assert.equal(full.tab_cols, grid.w)
        end)

        it("sizes the scroll area by the lite style's row count", function()
            overflow()

            local strip = sbz_ui.tab_buttons(player, ctx, lite)

            assert.equal("ScrollableVBox", strip.type)
            assert.equal(sbz_ui.metrics.span(lite.tab_rows, lite.btn_size, sbz_ui.metrics.btn_gap), strip.h)
        end)

        it("does not scroll while the rows still fit", function()
            -- A lite strip holds tab_cols * tab_rows buttons; stay within it
            local fits = table.copy(lite)
            fits.tab_cols = 100
            fits.tab_rows = 1

            assert.equal("Grid", sbz_ui.tab_buttons(player, ctx, fits).type)
        end)
    end)

    describe("category panel", function()
        ---The category buttons in the panel, in order.
        local function category_buttons(tree)
            return W.find_all(tree, function(node)
                return type(node.name) == "string" and node.name:sub(1, 9) == "category_"
            end)
        end

        local function panel(style)
            return sbz_ui.category_panel(player, ctx, style or full)
        end

        describe("with few categories", function()
            before_each(function()
                use_categories({ "alpha", "beta", "gamma" }, {
                    alpha = { label = "Alpha", description = "The first" },
                    beta = { label = "Beta" },
                })
            end)

            it("is a padded panel headed by a category label", function()
                local tree = panel()

                assert.equal("Stack", tree.type)
                assert.equal(sbz_ui.metrics.panel_pad, tree.padding)
                assert.is_true(W.has_label(tree, "Category:"))
            end)

            it("draws one named button per visible category, in category order", function()
                local names = {}
                for _, button in ipairs(category_buttons(panel())) do
                    names[#names + 1] = button.name
                end

                assert.same({ "category_alpha", "category_beta", "category_gamma" }, names)
            end)

            it("has no scroll arrows", function()
                local tree = panel()

                assert.is_nil(first(tree, { tooltip = "Scroll categories left" }))
                assert.is_nil(first(tree, { tooltip = "Scroll categories right" }))
            end)

            it("tooltips each button with its label, and the description when there is one", function()
                local tree = panel()

                local alpha = first(tree, { type = "Tooltip", gui_element_name = "category_alpha" })
                local beta = first(tree, { type = "Tooltip", gui_element_name = "category_beta" })
                local gamma = first(tree, { type = "Tooltip", gui_element_name = "category_gamma" })

                assert.equal("Alpha\nThe first", alpha.tooltip_text)
                assert.equal("Beta", beta.tooltip_text)
                assert.equal("gamma", gamma.tooltip_text) -- label defaults to the name
            end)

            it("places each tooltip right after its button", function()
                local row = assert(W.find(panel(), function(node)
                    return node.type == "HBox" and type(node[1]) == "table" and node[1].name == "category_alpha"
                end))
                local kinds = {}
                for i = 1, table.maxn(row) do
                    kinds[#kinds + 1] = row[i].type
                end

                assert.same({
                    "ImageButton", "Tooltip", "ImageButton", "Tooltip", "ImageButton", "Tooltip",
                }, kinds)
            end)

            it("draws the selected category full size and the others smaller and centered", function()
                ctx.category = "beta"
                local buttons = category_buttons(panel())

                local active, other = buttons[2], buttons[1]
                assert.equal(full.btn_size, active.w)
                assert.equal(full.btn_size, active.h)
                assert.equal(0, active.padding)
                assert.is_true(other.w < full.btn_size)
                assert.equal(other.w, other.h)
                assert.near((full.btn_size - other.w) / 2, other.padding, 1e-9)
            end)

            it("shows a texture symbol as an image button", function()
                local button = category_buttons(panel())[1]

                assert.equal("ImageButton", button.type)
                assert.equal("zz_alpha.png", button.texture_name)
            end)

            it("shows an item symbol as an item button", function()
                core.register_node("zz:symbol", { description = "Symbol" })
                sbz_ui.register_category("alpha", { symbol = "zz:symbol" })

                local button = category_buttons(panel())[1]

                assert.equal("ItemImageButton", button.type)
                assert.equal("zz:symbol", button.item_name)
                assert.is_nil(button.texture_name)
            end)

            it("falls back to the unknown-item texture for an unregistered item symbol", function()
                sbz_ui.register_category("alpha", { symbol = "zz:not_registered" })

                local button = category_buttons(panel())[1]

                assert.equal("ImageButton", button.type)
                assert.equal("unknown_item.png", button.texture_name)
            end)

            it("hides categories whose condition is false", function()
                sbz_ui.register_category("beta", { condition = function() return false end })

                local names = {}
                for _, button in ipairs(category_buttons(panel())) do
                    names[#names + 1] = button.name
                end

                assert.same({ "category_alpha", "category_gamma" }, names)
            end)

            describe("clicking a category", function()
                local applied

                before_each(function()
                    applied = {}
                    sbz_ui.apply_filter = function(_, text)
                        applied[#applied + 1] = text
                    end
                end)

                it("selects it, refilters with the search box text and plays a click", function()
                    ctx.form.searchbox = "needle"
                    local before = #env.sounds

                    local redraw = W.click(category_buttons(panel())[2], player, ctx)

                    assert.is_true(redraw)
                    assert.equal("beta", ctx.category)
                    assert.same({ "needle" }, applied)
                    assert.equal(before + 1, #env.sounds)
                end)

                it("filters with an empty string when the search box was never used", function()
                    W.click(category_buttons(panel())[2], player, ctx)

                    assert.same({ "" }, applied)
                end)

                it("does nothing for the category that is already selected", function()
                    ctx.category = "alpha"
                    local before = #env.sounds

                    local redraw = W.click(category_buttons(panel())[1], player, ctx)

                    assert.is_false(redraw)
                    assert.same({}, applied)
                    assert.equal(before, #env.sounds)
                end)
            end)
        end)

        describe("with more categories than columns", function()
            local names

            before_each(function()
                names = {}
                for i = 1, full.pagecols + 4 do
                    names[i] = ("cat%02d"):format(i)
                end
                use_categories(names)
            end)

            ---Names of the category buttons shown.
            local function shown(tree)
                local out = {}
                for _, button in ipairs(category_buttons(tree)) do
                    out[#out + 1] = button.name:sub(10)
                end
                return out
            end

            local function left_arrow(tree)
                return by_tooltip(tree, "Scroll categories left")
            end

            local function right_arrow(tree)
                return by_tooltip(tree, "Scroll categories right")
            end

            it("shows only as many categories as there are columns", function()
                local list = shown(panel())

                assert.equal(full.pagecols, #list)
                assert.equal("cat01", list[1])
            end)

            it("shows fewer columns in lite mode", function()
                assert.equal(lite.pagecols, #shown(panel(lite)))
            end)

            it("starts the window at the scroll offset", function()
                ctx.category_scroll = 3

                local list = shown(panel())

                assert.equal("cat04", list[1])
                assert.equal(full.pagecols, #list)
            end)

            it("clamps a scroll offset past the end so the last categories stay in view", function()
                ctx.category_scroll = 50

                local list = shown(panel())

                assert.equal(full.pagecols, #list)
                assert.equal(names[#names], list[#list])
            end)

            it("hides the left arrow at the start and the right arrow at the end", function()
                ctx.category_scroll = 0
                local tree = panel()
                assert.is_false(left_arrow(tree).visible)
                assert.is_true(right_arrow(tree).visible)

                ctx.category_scroll = #names - full.pagecols
                tree = panel()
                assert.is_true(left_arrow(tree).visible)
                assert.is_false(right_arrow(tree).visible)

                ctx.category_scroll = 2
                tree = panel()
                assert.is_true(left_arrow(tree).visible)
                assert.is_true(right_arrow(tree).visible)
            end)

            it("keeps the hidden arrows in the layout so the others do not shift", function()
                local tree = panel()

                assert.is_table(left_arrow(tree))
                assert.equal(left_arrow(tree).w, right_arrow(tree).w)
            end)

            it("scrolls one step per arrow click and plays a click", function()
                local before = #env.sounds

                assert.is_true(W.click(right_arrow(panel()), player, ctx))
                assert.equal(1, ctx.category_scroll)
                assert.equal(before + 1, #env.sounds)

                assert.is_true(W.click(left_arrow(panel()), player, ctx))
                assert.equal(0, ctx.category_scroll)
            end)

            it("stays put, silently, at either end", function()
                local before = #env.sounds

                assert.is_false(W.click(left_arrow(panel()), player, ctx))
                assert.equal(0, ctx.category_scroll)

                ctx.category_scroll = #names - full.pagecols
                assert.is_false(W.click(right_arrow(panel()), player, ctx))
                assert.equal(#names - full.pagecols, ctx.category_scroll)
                assert.equal(before, #env.sounds)
            end)

            it("clamps a stale oversized offset when scrolling back", function()
                ctx.category_scroll = 50
                local left = left_arrow(panel())

                W.click(left, player, ctx)

                assert.equal(#names - full.pagecols, ctx.category_scroll)
            end)

            it("draws the arrows with the previous and next icons", function()
                local tree = panel()

                assert.equal(sbz_ui.icons.prev, left_arrow(tree).texture_name)
                assert.equal(sbz_ui.icons.next, right_arrow(tree).texture_name)
            end)
        end)

        it("shows an empty row when no category is visible", function()
            use_categories({ "alpha" }, { alpha = { condition = function() return false end } })

            local tree = panel()

            assert.same({}, category_buttons(tree))
            assert.is_true(W.has_label(tree, "Category:"))
        end)
    end)

    describe("item grid", function()
        ---Item buttons of the grid, in order.
        local function buttons(tree)
            return W.query(tree, { type = "ItemImageButton" })
        end

        local function names_of(tree)
            local out = {}
            for _, button in ipairs(buttons(tree)) do
                out[#out + 1] = button.item_name
            end
            return out
        end

        it("shows one button per item, sized from the style", function()
            ctx.items = item_names(5)

            local list = buttons(sbz_ui.item_grid(ctx, full))

            assert.equal(5, #list)
            assert.equal(full.btn_size, list[1].w)
            assert.equal(full.btn_size, list[1].h)
        end)

        it("fills the whole page of cells so a short last page keeps its size", function()
            ctx.items = item_names(3)

            local grid = sbz_ui.item_grid(ctx, full)

            assert.equal("Grid", grid.type)
            assert.equal(full.pagecols, grid.w)
            assert.equal(full.pagerows, grid.h)
        end)

        it("pads missing cells with blank spacers of the button size", function()
            ctx.items = item_names(2)

            local grid = sbz_ui.item_grid(ctx, full)
            local blank = grid.children_by_index(3)

            assert.equal("ItemImageButton", grid.children_by_index(2).type)
            assert.equal("Spacer", blank.type)
            assert.equal(full.btn_size, blank.min_w)
            assert.equal(full.btn_size, blank.min_h)
        end)

        it("shows the page that starts at ctx.index", function()
            local all = item_names(full.items_per_page + 5)
            ctx.items = all

            ctx.index = 1
            local first_page = names_of(sbz_ui.item_grid(ctx, full))
            ctx.index = full.items_per_page + 1
            local second_page = names_of(sbz_ui.item_grid(ctx, full))

            assert.equal(full.items_per_page, #first_page)
            assert.equal(all[1], first_page[1])
            assert.equal(all[full.items_per_page], first_page[#first_page])
            local per = full.items_per_page
            assert.same({ all[per + 1], all[per + 2], all[per + 3], all[per + 4], all[per + 5] }, second_page)
        end)

        it("pages by the lite style's smaller page size", function()
            local all = item_names(lite.items_per_page + 1)
            ctx.items = all
            ctx.index = 1

            local list = names_of(sbz_ui.item_grid(ctx, lite))

            assert.equal(lite.items_per_page, #list)
            assert.is_true(table.indexof(list, all[#all]) < 1)
        end)

        it("skips names that are no longer registered", function()
            local all = item_names(2)
            ctx.items = { all[1], "zz:vanished", all[2] }

            assert.same(all, names_of(sbz_ui.item_grid(ctx, full)))
        end)

        it("tooltips an item with its description and origin mod", function()
            core.register_node("zz:origin", { description = "Origin Item", mod_origin = "zzmod" })
            core.register_node("zz:plain", { description = "Plain Item" })
            ctx.items = { "zz:origin", "zz:plain" }

            local list = buttons(sbz_ui.item_grid(ctx, full))

            assert.equal(sbz_ui.get_item_description("zz:origin") .. " [zzmod]", list[1].tooltip)
            assert.equal(sbz_ui.get_item_description("zz:plain"), list[2].tooltip)
        end)

        it("sends a click to on_item_click with the item's name", function()
            ctx.items = item_names(2)
            local list = buttons(sbz_ui.item_grid(ctx, full))

            assert.is_true(W.click(list[2], player, ctx))

            assert.equal("recipe_page", ctx.page)
            assert.equal("zz:item002", ctx.item:get_name())
        end)

        it("clicks the item of its own button even when the list changes afterwards", function()
            ctx.items = item_names(2)
            local list = buttons(sbz_ui.item_grid(ctx, full))
            ctx.items = { "zz:item002", "zz:item001" }

            W.click(list[1], player, ctx)

            assert.equal("zz:item001", ctx.item:get_name())
        end)

        describe("with no items", function()
            before_each(function()
                ctx.items = {}
            end)

            it("keeps the blank grid and overlays a message", function()
                local tree = sbz_ui.item_grid(ctx, full)

                assert.equal("Stack", tree.type)
                assert.equal("Grid", tree[1].type)
                assert.equal(full.pagecols, tree[1].w)
                assert.equal("No matching items", tree[2].label)
                assert.equal("left", tree[2].align_h)
                assert.equal("top", tree[2].align_v)
            end)

            it("uses a shorter message in lite mode", function()
                local tree = sbz_ui.item_grid(ctx, lite)

                assert.equal("No matches.", tree[2].label)
            end)

            it("shows the message when the index is past the last item", function()
                ctx.items = item_names(3)
                ctx.index = 10

                assert.equal("Stack", sbz_ui.item_grid(ctx, full).type)
            end)

            it("shows the message when every listed item is unregistered", function()
                ctx.items = { "zz:gone1", "zz:gone2" }

                assert.equal("Stack", sbz_ui.item_grid(ctx, full).type)
            end)
        end)
    end)

    describe("status row", function()
        ---Page label and (when filtering) the filter label.
        local function labels(style)
            local row = sbz_ui.status_row(ctx, style)
            return row[1], row[2], row
        end

        before_each(function()
            ctx.items = item_names(full.items_per_page * 3 - 10) -- 3 full-mode pages
        end)

        it("shows the current page and the total", function()
            local page = labels(full)
            assert.equal("Page: 1 of 3", page.label)

            ctx.index = full.items_per_page + 1
            page = labels(full)
            assert.equal("Page: 2 of 3", page.label)

            ctx.index = full.items_per_page * 2 + 1
            page = labels(full)
            assert.equal("Page: 3 of 3", page.label)
        end)

        it("counts the page from any index inside it", function()
            ctx.index = full.items_per_page + 17

            local page = labels(full)

            assert.equal("Page: 2 of 3", page.label)
        end)

        it("uses the compact form in lite mode", function()
            local pages = math.ceil(#ctx.items / lite.items_per_page)

            local page = labels(lite)

            assert.equal("1/" .. pages, page.label)
        end)

        it("shows page 1 of 1 for an empty list", function()
            ctx.items = {}

            assert.equal("Page: 1 of 1", labels(full).label)
        end)

        it("totals an exact multiple of the page size without a spare page", function()
            ctx.items = item_names(full.items_per_page * 2)

            assert.equal("Page: 1 of 2", labels(full).label)
        end)

        it("has only the page label without a filter", function()
            local _, filter, row = labels(full)

            assert.is_nil(filter)
            assert.equal("HBox", row.type)
            assert.equal(1, #row)
        end)

        describe("with a filter", function()
            it("adds the filter on the right, taking the slack", function()
                ctx.filter = "iron"

                local _, filter = labels(full)

                assert.equal("Filter: iron", filter.label)
                assert.equal("right", filter.align_h)
                assert.is_true(filter.expand)
            end)

            it("drops the prefix in lite mode", function()
                ctx.filter = "iron"

                local _, filter = labels(lite)

                assert.equal("iron", filter.label)
            end)

            it("tooltips the full filter", function()
                ctx.filter = "iron"

                local _, filter = labels(full)

                assert.equal("Filter: iron", filter.tooltip)
            end)

            for _, style_name in ipairs { "full", "lite" } do
                it("shortens a long filter with an ellipsis in " .. style_name .. " mode", function()
                    local long = string.rep("x", 200)
                    ctx.filter = long

                    local _, filter = labels(style_name == "full" and full or lite)

                    assert.is_true(filter.label:sub(-3) == "...")
                    assert.is_true(#filter.label < #long)
                    assert.equal("Filter: " .. long, filter.tooltip) -- the tooltip keeps all of it
                end)
            end

            it("cuts a long multibyte filter between characters", function()
                -- An odd and an even number of leading bytes, so a byte cut cannot be right by luck
                for _, lead in ipairs { "", "a" } do
                    ctx.filter = lead .. string.rep("\195\169", 200) -- e-acute

                    local _, filter = labels(full)
                    local text = filter.label:sub(#"Filter: " + 1, -4)

                    assert.equal("...", filter.label:sub(-3))
                    assert.is_true(#text > 0)
                    assert.equal(lead .. string.rep("\195\169", (#text - #lead) / 2), text)
                end
            end)

            it("keeps a short filter whole", function()
                ctx.filter = "abc"

                local _, filter = labels(full)

                assert.is_nil(filter.label:find("...", 1, true))
            end)

            it("gives lite mode more room than the full prefix would leave", function()
                -- Same text, truncated: lite shows its own text, not "Filter: " first
                ctx.filter = string.rep("y", 200)

                local _, full_filter = labels(full)
                local _, lite_filter = labels(lite)

                assert.equal("Filter: ", full_filter.label:sub(1, 8))
                assert.equal("y", lite_filter.label:sub(1, 1))
            end)

            it("keeps the truncated text inside the width of the grid", function()
                ctx.filter = string.rep("w", 200)
                local width = sbz_ui.metrics.span(full.pagecols, full.btn_size, sbz_ui.metrics.btn_gap)

                local page, filter = labels(full)

                -- Flow's estimate of a label character is 0.21
                assert.is_true((#page.label + #filter.label) * 0.21 <= width + 0.01)
            end)
        end)
    end)

    describe("search controls", function()
        local applied

        ---@param style? table
        local function controls(style)
            return sbz_ui.search_controls(player, ctx, style or full)
        end

        local function searchbox(tree)
            return assert(first(tree, { type = "Field", name = "searchbox" }))
        end

        before_each(function()
            applied = {}
            sbz_ui.apply_filter = function(_, text)
                applied[#applied + 1] = text
            end
            ctx.items = item_names(full.items_per_page * 2 + 1) -- 3 full pages
        end)

        it("stacks the search row and the navigation row", function()
            local tree = controls()

            assert.equal("VBox", tree.type)
            assert.equal(sbz_ui.metrics.btn_gap, tree.spacing)
            assert.equal(2, #tree)
        end)

        it("adds the tab strip below them in lite mode, left aligned", function()
            local tree = controls(lite)

            assert.equal(3, #tree)
            assert.equal("left", tree[3].align_h)
            assert.is_not_nil(first(tree[3], { type = "ImageButton" }))
        end)

        describe("the search field", function()
            it("is named searchbox and submits on Enter", function()
                local field = searchbox(controls())

                assert.is_true(field.enter_after_edit)
                assert.equal(full.btn_size, field.h)
                assert.is_function(field.on_key_enter)
            end)

            it("applies the typed text on Enter and plays a click", function()
                ctx.form.searchbox = "iron"
                local before = #env.sounds

                local redraw = searchbox(controls()).on_key_enter(player, ctx)

                assert.is_true(redraw)
                assert.same({ "iron" }, applied)
                assert.equal(before + 1, #env.sounds)
            end)

            it("does nothing when the text equals the active filter", function()
                ctx.filter = "iron"
                ctx.form.searchbox = "iron"
                local before = #env.sounds

                assert.is_false(searchbox(controls()).on_key_enter(player, ctx))

                assert.same({}, applied)
                assert.equal(before, #env.sounds)
            end)

            it("treats an unused box as an empty search", function()
                ctx.filter = "iron"

                assert.is_true(searchbox(controls()).on_key_enter(player, ctx))
                assert.same({ "" }, applied)

                ctx.filter = ""
                applied = {}
                assert.is_false(searchbox(controls()).on_key_enter(player, ctx))
                assert.same({}, applied)
            end)
        end)

        describe("the search button", function()
            it("runs the same submit as Enter", function()
                ctx.form.searchbox = "copper"
                local button = by_tooltip(controls(), "Search")

                assert.equal("ui_search_icon.png", button.texture_name)
                assert.is_true(W.click(button, player, ctx))
                assert.same({ "copper" }, applied)
            end)

            it("does nothing when there is nothing new to search", function()
                ctx.form.searchbox = ""
                local before = #env.sounds

                assert.is_false(W.click(by_tooltip(controls(), "Search"), player, ctx))

                assert.same({}, applied)
                assert.equal(before, #env.sounds)
            end)
        end)

        describe("the reset button", function()
            local TIP = "Reset search and display everything"

            it("clears the filter and the search box", function()
                ctx.filter = "iron"
                ctx.form.searchbox = "iron"
                local before = #env.sounds

                local redraw = W.click(by_tooltip(controls(), TIP), player, ctx)

                assert.is_true(redraw)
                assert.same({ "" }, applied)
                assert.equal("", ctx.form.searchbox)
                assert.equal(before + 1, #env.sounds)
            end)

            it("does nothing when no filter is active", function()
                ctx.form.searchbox = "typed but not submitted"
                local before = #env.sounds

                assert.is_false(W.click(by_tooltip(controls(), TIP), player, ctx))

                assert.same({}, applied)
                assert.equal("typed but not submitted", ctx.form.searchbox)
                assert.equal(before, #env.sounds)
            end)
        end)

        describe("page navigation", function()
            local per = full.items_per_page

            ---Click a nav button of a freshly built row.
            local function nav(tooltip)
                return W.click(by_tooltip(controls(), tooltip), player, ctx)
            end

            it("goes forward and back one page at a time", function()
                assert.is_true(nav("Forward one page"))
                assert.equal(per + 1, ctx.index)

                assert.is_true(nav("Forward one page"))
                assert.equal(per * 2 + 1, ctx.index)

                assert.is_true(nav("Back one page"))
                assert.equal(per + 1, ctx.index)
            end)

            it("jumps to the first and last page", function()
                assert.is_true(nav("Last page"))
                assert.equal(per * 2 + 1, ctx.index)

                assert.is_true(nav("First page"))
                assert.equal(1, ctx.index)
            end)

            it("does nothing, silently, past either end", function()
                local before = #env.sounds

                assert.is_false(nav("Back one page"))
                assert.is_false(nav("First page"))
                assert.equal(1, ctx.index)

                ctx.index = per * 2 + 1
                assert.is_false(nav("Forward one page"))
                assert.is_false(nav("Last page"))
                assert.equal(per * 2 + 1, ctx.index)
                assert.equal(before, #env.sounds)
            end)

            it("reads the page when clicked, not when drawn", function()
                local tree = controls()
                ctx.index = per + 1 -- another click moved to page 2 after this drawing

                W.click(by_tooltip(tree, "Forward one page"), player, ctx)
                assert.equal(per * 2 + 1, ctx.index)

                ctx.items = item_names(3) -- the list shrank to one page
                ctx.index = 1
                assert.is_false(W.click(by_tooltip(tree, "Last page"), player, ctx))
                assert.equal(1, ctx.index)
            end)

            it("plays a click only when the page changes", function()
                local before = #env.sounds

                nav("Forward one page")

                assert.equal(before + 1, #env.sounds)
            end)

            it("works from an index in the middle of a page", function()
                ctx.index = per + 20 -- page 2

                nav("Back one page")

                assert.equal(1, ctx.index)
            end)

            it("stays on the only page when everything fits", function()
                ctx.items = item_names(3)

                assert.is_false(nav("Forward one page"))
                assert.is_false(nav("Last page"))
                assert.equal(1, ctx.index)
            end)

            it("uses the lite style's page size", function()
                local button = by_tooltip(controls(lite), "Forward one page")

                W.click(button, player, ctx)

                assert.equal(lite.items_per_page + 1, ctx.index)
            end)

            it("draws the navigation icons", function()
                local tree = controls()

                assert.equal(sbz_ui.icons.first, by_tooltip(tree, "First page").texture_name)
                assert.equal(sbz_ui.icons.prev, by_tooltip(tree, "Back one page").texture_name)
                assert.equal(sbz_ui.icons.next, by_tooltip(tree, "Forward one page").texture_name)
                assert.equal(sbz_ui.icons.last, by_tooltip(tree, "Last page").texture_name)
            end)
        end)

        describe("the sort buttons", function()
            local AZ, ID = "Sort by Name, A-Z", "Sort by Item ID (mod:item)"

            ---@param tooltip string
            local function dimmed(tooltip)
                local texture = by_tooltip(controls(), tooltip).texture_name
                return texture:find("^[hsl", 1, true) ~= nil
            end

            it("sit at the end of the navigation row, A-Z first", function()
                local nav_row = W.find_all(controls(), function(node)
                    return node.type == "HBox" and #node == 6
                end)[1]

                assert.equal(AZ, nav_row[5].tooltip)
                assert.equal(ID, nav_row[6].tooltip)
            end)

            it("highlight the active order and dim the other", function()
                ctx.sort_az = true
                assert.is_false(dimmed(AZ))
                assert.is_true(dimmed(ID))

                ctx.sort_az = false
                assert.is_true(dimmed(AZ))
                assert.is_false(dimmed(ID))
            end)

            it("treat an unset order as sort-by-id", function()
                ctx.sort_az = nil

                assert.is_true(dimmed(AZ))
                assert.is_false(dimmed(ID))
            end)

            it("use their own icons", function()
                local tree = controls()

                assert.equal("sbz_az_sort_icon.png", by_tooltip(tree, AZ).texture_name:match("^[^%^]+"))
                assert.equal("sbz_id_sort_icon.png", by_tooltip(tree, ID).texture_name:match("^[^%^]+"))
            end)

            it("switch the order, refilter with the current filter and click", function()
                ctx.sort_az = false
                ctx.filter = "iron"
                local before = #env.sounds

                local redraw = W.click(by_tooltip(controls(), AZ), player, ctx)

                assert.is_true(redraw)
                assert.is_true(ctx.sort_az)
                assert.same({ "iron" }, applied)
                assert.equal(before + 1, #env.sounds)

                W.click(by_tooltip(controls(), ID), player, ctx)
                assert.is_false(ctx.sort_az)
                assert.same({ "iron", "iron" }, applied)
            end)

            it("still redraw when the chosen order is already active", function()
                ctx.sort_az = true

                assert.is_true(W.click(by_tooltip(controls(), AZ), player, ctx))
                assert.is_true(ctx.sort_az)
            end)
        end)
    end)
end)
