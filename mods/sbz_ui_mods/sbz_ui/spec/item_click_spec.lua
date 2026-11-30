-- Clicking an item in the browser grid or the craft guide (inventory/item_click.lua).

describe("item click", function()
    local env, player, ctx

    ---Total count of `name` in the player's main list.
    local function held(name)
        local total = 0
        for _, stack in ipairs(player:get_inventory():get_list("main")) do
            if stack:get_name() == name then total = total + stack:get_count() end
        end
        return total
    end

    ---@param popts? table
    local function start(popts)
        env = sbz_env.load()
        player = env.add_player("alice", popts)
        core.register_node("zz:stone", { description = "Zz stone" })
        core.register_tool("zz:pick", { description = "Zz pick", stack_max = 1 })
        core.registered_aliases["zz:rock"] = "zz:stone"
        env.initialize()
        ctx = sbz_ui.get_context(player)
    end

    before_each(function()
        start()
    end)

    describe("a group name", function()
        it("filters the browser across all categories and redraws", function()
            ctx.category = "nodes"
            local before = #env.sounds

            local redraw = sbz_ui.on_item_click(player, ctx, "group:zzgroup")

            assert.is_true(redraw)
            assert.equal("most", ctx.category)
            assert.equal("group:zzgroup", ctx.filter)
            assert.equal("group:zzgroup", ctx.form.searchbox)
            assert.equal(before + 1, #env.sounds)
        end)

        it("does not open the craft guide", function()
            sbz_ui.on_item_click(player, ctx, "group:zzgroup")

            assert.not_equal("recipe_page", ctx.page)
            assert.is_nil(ctx.item)
        end)
    end)

    describe("a forged or stale name", function()
        for label, name in pairs {
            ["an empty string"] = "",
            ["an unregistered item"] = "zz:nothing",
            ["a name with no mod prefix"] = "stone",
        } do
            it("is ignored for " .. label, function()
                local before = #env.sounds
                local page = ctx.page

                assert.is_false(sbz_ui.on_item_click(player, ctx, name))

                assert.equal(before, #env.sounds)
                assert.equal(page, ctx.page)
                assert.is_nil(ctx.item)
                assert.equal(0, held(name))
            end)
        end

        it("is ignored for the engine's empty-name item", function()
            -- Luanti registers the empty item name; the mock does not
            core.registered_items[""] = { name = "", type = "none", groups = {} }
            local before = #env.sounds

            assert.is_false(sbz_ui.on_item_click(player, ctx, ""))

            assert.equal(before, #env.sounds)
            assert.is_nil(ctx.item)
        end)

        it("is ignored in creative mode too", function()
            start { creative = true }

            assert.is_false(sbz_ui.on_item_click(player, ctx, "zz:nothing"))

            for _, stack in ipairs(player:get_inventory():get_list("main")) do
                assert.is_true(stack:is_empty())
            end
        end)
    end)

    describe("without creative mode", function()
        it("opens the craft guide on the clicked item", function()
            local before = #env.sounds

            assert.is_true(sbz_ui.on_item_click(player, ctx, "zz:stone"))

            assert.equal("recipe_page", ctx.page)
            assert.equal("zz:stone", ctx.item:get_name())
            assert.equal(before + 1, #env.sounds)
            assert.equal("foley_click_generic", env.sounds[before + 1])
        end)

        it("restarts at the first alternate recipe", function()
            ctx.alternate_index = 4

            sbz_ui.on_item_click(player, ctx, "zz:stone")

            assert.equal(1, ctx.alternate_index)
        end)

        it("accepts an alias and selects the real item", function()
            assert.is_true(sbz_ui.on_item_click(player, ctx, "zz:rock"))

            assert.equal("zz:stone", ctx.item:get_name())
            assert.equal("recipe_page", ctx.page)
        end)

        it("does not give the item", function()
            sbz_ui.on_item_click(player, ctx, "zz:stone")

            assert.equal(0, held("zz:stone"))
        end)

        it("clears a stale notice through the page change", function()
            ctx.notice = "stale"

            sbz_ui.on_item_click(player, ctx, "zz:stone")

            assert.is_nil(ctx.notice)
        end)
    end)

    describe("with creative mode", function()
        before_each(function()
            start { creative = true }
        end)

        it("gives a full stack and stays on the page", function()
            local page = ctx.page

            assert.is_true(sbz_ui.on_item_click(player, ctx, "zz:stone"))

            assert.equal(99, held("zz:stone"))
            assert.equal(page, ctx.page)
            assert.is_nil(ctx.item)
        end)

        it("sizes the stack by the item's stack_max", function()
            sbz_ui.on_item_click(player, ctx, "zz:pick")

            assert.equal(1, held("zz:pick"))
        end)

        it("gives the real item when an alias is clicked", function()
            assert.is_true(sbz_ui.on_item_click(player, ctx, "zz:rock"))

            assert.is_true(held("zz:stone") > 0)
        end)

        it("plays a click", function()
            local before = #env.sounds

            sbz_ui.on_item_click(player, ctx, "zz:stone")

            assert.equal(before + 1, #env.sounds)
        end)

        it("gives nothing when the inventory has no room, but still reports a click", function()
            local inv = player:get_inventory()
            for i = 1, inv:get_size("main") do
                inv:set_stack("main", i, ItemStack("zz:pick"))
            end

            assert.is_true(sbz_ui.on_item_click(player, ctx, "zz:stone"))

            assert.equal(0, held("zz:stone"))
        end)

        it("gives nothing when the whole stack would fit only in part", function()
            local inv = player:get_inventory()
            local size = inv:get_size("main")
            for i = 1, size - 1 do
                inv:set_stack("main", i, ItemStack("zz:pick"))
            end
            inv:set_stack("main", size, ItemStack("zz:stone 50")) -- room for 49 more

            sbz_ui.on_item_click(player, ctx, "zz:stone")

            assert.equal(50, held("zz:stone"))
        end)

        it("selects instead of giving while the craft guide is open", function()
            ctx.page = "recipe_page"

            assert.is_true(sbz_ui.on_item_click(player, ctx, "zz:stone"))

            assert.equal("zz:stone", ctx.item:get_name())
            assert.equal(0, held("zz:stone"))
        end)
    end)

    describe("in the craft guide", function()
        before_each(function()
            ctx.page = "recipe_page"
            ctx.item = ItemStack("zz:stone")
        end)

        it("flips between recipes and usages when the selected item is clicked again", function()
            sbz_ui.on_item_click(player, ctx, "zz:stone")
            assert.equal("usage", ctx.craft_direction)

            sbz_ui.on_item_click(player, ctx, "zz:stone")
            assert.equal("recipe", ctx.craft_direction)
        end)

        it("keeps the direction when another item is clicked", function()
            sbz_ui.on_item_click(player, ctx, "zz:pick")

            assert.equal("recipe", ctx.craft_direction)
            assert.equal("zz:pick", ctx.item:get_name())
        end)

        it("flips like the real name when the selected item is clicked by alias", function()
            sbz_ui.on_item_click(player, ctx, "zz:rock")
            assert.equal("usage", ctx.craft_direction)

            sbz_ui.on_item_click(player, ctx, "zz:rock")
            assert.equal("recipe", ctx.craft_direction)
        end)

        it("does not flip for an alias of another item", function()
            ctx.item = ItemStack("zz:pick")

            sbz_ui.on_item_click(player, ctx, "zz:rock")

            assert.equal("recipe", ctx.craft_direction)
            assert.equal("zz:stone", ctx.item:get_name())
        end)

        it("does not flip when nothing is selected", function()
            ctx.item = nil

            sbz_ui.on_item_click(player, ctx, "zz:stone")

            assert.equal("recipe", ctx.craft_direction)
            assert.equal("zz:stone", ctx.item:get_name())
        end)

        it("resets the alternate recipe even when flipping", function()
            ctx.alternate_index = 3

            sbz_ui.on_item_click(player, ctx, "zz:stone")

            assert.equal(1, ctx.alternate_index)
        end)

        it("does not flip the direction on other pages", function()
            ctx.page = "craft"

            sbz_ui.on_item_click(player, ctx, "zz:stone")

            assert.equal("recipe", ctx.craft_direction)
        end)
    end)
end)
