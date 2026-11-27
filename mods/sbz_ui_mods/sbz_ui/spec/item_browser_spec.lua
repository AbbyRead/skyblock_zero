-- Item browser: search and sorting (docs/FEATURES.md).

describe("item browser", function()
    local env, player, ctx

    ---@param list string[]
    ---@param name string
    ---@return boolean
    local function has(list, name)
        return table.indexof(list, name) > 0
    end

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

    it("matches case-insensitively", function()
        assert.same({ "zz:banana" }, search("BANANA"))
        assert.same({ "zz:apple" }, search("ZZ:APP"))
    end)

    it("ignores colour escapes in descriptions", function()
        env = sbz_env.load()
        player = env.add_player("alice")
        -- The escape sits inside the searched words
        core.register_node("zz:red", { description = "Re\27(c@#ff0000)d Thing" })
        env.initialize()
        ctx = sbz_ui.get_context(player)

        assert.same({ "zz:red" }, search("red thing"))
    end)

    it("lists everything for an empty search and resets the page index", function()
        ctx.index = 5

        local items = search("")

        assert.equal(1, ctx.index)
        assert.equal("", ctx.filter)
        for _, name in ipairs { "zz:aaa", "zz:apple", "zz:banana", "zz:zzz" } do
            assert.is_true(table.indexof(items, name) > 0, name)
        end
    end)

    it("set_filter searches all categories and fills the search box", function()
        ctx.category = "nodes"

        sbz_ui.set_filter(player, ctx, "nana")

        assert.equal("most", ctx.category)
        assert.equal("nana", ctx.form.searchbox)
        assert.same({ "zz:banana" }, ctx.items)
    end)

    it("does nothing for a missing player", function()
        assert.has_no.errors(function()
            sbz_ui.apply_filter(nil, "x")
        end)
    end)

    describe("with a fresh world", function()
        ---Start over: load, register with `register`, start up, and refresh the shared locals.
        ---@param register fun()
        ---@param popts? table
        local function start(register, popts)
            env = sbz_env.load()
            player = env.add_player("alice", popts)
            register()
            env.initialize()
            ctx = sbz_ui.get_context(player)
        end

        describe("group: search", function()
            before_each(function()
                start(function()
                    core.register_node("zz:g1", { description = "G one", groups = { zzx = 1, zzy = 2 } })
                    core.register_node("zz:g2", { description = "G two", groups = { zzx = 1 } })
                    core.register_node("zz:g3", { description = "G three", groups = { zzy = 1 } })
                    core.register_node("zz:g4", { description = "G four", groups = { zzx = 0 } })
                    core.register_node("zz:slab", { description = "Slab", groups = { sub_block = 1 } })
                end)
            end)

            it("lists the items in the named group", function()
                assert.same({ "zz:g1", "zz:g2" }, search("group:zzx"))
            end)

            it("requires every named group", function()
                assert.same({ "zz:g1" }, search("group:zzx,zzy"))
            end)

            it("ignores items whose group value is zero", function()
                assert.is_false(has(search("group:zzx"), "zz:g4"))
            end)

            it("lists nothing for a group no item has", function()
                assert.same({}, search("group:nosuchgroup"))
                assert.same({}, search("group:zzx,nosuchgroup"))
            end)

            it("reads the prefix case-insensitively", function()
                assert.same({ "zz:g1", "zz:g2" }, search("Group:zzx"))
            end)

            it("still lists a group that is hidden from an empty search", function()
                assert.same({ "zz:slab" }, search("group:sub_block"))
            end)
        end)

        describe("type: search", function()
            before_each(function()
                start(function()
                    core.register_craftitem("zz:flour", { description = "Flour" })
                    core.register_craftitem("zz:cake", { description = "Cake" })
                    core.register_craftitem("zz:bread", { description = "Bread" })
                    core.register_craftitem("zz:oven_b", { description = "Oven B" })
                    core.register_craftitem("zz:oven_a", { description = "Oven A" })
                    core.register_craftitem("zz:plain", { description = "Plain" })
                    sbz_ui.register_craft_type("zz_kiln", { description = "Kiln" })
                    sbz_ui.register_crafting_tool("zz_kiln", "zz:oven_b")
                    sbz_ui.register_crafting_tool("zz_kiln", "zz:oven_a")
                    sbz_ui.register_craft { type = "zz_kiln", output = "zz:cake", items = { "zz:flour" }, width = 1 }
                    sbz_ui.register_craft { type = "zz_kiln", output = "zz:bread", items = { "zz:flour" }, width = 1 }
                    core.register_craft { output = "zz:plain", recipe = { { "zz:flour" } } }
                end)
            end)

            it("lists the items the craft type produces, tools first", function()
                assert.same({ "zz:oven_a", "zz:oven_b", "zz:bread", "zz:cake" }, search("type:zz_kiln"))
            end)

            it("does not list items of other craft types or plain ingredients", function()
                local items = search("type:zz_kiln")

                assert.is_false(has(items, "zz:plain"))
                assert.is_false(has(items, "zz:flour"))
            end)

            it("lists a built-in craft type's products without any tools", function()
                assert.same({ "zz:plain" }, search("type:normal"))
            end)

            it("lists nothing for an unknown or empty craft type", function()
                assert.same({}, search("type:nosuchtype"))
                assert.same({}, search("type:"))
            end)

            it("sorts the products after the tools with the usual weights", function()
                start(function()
                    core.register_craftitem("zz:flour", { description = "Flour" })
                    core.register_craftitem("zz:cake", { description = "Cake", ui_sort_browser = -5 })
                    core.register_craftitem("zz:bread", { description = "Bread" })
                    core.register_craftitem("zz:oven", { description = "Oven", ui_sort_browser = 9 })
                    sbz_ui.register_craft_type("zz_kiln", { description = "Kiln" })
                    sbz_ui.register_crafting_tool("zz_kiln", "zz:oven")
                    sbz_ui.register_craft { type = "zz_kiln", output = "zz:cake", items = { "zz:flour" }, width = 1 }
                    sbz_ui.register_craft { type = "zz_kiln", output = "zz:bread", items = { "zz:flour" }, width = 1 }
                end)

                -- Tools stay first whatever their weight
                assert.same({ "zz:oven", "zz:cake", "zz:bread" }, search("type:zz_kiln"))
            end)

            it("lists fuel by what burns", function()
                start(function()
                    core.register_craftitem("zz:coal", { description = "Coal" })
                    core.register_craftitem("zz:rock", { description = "Rock" })
                    sbz_ui.register_craft { type = "fuel", items = { "zz:coal" }, output = {}, width = 1 }
                end)

                assert.same({ "zz:coal" }, search("type:fuel"))
            end)
        end)

        describe("sort weights", function()
            before_each(function()
                start(function()
                    core.register_node("zz:w_a", { description = "Alpha W" })
                    core.register_node("zz:w_b", { description = "Zulu W", ui_sort_browser = -1 })
                    core.register_node("zz:w_c", { description = "Charlie W", ui_sort_order = -2 })
                    core.register_node("zz:w_d", { description = "Delta W", ui_sort_order = -3, ui_sort_browser = 4 })
                    core.register_node("zz:w_e", { description = "Echo W", ui_sort_browser = -1 })
                end)
            end)

            it("puts lower weights first, then sorts by item id", function()
                ctx.sort_az = false
                -- c (-2), b and e (-1, by id), a (0), d (4: ui_sort_browser beats ui_sort_order)
                assert.same({ "zz:w_c", "zz:w_b", "zz:w_e", "zz:w_a", "zz:w_d" }, search("zz:w_"))
            end)

            it("puts lower weights first, then sorts by description in A-Z mode", function()
                ctx.sort_az = true

                assert.same({ "zz:w_c", "zz:w_e", "zz:w_b", "zz:w_a", "zz:w_d" }, search("zz:w_"))
            end)
        end)

        describe("hidden groups", function()
            before_each(function()
                start(function()
                    core.register_node("zz:block", { description = "Block" })
                    core.register_node("zz:slab", { description = "Slab", groups = { sub_block = 1 } })
                    core.register_node("zz:fern", { description = "Fern", groups = { zzplant = 1 } })
                end)
            end)

            it("hides sub_block items from an empty search", function()
                local items = search("")

                assert.is_true(has(items, "zz:block"))
                assert.is_false(has(items, "zz:slab"))
            end)

            it("shows them when searching", function()
                assert.same({ "zz:slab" }, search("slab"))
            end)

            it("shows them in their own category", function()
                ctx.category = "sub_blocks"
                assert.same({ "zz:slab" }, search(""))
            end)

            it("shows them in All Items", function()
                start(function()
                    core.register_node("zz:slab", { description = "Slab", groups = { sub_block = 1 } })
                end, { creative = true })
                ctx.category = "all"
                assert.is_true(has(search(""), "zz:slab"))
            end)

            it("hides whatever groups the player's setting names, trimming spaces", function()
                sbz_ui.set_setting(player, "hide_groups_ifempty", "zzplant, sub_block")

                local items = search("")

                assert.is_false(has(items, "zz:fern"))
                assert.is_false(has(items, "zz:slab"))
                assert.is_true(has(items, "zz:block"))
            end)

            it("only shows sub_blocks in their own category: other hidden groups have no home", function()
                sbz_ui.set_setting(player, "hide_groups_ifempty", "zzplant")
                ctx.category = "sub_blocks"

                assert.same({ "zz:slab" }, search(""))
                ctx.category = "most"
                assert.is_nil(table.indexof(search(""), "zz:fern") > 0 and 1 or nil)
            end)

            it("hides nothing with an empty setting", function()
                sbz_ui.set_setting(player, "hide_groups_ifempty", "")

                local items = search("zz:")

                assert.is_true(has(items, "zz:slab"))
                assert.is_true(has(items, "zz:fern"))
            end)
        end)

        describe("hide_uncraftable_items", function()
            local function register()
                core.register_craftitem("zz:raw", { description = "Raw" })
                core.register_craftitem("zz:made", { description = "Made" })
                core.register_craft { output = "zz:made", recipe = { { "zz:raw" } } }
            end

            it("lists everything by default", function()
                start(register)
                assert.same({ "zz:made", "zz:raw" }, search("zz:"))
            end)

            it("hides items with no recipe when on", function()
                start(register)
                sbz_ui.set_setting(player, "hide_uncraftable_items", true)

                assert.same({ "zz:made" }, search("zz:"))
            end)

            it("has no effect on creative players", function()
                start(register, { creative = true })
                sbz_ui.set_setting(player, "hide_uncraftable_items", true)

                assert.same({ "zz:made", "zz:raw" }, search("zz:"))
            end)

            it("applies to searches of every kind", function()
                start(function()
                    register()
                    core.register_craftitem("zz:rawgrp", { description = "Raw grp", groups = { zzg = 1 } })
                    core.register_craftitem("zz:madegrp", { description = "Made grp", groups = { zzg = 1 } })
                    core.register_craft { output = "zz:madegrp", recipe = { { "zz:raw" } } }
                end)
                sbz_ui.set_setting(player, "hide_uncraftable_items", true)

                assert.same({ "zz:madegrp" }, search("group:zzg"))
            end)
        end)

        describe("items without a name", function()
            before_each(function()
                start(function()
                    core.register_node("zz:shown", { description = "Shown" })
                    core.register_node("zz:nameless", { description = "" })
                    core.register_node("zz:info_only", { description = "\n(just an info line)" })
                    core.register_node("zz:hidden", {
                        description = "Hidden",
                        groups = { not_in_creative_inventory = 1 },
                    })
                end, { creative = true }) -- All Items is a creative-only category
            end)

            it("are not listed in Most Everything", function()
                assert.same({ "zz:shown" }, search("zz:"))
            end)

            it("are listed in All Items, along with items hidden from the creative inventory", function()
                ctx.category = "all"

                local items = search("zz:")

                assert.is_true(has(items, "zz:shown"))
                assert.is_true(has(items, "zz:hidden"))
                assert.is_true(has(items, "zz:nameless"))
                assert.is_true(has(items, "zz:info_only"))
            end)

            it("do not appear in other categories, even when added to one directly", function()
                sbz_ui.add_category_item("nodes", "zz:nameless")
                assert.is_true(has(sbz_ui.category_items_sorted.nodes, "zz:nameless")) -- precondition

                ctx.category = "nodes"
                local items = search("zz:")

                assert.is_true(has(items, "zz:shown"))
                assert.is_false(has(items, "zz:nameless"))
            end)

            it("sort by item id among the described ones in A-Z mode", function()
                ctx.category = "all"
                ctx.sort_az = true

                -- Named items by description; the others by item id
                assert.same({ "zz:hidden", "zz:shown", "zz:info_only", "zz:nameless" }, search("zz:"))
            end)
        end)

        describe("category visibility", function()
            before_each(function()
                start(function()
                    core.register_node("zz:plain", { description = "Plain" })
                    core.register_node("zz:cheat", { description = "Cheat", groups = { creative = 1 } })
                end)
            end)

            it("resets to most when the player cannot see the category", function()
                ctx.category = "creative_only"

                search("")

                assert.equal("most", ctx.category)
            end)

            it("resets an unknown category too", function()
                ctx.category = "no_such_category"

                search("")

                assert.equal("most", ctx.category)
            end)

            it("keeps a category the player can see", function()
                ctx.category = "nodes"

                search("")

                assert.equal("nodes", ctx.category)
            end)

            it("keeps creative_only for a creative player", function()
                start(function()
                    core.register_node("zz:cheat", { description = "Cheat", groups = { creative = 1 } })
                end, { creative = true })
                ctx.category = "creative_only"

                search("")

                assert.equal("creative_only", ctx.category)
            end)
        end)
    end)
end)
