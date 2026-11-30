-- Lookup slot: opens the crafting guide for the item dropped into it (docs/FEATURES.md).

describe("lookup slot", function()
    local env, player, inv

    before_each(function()
        env = sbz_env.load()
        core.register_craftitem("zz:known", { description = "Known" })
        core.register_craftitem("zz:hidden", { description = "Hidden", groups = { not_in_creative_inventory = 1 } })
        env.initialize()
        player = env.add_player("alice")
        env.join(player)
        inv = env.detached.alice_lookup_slot
    end)

    local function drop(itemstring)
        inv.callbacks.on_put(inv, "main", 1, ItemStack(itemstring), player)
    end

    it("opens the crafting guide on a listed item and hands the item back", function()
        drop("zz:known 3")

        local ctx = sbz_ui.get_context(player)
        assert.equal("recipe_page", ctx.page)
        assert.equal("zz:known", ctx.item:get_name())
        assert.is_true(inv:get_stack("main", 1):is_empty())
        assert.is_true(player:get_inventory():contains_item("main", "zz:known 3"))
    end)

    it("falls back to the craft page for an unlisted item", function()
        sbz_ui.get_context(player).page = "recipe_page"

        drop("zz:hidden")

        assert.equal("craft", sbz_ui.get_context(player).page)
        assert.is_true(player:get_inventory():contains_item("main", "zz:hidden"))
    end)

    it("resets the alternate recipe index and plays a click", function()
        sbz_ui.get_context(player).alternate_index = 3

        drop("zz:known")

        assert.equal(1, sbz_ui.get_context(player).alternate_index)
        assert.equal("foley_click_generic", env.sounds[1])
    end)

    it("does not open the guide for an unregistered item", function()
        sbz_ui.get_context(player).page = "recipe_page"

        drop("zz:missing")

        assert.equal("craft", sbz_ui.get_context(player).page)
    end)

    it("accepts every put and refuses every take", function()
        local stack = ItemStack("zz:known 4")

        assert.equal(4, inv.callbacks.allow_put(inv, "main", 1, stack, player))
        assert.equal(0, inv.callbacks.allow_take(inv, "main", 1, stack, player))
    end)

    it("is a single slot", function()
        assert.equal(1, inv:get_size("main"))
    end)

    it("removes both detached inventories on leave", function()
        assert.is_not_nil(env.detached.alice_lookup_slot)
        assert.is_not_nil(env.detached.alice_refill_slot)

        env.leave(player)

        assert.is_nil(env.detached.alice_lookup_slot)
        assert.is_nil(env.detached.alice_refill_slot)
    end)

    describe("refill slot", function()
        local refill

        before_each(function()
            refill = env.detached.alice_refill_slot
            core.register_craftitem("zz:bulk", { description = "Bulk", stack_max = 50 })
            core.register_tool("zz:pick", { description = "Pick" })
            core.register_tool("zz:charge", { description = "Charge", wear_represents = "charge" })
        end)

        local function put(itemstring)
            refill.callbacks.on_put(refill, "main", 1, ItemStack(itemstring), player)
            return refill:get_stack("main", 1)
        end

        it("takes nothing from a player who is not in creative mode", function()
            assert.equal(0, refill.callbacks.allow_put(refill, "main", 1, ItemStack("zz:bulk 5"), player))
        end)

        it("takes the whole stack from a creative player", function()
            env.creative_players.alice = true

            assert.equal(5, refill.callbacks.allow_put(refill, "main", 1, ItemStack("zz:bulk 5"), player))
        end)

        it("fills the stack to its maximum and plays a sound", function()
            local stack = put("zz:bulk 3")

            assert.equal(50, stack:get_count())
            assert.equal("electricity", env.sounds[1])
        end)

        it("repairs mechanical wear", function()
            assert.equal(0, put("zz:pick 1 30000"):get_wear())
        end)

        it("leaves wear alone when it stands for something else", function()
            assert.equal(30000, put("zz:charge 1 30000"):get_wear())
        end)

        it("lets an item's on_refill replace the default", function()
            core.registered_items["zz:bulk"].on_refill = function(stack)
                stack:set_count(7)
                return stack
            end

            assert.equal(7, put("zz:bulk 3"):get_count())
        end)

        it("is drawn as a list of this player's refill slot", function()
            local list = sbz_env.widgets.first(sbz_ui.build_refill_slot(player), { type = "List" })

            assert.equal("detached:alice_refill_slot", list.inventory_location)
            assert.equal("main", list.list_name)
        end)
    end)
end)
