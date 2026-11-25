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
        assert.equal("craftguide", ctx.page)
        assert.equal("zz:known", ctx.item:get_name())
        assert.is_true(inv:get_stack("main", 1):is_empty())
        assert.is_true(player:get_inventory():contains_item("main", "zz:known 3"))
    end)

    it("falls back to the craft page for an unlisted item", function()
        sbz_ui.get_context(player).page = "craftguide"

        drop("zz:hidden")

        assert.equal("craft", sbz_ui.get_context(player).page)
        assert.is_true(player:get_inventory():contains_item("main", "zz:hidden"))
    end)

    pending("TODO: lookup inventory is removed on leave")
    pending("TODO: refill slot only accepts items for creative players")
    pending("TODO: refill fills to stack max and repairs mechanical wear; on_refill overrides it")
end)
