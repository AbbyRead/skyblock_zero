-- Equipment pages: the slot row, Open/On/Off buttons, per-slot storage pages and redraws
-- (src/equipment/page.lua; API.md "Equipment").

describe("equipment pages", function()
    local env, player, ctx, W
    local eq

    before_each(function()
        env = sbz_env.load()
        W = sbz_env.widgets
        eq = sbz_ui.equipment
        player = env.add_player("alice")
        env.join(player)
        ctx = sbz_ui.get_context(player)
        sbz_ui.register_equipment("zz:jet", { kind = "utility", item = { description = "Jet" } })
        sbz_ui.register_equipment("zz:badge", { kind = "utility", toggleable = false, item = { description = "Badge" } })
        core.register_tool("other:pack", { description = "Pack", groups = { bagslots = 12 } })
        core.register_tool("other:pouch", { description = "Pouch", groups = { bagslots = 5 } })
    end)

    local function inv()
        return env.detached.alice_equipment
    end

    local function pinv()
        return player:get_inventory()
    end

    ---Put a stack into slot `i` the way the engine does: allow_put, store, on_put.
    local function put(i, stack)
        stack = ItemStack(stack)
        local cb, list = inv().callbacks, "equipment" .. i
        assert.not_equal(0, cb.allow_put(inv(), list, 1, stack, player))
        inv():set_stack(list, 1, stack)
        cb.on_put(inv(), list, 1, stack, player)
    end

    ---Take the stack out of slot `i`: allow_take, remove, on_take.
    local function take(i)
        local cb, list = inv().callbacks, "equipment" .. i
        local stack = inv():get_stack(list, 1)
        if cb.allow_take(inv(), list, 1, stack, player) == 0 then return nil end
        stack = inv():get_stack(list, 1)
        inv():set_stack(list, 1, "")
        cb.on_take(inv(), list, 1, stack, player)
        return stack
    end

    local function worn(i)
        return inv():get_stack("equipment" .. i, 1)
    end

    local function equipment_tree()
        return sbz_ui.pages.equipment.build(player, ctx, sbz_ui.get_style(player))
    end

    local function storage_tree(slot)
        return sbz_ui.pages["storinator" .. slot].build(player, ctx, sbz_ui.get_style(player))
    end

    ---The VBox of slot `i` in the equipment row.
    local function column(i)
        local columns = W.query(equipment_tree(), { type = "VBox", min_w = 1.9 })
        assert.equal(eq.SLOTS, #columns)
        return columns[i]
    end

    local function button_of(i)
        return W.first(column(i), { type = "Button" })
    end

    local function sound_count(name)
        local n = 0
        for _, played in ipairs(env.sounds) do
            if played == name then n = n + 1 end
        end
        return n
    end

    local function enable_lite()
        sbz_ui.set_setting(player, "lite", true)
    end

    describe("registration", function()
        it("registers the equipment page and one storage page per slot", function()
            assert.is_function(sbz_ui.pages.equipment.build)
            for slot = 1, eq.SLOTS do
                assert.is_function(sbz_ui.pages["storinator" .. slot].build)
            end
            assert.is_nil(sbz_ui.pages["storinator" .. eq.SLOTS + 1])
        end)
    end)

    describe("the equipment page", function()
        it("is headed by an Equipment label above one column per slot", function()
            local tree = equipment_tree()

            assert.is_true(W.has_label(tree, "Equipment"))
            assert.equal(eq.SLOTS, #W.query(tree, { type = "VBox", min_w = 1.9 }))
        end)

        it("labels the columns Slot 1 to Slot 4 in order", function()
            for i = 1, eq.SLOTS do
                assert.is_true(W.has_label(column(i), "Slot " .. i), "column " .. i)
            end
        end)

        it("shows each slot's own list of the player's detached equipment inventory", function()
            for i = 1, eq.SLOTS do
                local lists = W.query(column(i), { type = "List" })

                assert.equal(1, #lists)
                assert.equal("detached:alice_equipment", lists[1].inventory_location)
                assert.equal("equipment" .. i, lists[1].list_name)
                assert.equal(1, lists[1].w)
                assert.equal(1, lists[1].h)
            end
        end)

        it("draws the theme's list background behind the slot", function()
            local list = W.first(column(1), { type = "List" })

            assert.equal(sbz_ui.get_theme(player).list_bg or false, list.bgimg)
        end)

        it("says Empty under a slot that holds nothing, with no button", function()
            assert.is_true(W.has_label(column(2), "Empty"))
            assert.is_nil(button_of(2))
        end)

        it("gives a worn storage item an Open button instead of the Empty label", function()
            put(1, "sbz_ui:portable_storinator_1row")

            assert.equal("Open", button_of(1).label)
            assert.is_false(W.has_label(column(1), "Empty"))
        end)

        it("treats a bagslots item of another mod as storage too", function()
            put(3, "other:pack")

            assert.equal("Open", button_of(3).label)
        end)

        it("gives a switched-on utility item an On button that offers to turn it off", function()
            put(2, "zz:jet")

            local button = button_of(2)
            assert.equal("On", button.label)
            assert.equal("Turn off", button.tooltip)
            assert.is_false(W.has_label(column(2), "Empty"))
        end)

        it("gives a switched-off utility item an Off button that offers to turn it on", function()
            put(2, "zz:jet")
            W.click(button_of(2), player, ctx)

            local button = button_of(2)
            assert.equal("Off", button.label)
            assert.equal("Turn on", button.tooltip)
        end)

        it("gives a utility item that cannot be toggled neither a button nor the Empty label", function()
            put(4, "zz:badge")

            assert.is_nil(button_of(4))
            assert.is_false(W.has_label(column(4), "Empty"))
        end)

        it("gives an item the page does not know as equipment no button", function()
            core.register_tool("zz:pick", { description = "Pick" })
            -- Not wearable through allow_put, but a saved slot can hold anything.
            inv():set_stack("equipment1", 1, "zz:pick")

            assert.is_nil(button_of(1))
            assert.equal(1, #W.query(column(1), { type = "List" }))
        end)

        it("does not say Empty under a slot that holds an unknown item", function()
            core.register_tool("zz:pick", { description = "Pick" })
            inv():set_stack("equipment1", 1, "zz:pick")

            assert.is_false(W.has_label(column(1), "Empty"))
        end)

        it("builds every slot independently", function()
            put(1, "sbz_ui:portable_storinator_1row")
            put(3, "zz:jet")

            assert.equal("Open", button_of(1).label)
            assert.is_nil(button_of(2))
            assert.equal("On", button_of(3).label)
            assert.is_nil(button_of(4))
        end)
    end)

    describe("the Open button", function()
        before_each(function()
            put(1, "sbz_ui:portable_storinator_1row")
            put(3, "other:pack")
        end)

        it("opens that slot's storage page and asks for a redraw", function()
            ctx.page = "equipment"

            local redraw = W.click(button_of(3), player, ctx)

            assert.is_true(redraw)
            assert.equal("storinator3", ctx.page)
        end)

        it("plays the click sound", function()
            W.click(button_of(1), player, ctx)

            assert.equal(1, sound_count("foley_click_generic"))
        end)

        it("clears a pending notice, like any page change", function()
            ctx.notice = "Something went wrong"

            W.click(button_of(1), player, ctx)

            assert.is_nil(ctx.notice)
        end)

        it("stays on the page when the bag is gone by the time of the click", function()
            ctx.page = "equipment"
            local open = button_of(1)
            take(1)

            local redraw = W.click(open, player, ctx)

            assert.is_false(redraw)
            assert.equal("equipment", ctx.page)
        end)

        it("stays on the page when the slot now holds a utility item", function()
            ctx.page = "equipment"
            local open = button_of(1)
            take(1)
            put(1, "zz:jet")

            assert.is_false(W.click(open, player, ctx))
            assert.equal("equipment", ctx.page)
        end)
    end)

    describe("the On and Off buttons", function()
        before_each(function()
            put(2, "zz:jet")
        end)

        it("switch the item off, then on again, and ask for a redraw", function()
            assert.is_false(eq.is_disabled(worn(2)))

            assert.is_true(W.click(button_of(2), player, ctx))
            assert.is_true(eq.is_disabled(worn(2)))

            assert.is_true(W.click(button_of(2), player, ctx))
            assert.is_false(eq.is_disabled(worn(2)))
        end)

        it("stay on the equipment page", function()
            ctx.page = "equipment"

            W.click(button_of(2), player, ctx)

            assert.equal("equipment", ctx.page)
        end)

        it("play the click sound", function()
            W.click(button_of(2), player, ctx)

            assert.equal(1, sound_count("foley_click_generic"))
        end)

        it("only act on their own slot", function()
            put(3, "zz:jet")

            W.click(button_of(2), player, ctx)

            assert.is_true(eq.is_disabled(worn(2)))
            assert.is_false(eq.is_disabled(worn(3)))
        end)

        it("do nothing when the item is gone by the time of the click", function()
            local stale = button_of(2)
            take(2)

            assert.is_false(W.click(stale, player, ctx))
            assert.is_true(worn(2):is_empty())
        end)
    end)

    describe("a storage page", function()
        local function lists(tree)
            return W.query(tree, { type = "List", inventory_location = "current_player" })
        end

        before_each(function()
            put(1, "sbz_ui:portable_storinator_1row")
        end)

        it("is headed by the slot number", function()
            put(3, "other:pack")

            assert.is_true(W.has_label(storage_tree(1), "Equipment Slot 1"))
            assert.is_true(W.has_label(storage_tree(3), "Equipment Slot 3"))
        end)

        it("shows the contents list of the bag worn in that slot", function()
            local tree = storage_tree(1)
            local contents = eq.slot_bag_list(player, 1)

            assert.equal(1, #W.query(tree, { type = "List", list_name = contents }))
            assert.is_nil(W.first(storage_tree(2), { type = "List", list_name = contents }))
        end)

        it("follows the bag to another slot", function()
            local contents = eq.slot_bag_list(player, 1)
            local bag = take(1)
            put(4, bag)

            assert.equal(contents, eq.slot_bag_list(player, 4))
            assert.is_not_nil(W.first(storage_tree(4), { type = "List", list_name = contents }))
        end)

        it("lays out whole rows as one list, as wide as a row", function()
            local list = W.first(storage_tree(1), { type = "List", list_name = eq.slot_bag_list(player, 1) })

            assert.equal(eq.SLOTS_PER_ROW, list.w)
            assert.equal(1, list.h)
            assert.equal(0, list.remainder)
            assert.is_true(list.remainder_v)
            assert.equal("left", list.remainder_align)
            assert.equal("left", list.align_h)
        end)

        it("counts the rows of a bigger bag", function()
            put(2, "sbz_ui:portable_storinator_3row")

            local list = W.first(storage_tree(2), { type = "List", list_name = eq.slot_bag_list(player, 2) })

            assert.equal(3, list.h)
            assert.equal(0, list.remainder)
        end)

        it("hangs a partial last row on the list as its remainder", function()
            put(3, "other:pack") -- 12 slots: one row of 8 and 4 more

            local list = W.first(storage_tree(3), { type = "List", list_name = eq.slot_bag_list(player, 3) })

            assert.equal(eq.SLOTS_PER_ROW, list.w)
            assert.equal(1, list.h)
            assert.equal(4, list.remainder)
        end)

        it("shows a bag smaller than a row as a single short row", function()
            put(4, "other:pouch") -- 5 slots

            local list = W.first(storage_tree(4), { type = "List", list_name = eq.slot_bag_list(player, 4) })

            assert.equal(5, list.w)
            assert.equal(1, list.h)
            assert.is_nil(list.remainder)
        end)

        it("shows no list when the slot holds no storage item", function()
            put(2, "zz:jet")

            assert.equal(0, #lists(storage_tree(2)))
            assert.equal(0, #lists(storage_tree(3)))
        end)

        it("still draws its header and Close button for a slot that holds no storage item", function()
            local tree = storage_tree(3)

            assert.is_true(W.has_label(tree, "Equipment Slot 3"))
            assert.is_not_nil(W.first(tree, { type = "Button", label = "Close" }))
        end)

        it("links the bag to the player's main inventory for shift-clicking", function()
            local tree = storage_tree(1)
            local rings = W.query(tree, { type = "Listring" })

            assert.equal(2, #rings)
            assert.equal("current_name", rings[1].inventory_location)
            assert.equal(eq.slot_bag_list(player, 1), rings[1].list_name)
            assert.equal("current_player", rings[2].inventory_location)
            assert.equal("main", rings[2].list_name)
        end)

        it("links to a list that does not exist when there is no bag, rather than failing", function()
            local rings = W.query(storage_tree(2), { type = "Listring" })

            assert.equal(eq.BAG_PREFIX .. "none", rings[1].list_name)
            assert.is_nil(pinv():get_list(rings[1].list_name))
        end)

        describe("the trash slot", function()
            it("is drawn for a player who can use it", function()
                assert.equal(1, #W.query(storage_tree(1), { type = "List", inventory_location = "detached:trash" }))
            end)

            it("is left out when the player cannot use it", function()
                local plain_env = sbz_env.load { settings = { sbz_ui_enable_trash_slot = false } }
                local plain = plain_env.add_player("plain")
                plain_env.join(plain)
                sbz_ui.register_equipment("zz:jet", { kind = "utility", item = { description = "Jet" } })
                local tree = sbz_ui.pages.storinator1.build(plain, sbz_ui.get_context(plain), sbz_ui.get_style(plain))

                assert.equal(0, #W.query(tree, { type = "List", inventory_location = "detached:trash" }))
                assert.is_not_nil(W.first(tree, { type = "Button", label = "Close" }))
            end)
        end)

        describe("the Close button", function()
            local function close_button(tree)
                return W.first(tree, { type = "Button", label = "Close" })
            end

            it("is one button, outside the header, in the full layout", function()
                local tree = storage_tree(1)
                local header = W.find(tree, function(node)
                    return node.type == "HBox" and W.has_label(node, "Equipment Slot 1")
                end)

                assert.equal(1, #W.query(tree, { type = "Button", label = "Close" }))
                assert.is_nil(header and close_button(header))
            end)

            it("joins the header in lite mode, where there is no room beside the trash slot", function()
                enable_lite()
                local tree = storage_tree(1)
                local header = W.find(tree, function(node)
                    return node.type == "HBox" and W.has_label(node, "Equipment Slot 1")
                end)

                assert.equal(1, #W.query(tree, { type = "Button", label = "Close" }))
                assert.is_not_nil(close_button(header))
            end)

            it("returns to the equipment page and asks for a redraw", function()
                ctx.page = "storinator1"

                local redraw = W.click(close_button(storage_tree(1)), player, ctx)

                assert.is_true(redraw)
                assert.equal("equipment", ctx.page)
            end)

            it("plays the click sound", function()
                W.click(close_button(storage_tree(1)), player, ctx)

                assert.equal(1, sound_count("foley_click_generic"))
            end)
        end)
    end)

    describe("redrawing", function()
        before_each(function()
            put(1, "sbz_ui:portable_storinator_1row")
            put(2, "zz:jet")
            env.inventory_redraws = 0
        end)

        local function redraws()
            return env.inventory_redraws or 0
        end

        describe("when the equipment changed without emptying a slot", function()
            it("refreshes the equipment page", function()
                ctx.page = "equipment"

                eq.notify_changed(player, nil)

                assert.equal(1, redraws())
                assert.equal("equipment", ctx.page)
            end)

            it("leaves other pages alone", function()
                ctx.page = "craft"

                eq.notify_changed(player, nil)

                assert.equal(0, redraws())
            end)

            it("leaves a storage page alone", function()
                ctx.page = "storinator1"

                eq.notify_changed(player, nil)

                assert.equal(0, redraws())
                assert.equal("storinator1", ctx.page)
            end)

            it("redraws when an item is worn on the equipment page", function()
                ctx.page = "equipment"

                put(3, "other:pack")

                assert.is_true(redraws() >= 1)
            end)
        end)

        describe("when the item shown on a storage page is emptied", function()
            it("goes back to the equipment page and redraws", function()
                ctx.page = "storinator1"

                eq.notify_changed(player, 1)

                assert.equal("equipment", ctx.page)
                assert.equal(1, redraws())
            end)

            it("keeps the storage page when another slot was emptied", function()
                ctx.page = "storinator1"

                eq.notify_changed(player, 2)

                assert.equal("storinator1", ctx.page)
                assert.equal(0, redraws())
            end)

            it("leaves the page when taking the bag off while its page is open", function()
                ctx.page = "storinator1"

                take(1)

                assert.equal("equipment", ctx.page)
                assert.is_true(redraws() >= 1)
            end)

            it("keeps the page when a different item is taken off", function()
                ctx.page = "storinator1"

                take(2)

                assert.equal("storinator1", ctx.page)
            end)

            it("refreshes the equipment page when any slot was emptied", function()
                ctx.page = "equipment"

                eq.notify_changed(player, 2)

                assert.equal("equipment", ctx.page)
                assert.equal(1, redraws())
            end)

            it("ignores an emptied slot on an unrelated page", function()
                ctx.page = "craft"

                eq.notify_changed(player, 1)

                assert.equal("craft", ctx.page)
                assert.equal(0, redraws())
            end)
        end)

        describe("when every slot was cleared", function()
            it("redraws the equipment page", function()
                ctx.page = "equipment"

                eq.notify_changed(player, eq.ALL_SLOTS)

                assert.equal("equipment", ctx.page)
                assert.equal(1, redraws())
            end)

            it("takes any open storage page back to the equipment page", function()
                for slot = 1, eq.SLOTS do
                    ctx.page = "storinator" .. slot

                    eq.notify_changed(player, eq.ALL_SLOTS)

                    assert.equal("equipment", ctx.page, "from slot " .. slot)
                end
                assert.equal(eq.SLOTS, redraws())
            end)

            it("leaves other pages alone", function()
                ctx.page = "craft"

                eq.notify_changed(player, eq.ALL_SLOTS)

                assert.equal("craft", ctx.page)
                assert.equal(0, redraws())
            end)

            it("fires when the player dies with a storage page open and drops their gear", function()
                sbz_ui.config.drop_equipment_on_death = true
                ctx.page = "storinator1"

                env.die(player)

                assert.equal("equipment", ctx.page)
                assert.equal(1, redraws())
            end)

            it("does not fire when the player keeps their gear on death", function()
                ctx.page = "storinator1"

                env.die(player)

                assert.equal("storinator1", ctx.page)
                assert.equal(0, redraws())
            end)
        end)

        describe("when taking a bag off is refused", function()
            it("shows the reason as a notice and redraws", function()
                local id = worn(1):get_meta():get_string("sbz_ui:bag_id")
                local heavy = ItemStack("default:stone")
                heavy:get_meta():set_string("junk", string.rep("x", 70000))
                pinv():set_stack("sbz_ui_bag_" .. id, 1, heavy)
                ctx.page = "equipment"

                take(1)

                assert.matches("too large", ctx.notice)
                assert.equal(1, redraws())
                assert.equal("equipment", ctx.page)
            end)

            it("shows exactly the text it is given, and plays the error sound", function()
                eq.notify_take_refused(player, "No thanks")

                assert.equal("No thanks", ctx.notice)
                assert.equal(1, redraws())
                assert.is_true(table.indexof(env.sounds, "ui_click") > 0)
            end)

            it("clears the notice again after a few seconds", function()
                eq.notify_take_refused(player, "No thanks")

                env.run_after()

                assert.is_nil(ctx.notice)
            end)
        end)
    end)
end)
