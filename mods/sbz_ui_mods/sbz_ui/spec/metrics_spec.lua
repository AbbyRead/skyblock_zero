-- Layout constants and shared textures (shared/metrics.lua, shared/craft_constants.lua).

describe("metrics", function()
    local metrics, icons

    before_each(function()
        sbz_env.load()
        metrics, icons = sbz_ui.metrics, sbz_ui.icons
    end)

    describe("span", function()
        it("adds one size per item and a gap between neighbours", function()
            assert.is_near(0.75 * 3 + 0.1 * 2, metrics.span(3, 0.75, 0.1), 1e-9)
            assert.equal(0.75, metrics.span(1, 0.75, 0.1))
        end)

        it("measures list slots", function()
            assert.equal(metrics.span(4, 1, metrics.slot_gap), metrics.slots_span(4))
        end)
    end)

    it("makes the page column as wide as the main inventory", function()
        assert.equal(metrics.slots_span(metrics.inv_cols), metrics.page_w)
    end)

    it("defines the slot size as a slot plus its gap", function()
        assert.equal(1 + metrics.slot_gap, metrics.slot_size)
    end)

    describe("icons", function()
        it("mirrors the direction icons for previous and first", function()
            assert.equal(icons.next .. "^[transformFX", icons.prev)
            assert.equal(icons.last .. "^[transformFX", icons.first)
        end)

        it("dims a texture only when asked", function()
            assert.equal("a.png", icons.dimmed("a.png", false))
            assert.equal("a.png" .. icons.dim_modifier, icons.dimmed("a.png", true))
        end)
    end)

    describe("craft constants", function()
        it("describes a square 3x3 craft grid", function()
            assert.equal(3, sbz_ui.CRAFT_GRID_WIDTH)
            assert.equal(3, sbz_ui.CRAFT_GRID_HEIGHT)
        end)

        it("uses -1 for 'as many as possible'", function()
            assert.equal(-1, sbz_ui.MATCH_ALL_AMOUNT)
        end)

        it("reads the default stack max from the settings, with a fallback", function()
            assert.equal(256, sbz_ui.DEFAULT_STACK_MAX)

            sbz_env.load { settings = { default_stack_max = 99 } }

            assert.equal(99, sbz_ui.DEFAULT_STACK_MAX)
        end)
    end)
end)
