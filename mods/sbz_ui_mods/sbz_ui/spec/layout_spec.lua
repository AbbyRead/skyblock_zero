-- Window layout shared by the inventory and the Player Settings window (ui/layout.lua).

describe("layout", function()
    before_each(function()
        sbz_env.load()
    end)

    describe("get_layout_style", function()
        it("returns the full style by default and the lite style on request", function()
            assert.is_false(sbz_ui.get_layout_style(false).is_lite_mode)
            assert.is_true(sbz_ui.get_layout_style(true).is_lite_mode)
            assert.equal(sbz_ui.get_layout_style(true), sbz_ui.get_layout_style(true))
        end)

        it("pages a style's grid by columns times rows", function()
            for _, lite in ipairs { false, true } do
                local style = sbz_ui.get_layout_style(lite)
                assert.equal(style.pagecols * style.pagerows, style.items_per_page)
            end
        end)

        it("fits the tab buttons of the lite style on two rows of the nav width", function()
            local lite = sbz_ui.get_layout_style(true)

            assert.equal(6, lite.pagecols)
            assert.equal(lite.pagecols, lite.tab_cols)
            assert.equal(2, lite.tab_rows)
        end)
    end)

    describe("window_min_size", function()
        it("is positive for both styles", function()
            for _, lite in ipairs { false, true } do
                local size = sbz_ui.window_min_size(sbz_ui.get_layout_style(lite))
                assert.is_true(size.w > 0)
                assert.is_true(size.h > 0)
            end
        end)

        it("makes the full window wider than the lite window", function()
            local full = sbz_ui.window_min_size(sbz_ui.get_layout_style(false))
            local lite = sbz_ui.window_min_size(sbz_ui.get_layout_style(true))

            assert.is_true(full.w > lite.w)
        end)

        it("grows with the item grid", function()
            local style = sbz_ui.get_layout_style(false)
            local taller = {}
            for k, v in pairs(style) do
                taller[k] = v
            end
            taller.pagerows = style.pagerows + 1

            assert.is_true(sbz_ui.window_min_size(taller).h > sbz_ui.window_min_size(style).h)
        end)
    end)
end)
