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

    describe("rotate_clockwise", function()
        it("turns the 3x3 grid 90 degrees", function()
            -- Layout:  1 2 3      7 4 1
            --          4 5 6  ->  8 5 2
            --          7 8 9      9 6 3
            local names = { "zz:a", "zz:b" }
            for slot = 1, 9 do
                inv:set_stack("craft", slot, names[slot % 2 + 1] .. " " .. slot)
            end

            assert.is_nil(sbz_ui.craft_actions.rotate_clockwise(player))

            local expected = { 7, 4, 1, 8, 5, 2, 9, 6, 3 }
            for slot = 1, 9 do
                local stack = inv:get_stack("craft", slot)
                assert.equal(expected[slot], stack:get_count(), "slot " .. slot)
                assert.equal(names[expected[slot] % 2 + 1], stack:get_name(), "slot " .. slot)
            end
        end)

        it("returns to the start after four turns", function()
            inv:set_stack("craft", 1, "zz:a 3")
            inv:set_stack("craft", 2, "zz:b 5")
            inv:set_stack("craft", 6, "zz:a 9")

            for _ = 1, 4 do
                sbz_ui.craft_actions.rotate_clockwise(player)
            end

            assert.equal("zz:a 3", inv:get_stack("craft", 1):to_string())
            assert.equal("zz:b 5", inv:get_stack("craft", 2):to_string())
            assert.equal("zz:a 9", inv:get_stack("craft", 6):to_string())
        end)

        it("moves a lone corner item to the next corner", function()
            inv:set_stack("craft", 1, "zz:a")

            sbz_ui.craft_actions.rotate_clockwise(player)

            assert.is_true(inv:get_stack("craft", 1):is_empty())
            assert.equal("zz:a", inv:get_stack("craft", 3):get_name())
        end)

        it("refuses a rectangular grid and leaves it untouched", function()
            inv:set_size("craft", 6)
            inv:set_width("craft", 3) -- 3x2
            inv:set_stack("craft", 1, "zz:a")

            local err = sbz_ui.craft_actions.rotate_clockwise(player)

            assert.is_string(err)
            assert.equal("zz:a", inv:get_stack("craft", 1):get_name())
        end)

        it("does nothing when the player has no craft list", function()
            inv:set_size("craft", 0)
            assert.is_nil(sbz_ui.craft_actions.rotate_clockwise(player))
        end)
    end)

    describe("organize errors", function()
        local function organize(pattern_id)
            return sbz_ui.craft_actions.organize(player, pattern_id)
        end

        it("reports an empty grid", function()
            assert.equal("Inventory empty.", organize(1))
        end)

        it("reports an invalid pattern id", function()
            inv:set_stack("craft", 1, "zz:a 4")
            assert.equal("Invalid crafting pattern.", organize(0))
            assert.equal("Invalid crafting pattern.", organize(#sbz_ui.craft_actions.patterns + 1))
            assert.equal("zz:a 4", inv:get_stack("craft", 1):to_string())
        end)

        it("reports mixed items", function()
            inv:set_stack("craft", 1, "zz:a 2")
            inv:set_stack("craft", 2, "zz:b 2")
            assert.equal("You can only organize one type of item.", organize(1))
        end)

        it("treats the same item with different metadata as a different type", function()
            inv:set_stack("craft", 1, "zz:a 2")
            local tagged = ItemStack("zz:a 2")
            tagged:get_meta():set_string("note", "x")
            inv:set_stack("craft", 2, tagged)

            assert.equal("You can only organize one type of item.", organize(1))
        end)

        it("reports too few items for the pattern", function()
            inv:set_stack("craft", 1, "zz:a 3") -- pattern 2 needs 4 slots
            assert.equal("Invalid item count for pattern.", organize(2))
            assert.equal("zz:a 3", inv:get_stack("craft", 1):to_string())
        end)

        it("reports more items than the pattern slots can hold", function()
            local max = ItemStack("zz:a"):get_stack_max()
            inv:set_stack("craft", 1, "zz:a " .. max)
            inv:set_stack("craft", 2, "zz:a " .. max)

            -- Pattern 1 is a single slot, so it holds one stack at most
            assert.equal("Invalid item count for pattern.", organize(1))
        end)

        it("accepts exactly the stack maximum per pattern slot", function()
            local max = ItemStack("zz:a"):get_stack_max()
            inv:set_stack("craft", 1, "zz:a " .. max)
            inv:set_stack("craft", 2, "zz:a " .. max)

            assert.is_nil(organize(4)) -- slots 1, 2, 3: room for 3 stacks

            local total = 0
            for slot = 1, 9 do
                total = total + inv:get_stack("craft", slot):get_count()
            end
            assert.equal(2 * max, total)
        end)

        it("requires a 3x3 grid", function()
            inv:set_size("craft", 4)
            inv:set_width("craft", 2)
            inv:set_stack("craft", 1, "zz:a 2")

            assert.equal("Crafting pattern requires a 3x3 grid.", organize(1))
        end)

        it("reports an unavailable craft list", function()
            inv:set_size("craft", 0)
            assert.equal("Craft inventory unavailable.", organize(1))
        end)
    end)

    describe("organize distribution", function()
        it("gives the remainder to the first pattern slots", function()
            inv:set_stack("craft", 9, "zz:a 7") -- 7 over 4 slots: 2, 2, 2, 1

            assert.is_nil(sbz_ui.craft_actions.organize(player, 2))

            assert.equal(2, inv:get_stack("craft", 1):get_count())
            assert.equal(2, inv:get_stack("craft", 2):get_count())
            assert.equal(2, inv:get_stack("craft", 4):get_count())
            assert.equal(1, inv:get_stack("craft", 5):get_count())
        end)

        it("gathers items from every slot, not only the first", function()
            inv:set_stack("craft", 3, "zz:a 2")
            inv:set_stack("craft", 8, "zz:a 2")

            assert.is_nil(sbz_ui.craft_actions.organize(player, 2))

            for _, slot in ipairs { 1, 2, 4, 5 } do
                assert.equal(1, inv:get_stack("craft", slot):get_count())
            end
            assert.is_true(inv:get_stack("craft", 3):is_empty())
            assert.is_true(inv:get_stack("craft", 8):is_empty())
        end)

        it("plays the click sound only on success", function()
            local before = #env.sounds
            inv:set_stack("craft", 1, "zz:a 4")
            sbz_ui.craft_actions.organize(player, 99)
            assert.equal(before, #env.sounds)

            sbz_ui.craft_actions.organize(player, 2)
            assert.equal(before + 1, #env.sounds)
        end)

        it("defines only patterns that fit the grid, with unique slots", function()
            for id, def in ipairs(sbz_ui.craft_actions.patterns) do
                local seen = {}
                for _, slot in ipairs(def.pattern) do
                    assert.is_true(slot >= 1 and slot <= 9, "pattern " .. id)
                    assert.is_nil(seen[slot], "pattern " .. id .. " repeats slot " .. slot)
                    seen[slot] = true
                end
                assert.is_string(def.ico)
            end
        end)
    end)

    describe("clear", function()
        it("keeps whatever does not fit in the main inventory", function()
            local max = ItemStack("zz:a"):get_stack_max()
            -- Fill main completely: no room at all for zz:a
            for slot = 1, inv:get_size("main") do
                inv:set_stack("main", slot, "zz:b " .. ItemStack("zz:b"):get_stack_max())
            end
            inv:set_stack("craft", 1, "zz:a " .. max)

            sbz_ui.craft_actions.clear(player)

            assert.equal("zz:a " .. max, inv:get_stack("craft", 1):to_string())
        end)

        it("moves what fits and leaves the remainder in the grid", function()
            local max = ItemStack("zz:a"):get_stack_max()
            -- One slot left with room for 3 more zz:a
            for slot = 1, inv:get_size("main") do
                inv:set_stack("main", slot, "zz:b " .. ItemStack("zz:b"):get_stack_max())
            end
            inv:set_stack("main", 1, "zz:a " .. (max - 3))
            inv:set_stack("craft", 5, "zz:a 10")

            sbz_ui.craft_actions.clear(player)

            assert.equal("zz:a " .. max, inv:get_stack("main", 1):to_string())
            assert.equal("zz:a 7", inv:get_stack("craft", 5):to_string())
        end)

        it("empties every slot of the grid", function()
            for slot = 1, 9 do
                inv:set_stack("craft", slot, "zz:a")
            end

            sbz_ui.craft_actions.clear(player)

            for slot = 1, 9 do
                assert.is_true(inv:get_stack("craft", slot):is_empty(), "slot " .. slot)
            end
            assert.is_true(inv:contains_item("main", "zz:a 9"))
        end)
    end)

    describe("craft_all", function()
        it("is unavailable without fakelib and changes nothing", function()
            assert.is_false(sbz_ui.craft_actions.craft_all_available)
            inv:set_stack("craft", 1, "zz:a 4")

            assert.is_false(sbz_ui.craft_actions.craft_all(player))
            assert.equal("zz:a 4", inv:get_stack("craft", 1):to_string())
        end)

        describe("with fakelib", function()
            before_each(function()
                env = sbz_env.load {
                    globals = function(e)
                        return { fakelib = { create_inventory = e.new_inventory } }
                    end,
                }
                core.register_craftitem("zz:a", { description = "Zz a" })
                core.register_craftitem("zz:b", { description = "Zz b" })
                core.register_craftitem("zz:out", { description = "Zz out" })
                core.register_craft { output = "zz:out", recipe = { { "zz:a", "zz:b" } } }
                player = env.add_player("alice")
                inv = player:get_inventory()
            end)

            ---Put a stack in the grid and set the preview the way the engine would.
            local function set_up(a, b, preview)
                inv:set_stack("craft", 1, "zz:a " .. a)
                inv:set_stack("craft", 2, "zz:b " .. b)
                inv:set_stack("craftpreview", 1, preview or "zz:out")
            end

            it("is available", function()
                assert.is_true(sbz_ui.craft_actions.craft_all_available)
            end)

            it("repeats the recipe until an input runs out", function()
                set_up(5, 3)

                sbz_ui.craft_actions.craft_all(player)

                assert.is_true(inv:contains_item("main", "zz:out 3"))
                assert.is_false(inv:contains_item("main", "zz:out 4"))
                assert.equal("zz:a 2", inv:get_stack("craft", 1):to_string())
                assert.is_true(inv:get_stack("craft", 2):is_empty())
            end)

            it("always returns false, so the caller does not redraw", function()
                set_up(2, 2)
                assert.is_false(sbz_ui.craft_actions.craft_all(player))
            end)

            it("plays a click only when something was crafted", function()
                local before = #env.sounds
                set_up(0, 0)
                inv:set_stack("craftpreview", 1, "zz:out")
                sbz_ui.craft_actions.craft_all(player)
                assert.equal(before, #env.sounds)

                set_up(1, 1)
                sbz_ui.craft_actions.craft_all(player)
                assert.equal(before + 1, #env.sounds)
            end)

            it("does nothing when the preview is empty", function()
                set_up(2, 2, "")

                sbz_ui.craft_actions.craft_all(player)

                assert.is_false(inv:contains_item("main", "zz:out"))
                assert.equal("zz:a 2", inv:get_stack("craft", 1):to_string())
            end)

            it("stops when the grid result differs from the previewed item", function()
                set_up(2, 2, "zz:a")

                sbz_ui.craft_actions.craft_all(player)

                assert.is_false(inv:contains_item("main", "zz:out"))
            end)

            it("stops when the output does not fit in the inventory", function()
                for slot = 1, inv:get_size("main") do
                    inv:set_stack("main", slot, "zz:b " .. ItemStack("zz:b"):get_stack_max())
                end
                set_up(4, 4)

                sbz_ui.craft_actions.craft_all(player)

                assert.equal("zz:a 4", inv:get_stack("craft", 1):to_string())
                assert.equal("zz:b 4", inv:get_stack("craft", 2):to_string())
            end)

            it("does not add part of an output that only partly fits", function()
                core.register_craftitem("zz:pair", { description = "Zz pair" })
                core.register_craft { output = "zz:pair 2", recipe = { { "zz:b", "zz:b" } } }
                local fill_max = ItemStack("zz:a"):get_stack_max()
                for slot = 1, inv:get_size("main") do
                    inv:set_stack("main", slot, "zz:a " .. fill_max)
                end
                local max = ItemStack("zz:pair"):get_stack_max()
                inv:set_stack("main", 1, "zz:pair " .. (max - 1)) -- room for 1 of the 2
                inv:set_stack("craft", 1, "zz:b 3")
                inv:set_stack("craft", 2, "zz:b 3")
                inv:set_stack("craftpreview", 1, "zz:pair 2")

                sbz_ui.craft_actions.craft_all(player)

                assert.equal("zz:pair " .. (max - 1), inv:get_stack("main", 1):to_string())
                assert.equal("zz:b 3", inv:get_stack("craft", 1):to_string())
            end)

            it("runs on_craft callbacks for each craft with the original grid", function()
                local seen = {}
                core.register_on_craft(function(stack, _, grid)
                    seen[#seen + 1] = { stack:get_name(), grid[1]:get_count() }
                end)
                set_up(3, 2)

                sbz_ui.craft_actions.craft_all(player)

                assert.same({ { "zz:out", 3 }, { "zz:out", 2 } }, seen)
            end)

            describe("with replacements", function()
                before_each(function()
                    core.register_craftitem("zz:bucket", { description = "Zz bucket" })
                    core.register_craftitem("zz:filled", { description = "Zz filled" })
                    core.register_craft {
                        output = "zz:filled",
                        type = "shapeless",
                        recipe = { "zz:bucket", "zz:a" },
                        replacements = { { "zz:bucket", "zz:bucket" } },
                    }
                    inv:set_stack("craft", 1, "zz:bucket 5")
                    inv:set_stack("craft", 2, "zz:a 5")
                    inv:set_stack("craftpreview", 1, "zz:filled")
                end)

                local function total(name)
                    local sum = 0
                    for _, list in ipairs { "main", "craft" } do
                        for _, stack in ipairs(inv:get_list(list)) do
                            if stack:get_name() == name then sum = sum + stack:get_count() end
                        end
                    end
                    return sum
                end

                it("returns every replacement instead of destroying it", function()
                    sbz_ui.craft_actions.craft_all(player)

                    assert.equal(5, total("zz:filled"))
                    assert.equal(5, total("zz:bucket"))
                    assert.equal(0, total("zz:a"))
                end)

                it("keeps replacements in the grid when they stack there", function()
                    sbz_ui.craft_actions.craft_all(player)

                    assert.equal("zz:bucket 5", inv:get_stack("craft", 1):to_string())
                end)

                it("puts a replacement in the inventory when its cell is taken", function()
                    inv:set_stack("craft", 1, "zz:a 5")
                    inv:set_stack("craft", 2, "zz:bucket 5")
                    inv:set_stack("craft", 3, "")

                    sbz_ui.craft_actions.craft_all(player)

                    assert.equal(5, total("zz:bucket"))
                    assert.equal(5, total("zz:filled"))
                end)

                it("rolls the craft back when a replacement does not fit", function()
                    local max = ItemStack("zz:a"):get_stack_max()
                    for slot = 1, inv:get_size("main") do
                        inv:set_stack("main", slot, "zz:out " .. ItemStack("zz:out"):get_stack_max())
                    end
                    inv:set_stack("main", 1, "")
                    inv:set_stack("craft", 1, "zz:bucket " .. max)
                    inv:set_stack("craft", 2, "zz:a " .. max)
                    inv:set_stack("craft", 3, "zz:bucket 1")

                    sbz_ui.craft_actions.craft_all(player)

                    assert.equal(max + 1, total("zz:bucket"))
                    assert.equal(max, total("zz:a") + total("zz:filled"))
                end)
            end)

            it("lets an on_craft callback replace the output", function()
                core.register_on_craft(function()
                    return ItemStack("zz:b")
                end)
                set_up(1, 1)

                sbz_ui.craft_actions.craft_all(player)

                assert.is_false(inv:contains_item("main", "zz:out"))
                assert.is_true(inv:contains_item("main", "zz:b"))
            end)
        end)
    end)

    describe("buttons", function()
        ---Widget tree of the crafting page for the player.
        local function craft_page()
            local ctx = sbz_ui.get_context(player)
            ctx.page = "craft"
            sbz_ui.form:show(player, ctx)
            return sbz_ui.form.shown.alice
        end

        local function count(tree, texture)
            return #sbz_env.widgets.query(tree, { type = "ImageButton", texture_name = texture })
        end

        local function pattern_buttons(tree)
            local n = 0
            for _, def in ipairs(sbz_ui.craft_actions.patterns) do
                n = n + count(tree, def.ico)
            end
            return n
        end

        it("shows every helper by default", function()
            env.initialize()
            local tree = craft_page()

            assert.equal(#sbz_ui.craft_actions.patterns, pattern_buttons(tree))
            assert.equal(1, count(tree, "pattern_rotate.png"))
            assert.equal(1, count(tree, "pattern_clear.png"))
        end)

        it("hides the pattern toolbar with enable_craft_organize off", function()
            env = sbz_env.load { settings = { sbz_ui_enable_craft_organize = false } }
            player = env.add_player("alice")
            env.initialize()

            local tree = craft_page()

            assert.equal(0, pattern_buttons(tree))
            assert.equal(1, count(tree, "pattern_rotate.png"))
        end)

        it("hides the rotate button with enable_craft_rotate off", function()
            env = sbz_env.load { settings = { sbz_ui_enable_craft_rotate = false } }
            player = env.add_player("alice")
            env.initialize()

            local tree = craft_page()

            assert.equal(0, count(tree, "pattern_rotate.png"))
            assert.equal(1, count(tree, "pattern_clear.png"))
        end)

        it("hides the clear button with enable_craft_clear off", function()
            env = sbz_env.load { settings = { sbz_ui_enable_craft_clear = false } }
            player = env.add_player("alice")
            env.initialize()

            local tree = craft_page()

            assert.equal(0, count(tree, "pattern_clear.png"))
            assert.equal(1, count(tree, "pattern_rotate.png"))
        end)

        it("still builds with every helper off", function()
            env = sbz_env.load {
                settings = {
                    sbz_ui_enable_craft_organize = false,
                    sbz_ui_enable_craft_rotate = false,
                    sbz_ui_enable_craft_clear = false,
                    sbz_ui_enable_craft_all = false,
                },
            }
            player = env.add_player("alice")
            env.initialize()

            assert.has_no.errors(craft_page)
        end)

        it("shows the Craft All button only with fakelib and enable_craft_all", function()
            local function all_buttons(opts)
                env = sbz_env.load(opts)
                player = env.add_player("alice")
                env.initialize()
                return #sbz_env.widgets.query(craft_page(), { type = "Button", label = "All" })
            end
            local with_fakelib = function(e)
                return { fakelib = { create_inventory = e.new_inventory } }
            end

            assert.equal(0, all_buttons {})
            assert.equal(1, all_buttons { globals = with_fakelib })
            assert.equal(0, all_buttons { globals = with_fakelib, settings = { sbz_ui_enable_craft_all = false } })
        end)

        it("clicking rotate redraws with an error banner only on a rectangular grid", function()
            env.initialize()
            local tree = craft_page()
            local ctx = sbz_ui.get_context(player)
            local rotate = sbz_env.widgets.first(tree, { type = "ImageButton", texture_name = "pattern_rotate.png" })

            assert.is_nil((sbz_env.widgets.click(rotate, player, ctx)))

            inv:set_size("craft", 6)
            inv:set_width("craft", 3)
            assert.is_true(sbz_env.widgets.click(rotate, player, ctx))
        end)

        it("clicking a pattern shows the error and redraws on failure", function()
            env.initialize()
            local tree = craft_page()
            local ctx = sbz_ui.get_context(player)
            local button = sbz_env.widgets.first(tree, { type = "ImageButton", texture_name = "pattern_4.png" })

            -- Empty grid: organize fails
            assert.is_true(sbz_env.widgets.click(button, player, ctx))

            inv:set_stack("craft", 1, "zz:a 4")
            assert.is_false(sbz_env.widgets.click(button, player, ctx))
            assert.equal("zz:a", inv:get_stack("craft", 5):get_name())
        end)
    end)
end)
