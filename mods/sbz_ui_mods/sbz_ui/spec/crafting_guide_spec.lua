-- Copying a guide recipe into the craft grid (docs/FEATURES.md "Crafting guide").

describe("crafting guide: copy recipe to grid", function()
    local env, player

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice")
        for _, name in ipairs { "a", "b", "c", "out" } do
            core.register_craftitem("zz:" .. name, { description = "Zz " .. name })
        end
    end)

    ---The guide's recipe for `zz:out`, after startup.
    local function out_recipe()
        env.initialize()
        return sbz_ui.get_recipe_list("zz:out")[1]
    end

    it("maps a shaped recipe onto positions of the 3x3 grid", function()
        core.register_craft { output = "zz:out", recipe = { { "zz:a", "zz:b" }, { "zz:c" } } }

        local positions = sbz_ui.count_craft_positions(out_recipe())

        assert.same({ [1] = true }, positions["zz:a"])
        assert.same({ [2] = true }, positions["zz:b"])
        assert.same({ [4] = true }, positions["zz:c"])
    end)

    it("moves matching items from the inventory into the grid", function()
        core.register_craft { output = "zz:out", recipe = { { "zz:a", "zz:b" } } }
        local recipe = out_recipe()
        local inv = player:get_inventory()
        inv:add_item("main", "zz:a 5")
        inv:add_item("main", "zz:b 5")

        sbz_ui.craftguide_match_craft(player, "main", "craft", recipe, 1)

        assert.equal("zz:a", inv:get_stack("craft", 1):get_name())
        assert.equal("zz:b", inv:get_stack("craft", 2):get_name())
        assert.equal(1, inv:get_stack("craft", 1):get_count())
        assert.is_true(inv:contains_item("main", "zz:a 4"))
    end)

    pending("TODO: amount = MATCH_ALL_AMOUNT moves as many sets as the inventory allows")
    pending("TODO: nothing moves when an ingredient is missing")
    pending("TODO: group: ingredients use whichever matching item the player holds most of")
    pending("TODO: items already in the grid return to the inventory, or are dropped when full")
    pending("TODO: guide page shows recipe/usage alternates and the 'Main recipe' tooltip for canonical ones")
    pending("TODO: give buttons only show when enable_craftguide_give is on and the player can give")
end)
