-- Item browser: search and sorting (docs/FEATURES.md).

describe("item browser", function()
    local env, player, ctx

    ---Names the browser lists for a search, limited to this spec's `zz:` items.
    local function search(text)
        sbz_ui.apply_filter(player, text)
        return ctx.items
    end

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice")
        core.register_node("zz:apple", { description = "Apple" })
        core.register_node("zz:banana", { description = "Banana" })
        -- Description order (A-Z) differs from item id order
        core.register_node("zz:aaa", { description = "Zebra Block" })
        core.register_node("zz:zzz", { description = "Anvil Block" })
        env.initialize()
        ctx = sbz_ui.get_context(player)
    end)

    it("matches the search text against item names and descriptions", function()
        assert.same({ "zz:banana" }, search("nana")) -- description
        assert.equal("nana", ctx.filter)
        assert.same({ "zz:apple" }, search("zz:app")) -- item name
        assert.same({}, search("no such item"))
    end)

    it("sorts by item id, or by description in A-Z mode", function()
        ctx.sort_az = false
        assert.same({ "zz:aaa", "zz:zzz" }, search("block"))

        ctx.sort_az = true
        assert.same({ "zz:zzz", "zz:aaa" }, search("block"))
    end)

    pending("TODO: `group:a,b` search lists items in every named group")
    pending("TODO: `type:<craft type>` search lists producible items, crafting tools first")
    pending("TODO: ui_sort_browser / ui_sort_order weights come before alphabetical order")
    pending("TODO: sub_block items hidden with an empty search, shown when searching or in their own category")
    pending("TODO: hide_uncraftable_items hides recipe-less items, except for creative players")
    pending("TODO: items with an empty name are only listed in All Items")
    pending("TODO: ctx.category resets to `most` when the category is not visible to the player")
end)
