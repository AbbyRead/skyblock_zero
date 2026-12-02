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

    it("reports how many sets were moved", function()
        core.register_craft { output = "zz:out", recipe = { { "zz:a", "zz:b" } } }
        local recipe = out_recipe()
        local inv = player:get_inventory()

        assert.equal(0, sbz_ui.craftguide_match_craft(player, "main", "craft", recipe, 1))

        inv:add_item("main", "zz:a 7")
        inv:add_item("main", "zz:b 3")
        assert.equal(1, sbz_ui.craftguide_match_craft(player, "main", "craft", recipe, 1))
        assert.equal(3, sbz_ui.craftguide_match_craft(player, "main", "craft", recipe, 10))
    end)

    describe("matching", function()
        local inv

        before_each(function()
            inv = player:get_inventory()
        end)

        ---Total of `name` across the main list and the grid.
        local function total(name)
            local sum = 0
            for _, list in ipairs { "main", "craft" } do
                for _, stack in ipairs(inv:get_list(list)) do
                    if stack:get_name() == name then sum = sum + stack:get_count() end
                end
            end
            return sum
        end

        it("moves as many sets as the inventory allows with MATCH_ALL_AMOUNT", function()
            core.register_craft { output = "zz:out", recipe = { { "zz:a", "zz:b" } } }
            local recipe = out_recipe()
            inv:add_item("main", "zz:a 7")
            inv:add_item("main", "zz:b 3") -- the scarcer ingredient limits the sets

            sbz_ui.craftguide_match_craft(player, "main", "craft", recipe, sbz_ui.MATCH_ALL_AMOUNT)

            assert.equal("zz:a 3", inv:get_stack("craft", 1):to_string())
            assert.equal("zz:b 3", inv:get_stack("craft", 2):to_string())
            assert.is_true(inv:contains_item("main", "zz:a 4"))
        end)

        it("limits a requested amount to what the inventory can supply", function()
            core.register_craft { output = "zz:out", recipe = { { "zz:a", "zz:b" } } }
            local recipe = out_recipe()
            inv:add_item("main", "zz:a 5")
            inv:add_item("main", "zz:b 2")

            sbz_ui.craftguide_match_craft(player, "main", "craft", recipe, 10)

            assert.equal("zz:a 2", inv:get_stack("craft", 1):to_string())
        end)

        it("moves exactly the requested amount when there is more", function()
            core.register_craft { output = "zz:out", recipe = { { "zz:a", "zz:b" } } }
            local recipe = out_recipe()
            inv:add_item("main", "zz:a 9")
            inv:add_item("main", "zz:b 9")

            sbz_ui.craftguide_match_craft(player, "main", "craft", recipe, 4)

            assert.equal("zz:a 4", inv:get_stack("craft", 1):to_string())
            assert.equal("zz:b 4", inv:get_stack("craft", 2):to_string())
        end)

        it("splits an ingredient that fills several positions", function()
            core.register_craft { output = "zz:out", recipe = { { "zz:a", "zz:a" } } }
            local recipe = out_recipe()
            inv:add_item("main", "zz:a 6")

            sbz_ui.craftguide_match_craft(player, "main", "craft", recipe, sbz_ui.MATCH_ALL_AMOUNT)

            assert.equal("zz:a 3", inv:get_stack("craft", 1):to_string())
            assert.equal("zz:a 3", inv:get_stack("craft", 2):to_string())
        end)

        it("moves nothing when an ingredient is missing", function()
            core.register_craft { output = "zz:out", recipe = { { "zz:a", "zz:b" } } }
            local recipe = out_recipe()
            inv:add_item("main", "zz:a 5")

            sbz_ui.craftguide_match_craft(player, "main", "craft", recipe, 1)

            assert.is_true(inv:get_stack("craft", 1):is_empty())
            assert.equal(5, total("zz:a"))
            assert.is_true(inv:contains_item("main", "zz:a 5"))
        end)

        it("moves nothing for an empty inventory", function()
            core.register_craft { output = "zz:out", recipe = { { "zz:a" } } }
            local recipe = out_recipe()

            assert.has_no.errors(function()
                sbz_ui.craftguide_match_craft(player, "main", "craft", recipe, 1)
            end)
            assert.is_true(inv:get_stack("craft", 1):is_empty())
        end)

        it("counts items already in the grid as available", function()
            core.register_craft { output = "zz:out", recipe = { { "zz:a", "zz:b" } } }
            local recipe = out_recipe()
            inv:set_stack("craft", 1, "zz:a 2")
            inv:add_item("main", "zz:b 2")

            sbz_ui.craftguide_match_craft(player, "main", "craft", recipe, 2)

            assert.equal("zz:a 2", inv:get_stack("craft", 1):to_string())
            assert.equal("zz:b 2", inv:get_stack("craft", 2):to_string())
        end)

        it("caps a position at the item's stack maximum", function()
            core.register_craftitem("zz:tool", { description = "Zz tool", stack_max = 1 })
            core.register_craft { output = "zz:out", recipe = { { "zz:tool" } } }
            local recipe = out_recipe()
            inv:set_stack("main", 1, "zz:tool")
            inv:set_stack("main", 2, "zz:tool")

            sbz_ui.craftguide_match_craft(player, "main", "craft", recipe, 5)

            assert.equal("zz:tool", inv:get_stack("craft", 1):to_string())
            assert.equal(2, total("zz:tool"))
        end)

        describe("group ingredients", function()
            before_each(function()
                core.register_craftitem("zz:g1", { description = "Zz g1", groups = { zzgroup = 1 } })
                core.register_craftitem("zz:g2", { description = "Zz g2", groups = { zzgroup = 1 } })
                core.register_craft { output = "zz:out", recipe = { { "group:zzgroup", "zz:b" } } }
            end)

            it("uses whichever matching item the player holds most of", function()
                local recipe = out_recipe()
                inv:add_item("main", "zz:g1 2")
                inv:add_item("main", "zz:g2 6")
                inv:add_item("main", "zz:b 1")

                sbz_ui.craftguide_match_craft(player, "main", "craft", recipe, 1)

                assert.equal("zz:g2", inv:get_stack("craft", 1):get_name())
                assert.is_true(inv:contains_item("main", "zz:g1 2"))
            end)

            it("accepts an item outside the most-held one when it is the only one held", function()
                local recipe = out_recipe()
                inv:add_item("main", "zz:g1 2")
                inv:add_item("main", "zz:b 1")

                sbz_ui.craftguide_match_craft(player, "main", "craft", recipe, 1)

                assert.equal("zz:g1", inv:get_stack("craft", 1):get_name())
            end)

            it("moves nothing when no group member is held", function()
                local recipe = out_recipe()
                inv:add_item("main", "zz:b 5")

                sbz_ui.craftguide_match_craft(player, "main", "craft", recipe, 1)

                assert.is_true(inv:get_stack("craft", 1):is_empty())
                assert.is_true(inv:get_stack("craft", 2):is_empty())
            end)
        end)

        describe("items already in the grid", function()
            it("return to the inventory", function()
                core.register_craftitem("zz:junk", { description = "Zz junk" })
                core.register_craft { output = "zz:out", recipe = { { "zz:a", "zz:b" } } }
                local recipe = out_recipe()
                inv:set_stack("craft", 1, "zz:junk 3") -- in the way of the recipe
                inv:set_stack("craft", 9, "zz:junk 4") -- elsewhere in the grid
                inv:add_item("main", "zz:a 1")
                inv:add_item("main", "zz:b 1")

                sbz_ui.craftguide_match_craft(player, "main", "craft", recipe, 1)

                assert.equal("zz:a", inv:get_stack("craft", 1):get_name())
                assert.equal("zz:b", inv:get_stack("craft", 2):get_name())
                assert.is_true(inv:get_stack("craft", 9):is_empty())
                assert.is_true(inv:contains_item("main", "zz:junk 7"))
            end)

            it("are never lost when the inventory is full", function()
                core.register_craftitem("zz:junk", { description = "Zz junk" })
                core.register_craftitem("zz:fill", { description = "Zz fill" })
                core.register_craft { output = "zz:out", recipe = { { "zz:a", "zz:b" } } }
                local recipe = out_recipe()
                local full = ItemStack("zz:fill"):get_stack_max()
                for slot = 1, inv:get_size("main") do
                    inv:set_stack("main", slot, "zz:fill " .. full)
                end
                inv:set_stack("main", 1, "zz:a 5")
                inv:set_stack("main", 2, "zz:b 5")
                inv:set_stack("craft", 1, "zz:junk 3")
                local junk_before = total("zz:junk")

                sbz_ui.craftguide_match_craft(player, "main", "craft", recipe, 1)

                assert.equal(junk_before, total("zz:junk"))
                assert.equal(10, total("zz:a") + total("zz:b"))
                assert.equal(0, #env.drops)
            end)
        end)
    end)

    describe("guide page", function()
        ---Widget tree of the guide page showing `item`.
        local function show(item, direction, alternate)
            local ctx = sbz_ui.get_context(player)
            ctx.page = "recipe_page"
            ctx.item = item and ItemStack(item) or nil
            ctx.craft_direction = direction or "recipe"
            ctx.alternate_index = alternate or 1
            sbz_ui.form:show(player, ctx)
            return sbz_ui.form.shown.alice, ctx
        end

        local function position_label(tree)
            return sbz_env.widgets.first(tree, {
                type = "Label",
                label = function(v)
                    return type(v) == "string" and v:match("^%d+/%d+$") ~= nil
                end,
            })
        end

        it("shows only the title when no item is selected", function()
            env.initialize()
            local tree = show(nil)

            assert.is_true(sbz_env.widgets.has_label(tree, "Crafting Guide"))
            assert.is_nil(position_label(tree))
        end)

        it("shows 'No recipes' and 'No usages' for an item without any", function()
            env.initialize()

            assert.is_true(sbz_env.widgets.has_label(show("zz:a", "recipe"), "No recipes"))
            assert.is_true(sbz_env.widgets.has_label(show("zz:a", "usage"), "No usages"))
        end)

        it("shows the item's id and origin in the description", function()
            env.initialize()
            local tree = show("zz:a")
            local area = sbz_env.widgets.first(tree, { type = "Textarea" })

            assert.is_truthy(area.default:find("ID: zz:a", 1, true))
        end)

        it("shows the recipe position and a tooltip with the alternate count", function()
            core.register_craft { output = "zz:out", recipe = { { "zz:a" } } }
            core.register_craft { output = "zz:out", recipe = { { "zz:b" } } }
            core.register_craft { output = "zz:out", type = "shapeless", recipe = { "zz:c", "zz:c" } }
            env.initialize()

            local label = position_label(show("zz:out", "recipe", 2))

            assert.equal("2/3", label.label)
            assert.equal("Recipe 2 of 3", label.tooltip)
        end)

        it("words the usage tooltip as a usage", function()
            core.register_craft { output = "zz:out", recipe = { { "zz:a" } } }
            core.register_craft { output = "zz:c", recipe = { { "zz:a" } } }
            env.initialize()

            local label = position_label(show("zz:a", "usage", 1))

            assert.equal("1/2", label.label)
            assert.equal("Usage 1 of 2", label.tooltip)
        end)

        it("treats a stale alternate index as the first", function()
            core.register_craft { output = "zz:out", recipe = { { "zz:a" } } }
            env.initialize()

            local tree = show("zz:out", "recipe", 7)

            assert.equal("1/1", position_label(tree).label)
            -- The first recipe is drawn, not the "no recipes" fallback
            assert.is_false(sbz_env.widgets.has_label(tree, "No recipes"))
            assert.is_table(sbz_env.widgets.first(tree, { type = "ItemImageButton", item_name = "zz:a" }))
        end)

        it("hides the alternate controls when there is only one", function()
            core.register_craft { output = "zz:out", recipe = { { "zz:a" } } }
            env.initialize()

            local tree = show("zz:out")
            local row = sbz_env.widgets.find(tree, function(node)
                return node.type == "HBox" and node.visible ~= nil
            end)

            assert.is_false(row.visible)
        end)

        it("shows the alternate controls when there are several", function()
            core.register_craft { output = "zz:out", recipe = { { "zz:a" } } }
            core.register_craft { output = "zz:out", recipe = { { "zz:b" } } }
            env.initialize()

            local tree = show("zz:out")
            local row = sbz_env.widgets.find(tree, function(node)
                return node.type == "HBox" and node.visible ~= nil
            end)

            assert.is_true(row.visible)
        end)

        describe("alternate navigation", function()
            local tree, ctx

            ---The navigation button with this tooltip.
            local function nav(tooltip)
                return sbz_env.widgets.first(tree, { type = "ImageButton", tooltip = tooltip })
            end

            before_each(function()
                for _, name in ipairs { "a", "b", "c" } do
                    core.register_craft { output = "zz:out", recipe = { { "zz:" .. name } } }
                end
                env.initialize()
            end)

            it("steps forward and back without wrapping", function()
                tree, ctx = show("zz:out", "recipe", 1)

                assert.is_true(sbz_env.widgets.click(nav("Show next recipe"), player, ctx))
                assert.equal(2, ctx.alternate_index)

                tree, ctx = show("zz:out", "recipe", 2)
                assert.is_true(sbz_env.widgets.click(nav("Show previous recipe"), player, ctx))
                assert.equal(1, ctx.alternate_index)

                tree, ctx = show("zz:out", "recipe", 1)
                assert.is_false(sbz_env.widgets.click(nav("Show previous recipe"), player, ctx))
                assert.equal(1, ctx.alternate_index)

                tree, ctx = show("zz:out", "recipe", 3)
                assert.is_false(sbz_env.widgets.click(nav("Show next recipe"), player, ctx))
                assert.equal(3, ctx.alternate_index)
            end)

            it("jumps to the first and last alternate", function()
                tree, ctx = show("zz:out", "recipe", 2)
                assert.is_true(sbz_env.widgets.click(nav("Show last recipe"), player, ctx))
                assert.equal(3, ctx.alternate_index)

                tree, ctx = show("zz:out", "recipe", 3)
                assert.is_true(sbz_env.widgets.click(nav("Show first recipe"), player, ctx))
                assert.equal(1, ctx.alternate_index)
            end)

            it("plays a click only when the index changed", function()
                tree, ctx = show("zz:out", "recipe", 1)
                local before = #env.sounds

                sbz_env.widgets.click(nav("Show previous recipe"), player, ctx)
                assert.equal(before, #env.sounds)

                sbz_env.widgets.click(nav("Show next recipe"), player, ctx)
                assert.equal(before + 1, #env.sounds)
            end)

            it("uses usage wording in the usage direction", function()
                core.register_craft { output = "zz:b", recipe = { { "zz:a" } } }
                env.initialize()
                tree, ctx = show("zz:a", "usage", 1)

                assert.is_table(nav("Show next usage"))
                assert.is_nil(nav("Show next recipe"))
            end)
        end)

        describe("Main recipe mark", function()
            local function arrow_tooltip(tree)
                local button = sbz_env.widgets.first(tree, {
                    type = "ImageButton",
                    tooltip = function(v)
                        return type(v) == "string" and v:find("Crafting", 1, true) ~= nil
                    end,
                })
                return button and button.tooltip
            end

            it("is added to a canonical recipe's arrow tooltip", function()
                core.register_craft { output = "zz:out", recipe = { { "zz:a" } }, canonical = true }
                core.register_craft { output = "zz:out", recipe = { { "zz:b" } } }
                env.initialize()

                assert.is_truthy(arrow_tooltip(show("zz:out", "recipe", 1)):find("Main recipe", 1, true))
                assert.is_falsy(arrow_tooltip(show("zz:out", "recipe", 2)):find("Main recipe", 1, true))
            end)
        end)

        describe("ingredient buttons", function()
            it("show 'G' and a group tooltip for group ingredients", function()
                core.register_craftitem("zz:g1", { description = "Zz g1", groups = { zzgroup = 1 } })
                core.register_craftitem("zz:g2", { description = "Zz g2", groups = { zzgroup = 1 } })
                core.register_craft { output = "zz:out", recipe = { { "group:zzgroup" } } }
                env.initialize()

                local tree = show("zz:out")
                local button = sbz_env.widgets.first(tree, { type = "ItemImageButton", label = "G" })

                assert.is_table(button)
                assert.equal("Any item belonging to the zzgroup group", button.tooltip)
            end)

            it("name every group for a multi-group spec", function()
                core.register_craftitem("zz:g1", { description = "Zz g1", groups = { zzgroup = 1, zzother = 1 } })
                core.register_craftitem("zz:g2", { description = "Zz g2", groups = { zzgroup = 1, zzother = 1 } })
                core.register_craft { output = "zz:out", recipe = { { "group:zzgroup,zzother" } } }
                env.initialize()

                local button = sbz_env.widgets.first(show("zz:out"), { type = "ItemImageButton", label = "G" })

                assert.equal("Any item belonging to the groups zzgroup and zzother", button.tooltip)
            end)

            it("do not show 'G' when only one item is in the group", function()
                core.register_craftitem("zz:g1", { description = "Zz g1", groups = { zzsolo = 1 } })
                core.register_craft { output = "zz:out", recipe = { { "group:zzsolo" } } }
                env.initialize()

                local tree = show("zz:out")

                assert.is_nil(sbz_env.widgets.first(tree, { type = "ItemImageButton", label = "G" }))
                assert.is_table(sbz_env.widgets.first(tree, { type = "ItemImageButton", item_name = "zz:g1" }))
            end)

            it("mark a replaced ingredient with 'R' and name the replacement", function()
                core.register_craftitem("zz:bucket", { description = "Zz bucket" })
                -- The mock's core.register_craft drops `replacements`; register directly
                sbz_ui.register_craft {
                    type = "normal",
                    output = "zz:out",
                    items = { "zz:bucket", "zz:a" },
                    width = 2,
                    replacements = { { "zz:bucket", "zz:b" } },
                }
                env.initialize()

                local tree = show("zz:out")

                assert.is_table(sbz_env.widgets.first(tree, { type = "Label", label = "R" }))
                local button = sbz_env.widgets.first(tree, { type = "ItemImageButton", item_name = "zz:bucket" })
                assert.is_truthy(button.tooltip:find("Replaced by: Zz b [zz:b]", 1, true))
            end)

            it("select the clicked item in the guide", function()
                core.register_craft { output = "zz:out", recipe = { { "zz:a" } } }
                env.initialize()
                local tree, ctx = show("zz:out")

                local button = sbz_env.widgets.first(tree, { type = "ItemImageButton", item_name = "zz:a" })
                assert.is_true(sbz_env.widgets.click(button, player, ctx))

                assert.equal("zz:a", ctx.item:get_name())
                assert.equal("recipe_page", ctx.page)
            end)
        end)

        it("says so when a recipe is too large to display", function()
            sbz_ui.register_craft_type("zz_huge", {
                description = "Huge",
                width = 9,
                height = 9,
            })
            sbz_ui.register_craft { type = "zz_huge", output = "zz:out", items = { "zz:a" }, width = 1 }
            env.initialize()

            assert.is_true(sbz_env.widgets.has_label(show("zz:out"), "Crafting Guide"))
            local area = sbz_env.widgets.first(show("zz:out"), {
                type = "Textarea",
                default = "This recipe is too large to be displayed.",
            })
            assert.is_table(area)
        end)

        describe("craft buttons", function()
            ---Buttons of the "To craft grid:" row, by label.
            local function amount_button(tree, label)
                return sbz_env.widgets.first(tree, { type = "Button", label = label })
            end

            before_each(function()
                core.register_craft { output = "zz:out", recipe = { { "zz:a", "zz:b" } } }
            end)

            it("show 1, 10 and All for a crafting-grid recipe", function()
                env.initialize()
                local tree = show("zz:out")

                assert.is_true(sbz_env.widgets.has_label(tree, "To craft grid:"))
                for _, label in ipairs { "1", "10", "All" } do
                    assert.is_table(amount_button(tree, label), label)
                end
            end)

            it("are hidden with enable_craftguide_craft off", function()
                env = sbz_env.load { settings = { sbz_ui_enable_craftguide_craft = false } }
                for _, name in ipairs { "a", "b", "out" } do
                    core.register_craftitem("zz:" .. name, { description = "Zz " .. name })
                end
                core.register_craft { output = "zz:out", recipe = { { "zz:a", "zz:b" } } }
                player = env.add_player("alice")
                env.initialize()

                assert.is_false(sbz_env.widgets.has_label(show("zz:out"), "To craft grid:"))
            end)

            it("are hidden for recipes that do not use the crafting grid", function()
                core.register_craft { type = "cooking", output = "zz:out", recipe = "zz:c" }
                env.initialize()

                local tree = show("zz:out", "recipe", 2)

                assert.is_false(sbz_env.widgets.has_label(tree, "To craft grid:"))
            end)

            it("move the ingredients into the grid and open the crafting page", function()
                env.initialize()
                local inv = player:get_inventory()
                inv:add_item("main", "zz:a 4")
                inv:add_item("main", "zz:b 4")
                local tree, ctx = show("zz:out")

                assert.is_true(sbz_env.widgets.click(amount_button(tree, "1"), player, ctx))

                assert.equal("craft", ctx.page)
                assert.equal("zz:a", inv:get_stack("craft", 1):get_name())
                assert.equal(1, inv:get_stack("craft", 1):get_count())
            end)

            it("All moves as many sets as possible", function()
                env.initialize()
                local inv = player:get_inventory()
                inv:add_item("main", "zz:a 6")
                inv:add_item("main", "zz:b 4")
                local tree, ctx = show("zz:out")

                sbz_env.widgets.click(amount_button(tree, "All"), player, ctx)

                assert.equal("zz:a 4", inv:get_stack("craft", 1):to_string())
                assert.equal("zz:b 4", inv:get_stack("craft", 2):to_string())
            end)

            it("act on the alternative currently shown", function()
                core.register_craft { output = "zz:out", recipe = { { "zz:c" } } }
                env.initialize()
                local inv = player:get_inventory()
                inv:add_item("main", "zz:c 3")
                local tree, ctx = show("zz:out", "recipe", 2)

                sbz_env.widgets.click(amount_button(tree, "1"), player, ctx)

                assert.equal("zz:c", inv:get_stack("craft", 1):get_name())
            end)

            it("stay on the guide and show an error when nothing could be moved", function()
                env.initialize()
                local tree, ctx = show("zz:out")
                ctx.page = "recipe_page"

                assert.is_true(sbz_env.widgets.click(amount_button(tree, "1"), player, ctx))

                assert.equal("recipe_page", ctx.page)
                assert.equal("Missing ingredients.", ctx.notice)
                assert.is_true(player:get_inventory():get_stack("craft", 1):is_empty())
            end)

            it("keep the grid untouched when nothing could be moved", function()
                env.initialize()
                local inv = player:get_inventory()
                inv:set_stack("craft", 1, "zz:c 2")
                local tree, ctx = show("zz:out")

                sbz_env.widgets.click(amount_button(tree, "All"), player, ctx)

                assert.equal("zz:c 2", inv:get_stack("craft", 1):to_string())
            end)

            it("show no error when ingredients were moved", function()
                env.initialize()
                player:get_inventory():add_item("main", "zz:a 1")
                player:get_inventory():add_item("main", "zz:b 1")
                local tree, ctx = show("zz:out")

                sbz_env.widgets.click(amount_button(tree, "1"), player, ctx)

                assert.is_nil(ctx.notice)
            end)
        end)

        describe("give buttons", function()
            before_each(function()
                core.register_craft { output = "zz:out", recipe = { { "zz:a" } } }
            end)

            ---Reload with enable_craftguide_give and a player with the given options.
            local function reload(settings, popts)
                env = sbz_env.load { settings = settings }
                for _, name in ipairs { "a", "b", "c", "out" } do
                    core.register_craftitem("zz:" .. name, { description = "Zz " .. name })
                end
                core.register_craft { output = "zz:out", recipe = { { "zz:a" } } }
                player = env.add_player("alice", popts)
                env.initialize()
            end

            it("are shown by default for a player who may give", function()
                reload({}, { privs = { give = true } })
                assert.is_true(sbz_env.widgets.has_label(show("zz:out"), "Give me:"))
            end)

            it("are hidden with the setting off, even for a player who may give", function()
                reload({ sbz_ui_enable_craftguide_give = false }, { privs = { give = true } })
                assert.is_false(sbz_env.widgets.has_label(show("zz:out"), "Give me:"))
            end)

            it("are shown with the setting on and the give privilege", function()
                reload({ sbz_ui_enable_craftguide_give = true }, { privs = { give = true } })
                assert.is_true(sbz_env.widgets.has_label(show("zz:out"), "Give me:"))
            end)

            it("are shown with the setting on for a creative player", function()
                reload({ sbz_ui_enable_craftguide_give = true }, { creative = true })
                assert.is_true(sbz_env.widgets.has_label(show("zz:out"), "Give me:"))
            end)

            it("are hidden with the setting on but no permission", function()
                reload({ sbz_ui_enable_craftguide_give = true }, {})
                assert.is_false(sbz_env.widgets.has_label(show("zz:out"), "Give me:"))
            end)

            it("offer 1, 10 and a full stack, skipping amounts above the stack max", function()
                reload({ sbz_ui_enable_craftguide_give = true }, { creative = true })
                core.register_craftitem("zz:single", { description = "Zz single", stack_max = 1 })
                core.register_craftitem("zz:ten", { description = "Zz ten", stack_max = 10 })
                core.register_craftitem("zz:fifty", { description = "Zz fifty", stack_max = 50 })
                local function offered(name)
                    local row = {}
                    local tree = show(name)
                    local give = sbz_env.widgets.find(tree, function(node)
                        return node.type == "Label" and node.label == "Give me:"
                    end)
                    assert.is_table(give)
                    for _, b in ipairs(sbz_env.widgets.query(tree, { type = "Button" })) do
                        if b.label:match("^%d+$") then row[#row + 1] = tonumber(b.label) end
                    end
                    return row
                end

                assert.same({ 1 }, offered("zz:single"))
                assert.same({ 1, 10 }, offered("zz:ten"))
                assert.same({ 1, 10, 50 }, offered("zz:fifty"))
            end)

            it("give the clicked amount", function()
                reload({ sbz_ui_enable_craftguide_give = true }, { creative = true })
                local tree, ctx = show("zz:out")
                local give = sbz_env.widgets.query(tree, { type = "Button", label = "10" })
                -- The craft row also has a "10" button; the give row is the last one
                give = give[#give]

                assert.is_false(sbz_env.widgets.click(give, player, ctx))

                assert.is_true(player:get_inventory():contains_item("main", "zz:out 10"))
            end)

            it("refuse a forged give from a player without permission", function()
                reload({ sbz_ui_enable_craftguide_give = true }, { creative = true })
                local tree, ctx = show("zz:out")
                local give = sbz_env.widgets.query(tree, { type = "Button", label = "10" })
                give = give[#give]
                env.creative_players.alice = nil -- permission lost after the page was drawn

                sbz_env.widgets.click(give, player, ctx)

                assert.is_false(player:get_inventory():contains_item("main", "zz:out"))
            end)
        end)
    end)
end)
