-- Craft-grid helper buttons (docs/FEATURES.md): pattern, rotate, clear, Craft All.

describe("craft grid helpers", function()
    local env, player, inv

    before_each(function()
        env = sbz_env.load()
        core.register_craftitem("zz:a", { description = "Zz a" })
        core.register_craftitem("zz:b", { description = "Zz b" })
        player = env.add_player("alice")
        inv = player:get_inventory()
    end)

    it("spreads one item type across a pattern", function()
        inv:set_stack("craft", 1, "zz:a 4")
        local pattern_id = 2 -- slots 1, 2, 4, 5
        assert.same({ 1, 2, 4, 5 }, sbz_ui.craft_actions.patterns[pattern_id].pattern)

        local err = sbz_ui.craft_actions.organize(player, pattern_id)

        assert.is_nil(err)
        for _, slot in ipairs { 1, 2, 4, 5 } do
            local stack = inv:get_stack("craft", slot)
            assert.equal("zz:a", stack:get_name())
            assert.equal(1, stack:get_count())
        end
        assert.is_true(inv:get_stack("craft", 3):is_empty())
    end)

    it("refuses to organize mixed items", function()
        inv:set_stack("craft", 1, "zz:a 2")
        inv:set_stack("craft", 2, "zz:b 2")

        local err = sbz_ui.craft_actions.organize(player, 2)

        assert.is_string(err)
        assert.equal("zz:a 2", inv:get_stack("craft", 1):to_string()) -- untouched
    end)

    it("clears the grid back into the main inventory", function()
        inv:set_stack("craft", 3, "zz:a 7")

        sbz_ui.craft_actions.clear(player)

        assert.is_true(inv:get_stack("craft", 3):is_empty())
        assert.is_true(inv:contains_item("main", "zz:a 7"))
    end)

    pending("TODO: rotate_clockwise turns the 3x3 grid 90 degrees")
    pending("TODO: organize reports empty grid, invalid pattern id and over-large counts")
    pending("TODO: clear keeps whatever does not fit in the main inventory")
    pending("TODO: craft_all repeats the recipe until inputs run out (needs fakelib; false without it)")
    pending("TODO: buttons are hidden by enable_craft_organize / rotate / clear / craft_all")
end)
