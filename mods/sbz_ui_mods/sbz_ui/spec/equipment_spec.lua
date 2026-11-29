-- Equipment: four slots for Portable Storinators and utility gear (API.md "Equipment").

describe("equipment", function()
    local env, player

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice")
    end)

    describe("registration", function()
        it("requires a capacity for storage and registers the item as a tool", function()
            assert.has_error(function()
                sbz_ui.register_equipment("zz:bag", { kind = "storage" })
            end)
            assert.has_error(function()
                sbz_ui.register_equipment("zz:thing", { kind = "bogus" })
            end)

            sbz_ui.register_equipment("zz:bag", {
                kind = "storage",
                capacity = 8,
                item = { description = "Bag" },
            })

            assert.equal(8, core.registered_tools["zz:bag"].groups.bagslots)
            assert.equal(8, sbz_ui.equipment.get_storage_slots(ItemStack("zz:bag")))
        end)

        it("treats unregistered bagslots items from other mods as storage", function()
            core.register_tool("other:pack", { description = "Pack", groups = { bagslots = 16 } })
            core.register_tool("other:sword", { description = "Sword" })

            assert.equal(16, sbz_ui.equipment.get_storage_slots(ItemStack("other:pack")))
            assert.is_nil(sbz_ui.equipment.get_storage_slots(ItemStack("other:sword")))
            assert.is_nil(sbz_ui.equipment.get_def(ItemStack("")))
        end)

        it("does not count a utility item as storage, whatever else it declares", function()
            sbz_ui.register_equipment("zz:jet", { kind = "utility", capacity = 5, item = { description = "Jet" } })

            assert.is_nil(sbz_ui.equipment.get_storage_slots(ItemStack("zz:jet")))
        end)
    end)

    describe("worn slots", function()
        local function slots()
            return env.detached.alice_equipment
        end

        before_each(function()
            env.join(player)
        end)

        it("gives each player four single-item slots", function()
            for i = 1, 4 do
                assert.equal(1, slots():get_size("equipment" .. i))
            end
            assert.equal(0, slots():get_size("equipment5"))
        end)

        it("only accepts equipment items", function()
            core.register_tool("zz:pick", { description = "Pick" })
            local allow_put = slots().callbacks.allow_put

            local worn = allow_put(slots(), "equipment1", 1, ItemStack("sbz_ui:portable_storinator_1row"), player)
            local other = allow_put(slots(), "equipment1", 1, ItemStack("zz:pick"), player)

            assert.equal(1, worn)
            assert.equal(0, other)
        end)
    end)

    -- Detached-inventory helpers that follow the engine's callback order.
    local function inv()
        return env.detached.alice_equipment
    end

    local function cb()
        return inv().callbacks
    end

    local function pinv()
        return player:get_inventory()
    end

    local function bag_id(stack)
        return stack:get_meta():get_string("sbz_ui:bag_id")
    end

    local function bag_list(stack)
        return "sbz_ui_bag_" .. bag_id(stack)
    end

    ---Put a stack into an empty slot: allow_put, store, on_put.
    local function put(i, stack)
        stack = ItemStack(stack)
        local list = "equipment" .. i
        if cb().allow_put(inv(), list, 1, stack, player) == 0 then return false end
        inv():set_stack(list, 1, stack)
        cb().on_put(inv(), list, 1, stack, player)
        return true
    end

    ---Take the stack out of a slot: allow_take, remove (packed stack), on_take.
    local function take(i)
        local list = "equipment" .. i
        local stack = inv():get_stack(list, 1)
        if cb().allow_take(inv(), list, 1, stack, player) == 0 then return nil end
        stack = inv():get_stack(list, 1)
        inv():set_stack(list, 1, "")
        cb().on_take(inv(), list, 1, stack, player)
        return stack
    end

    ---Swap two slots: allow_move, swap, on_move.
    local function move(from, to)
        local fl, tl = "equipment" .. from, "equipment" .. to
        if cb().allow_move(inv(), fl, 1, tl, 1, 1, player) == 0 then return false end
        local a, b = inv():get_stack(fl, 1), inv():get_stack(tl, 1)
        inv():set_stack(tl, 1, a)
        inv():set_stack(fl, 1, b)
        cb().on_move(inv(), fl, 1, tl, 1, 1, player)
        return true
    end

    local function worn(i)
        return inv():get_stack("equipment" .. i, 1)
    end

    ---Utility definition that records hook calls as { hook, info }.
    local function recorder(extra)
        local calls = {}
        local def = { kind = "utility", item = { description = "Jet" } }
        for _, hook in ipairs { "on_equip", "on_unequip" } do
            def[hook] = function(_, _, info)
                calls[#calls + 1] = { hook = hook, info = info }
            end
        end
        for k, v in pairs(extra or {}) do
            def[k] = v
        end
        return def, calls
    end

    local function error_logged(pattern)
        return env.log_matches("error", pattern) ~= nil
    end

    describe("storage contents", function()
        before_each(function()
            env.join(player)
        end)

        it("gives a worn bag a unique id and a contents list of its capacity", function()
            assert.is_true(put(1, "sbz_ui:portable_storinator_1row"))
            assert.is_true(put(2, "sbz_ui:portable_storinator_2row"))

            local a, b = worn(1), worn(2)
            assert.not_equal("", bag_id(a))
            assert.not_equal(bag_id(a), bag_id(b))
            assert.equal(8, pinv():get_size(bag_list(a)))
            assert.equal(16, pinv():get_size(bag_list(b)))
        end)

        it("keeps contents in the player's own inventory, not the equipment inventory", function()
            put(1, "sbz_ui:portable_storinator_1row")
            local list = bag_list(worn(1))
            pinv():set_stack(list, 3, "default:stone 5")

            assert.equal(0, inv():get_size(list))
            assert.equal("default:stone 5", pinv():get_stack(list, 3):to_string())
        end)

        it("moves contents with the item between slots", function()
            put(1, "sbz_ui:portable_storinator_1row")
            local id = bag_id(worn(1))
            pinv():set_stack("sbz_ui_bag_" .. id, 2, "default:stone 7")

            assert.is_true(move(1, 3))

            assert.equal("sbz_ui:portable_storinator_1row", worn(3):get_name())
            assert.equal(id, bag_id(worn(3)))
            assert.equal("sbz_ui_bag_" .. id, sbz_ui.equipment.slot_bag_list(player, 3))
            assert.is_nil(sbz_ui.equipment.slot_bag_list(player, 1))
            assert.equal("default:stone 7", pinv():get_stack("sbz_ui_bag_" .. id, 2):to_string())
        end)

        it("swaps two bags together with their contents", function()
            put(1, "sbz_ui:portable_storinator_1row")
            put(2, "sbz_ui:portable_storinator_2row")
            local small, large = bag_list(worn(1)), bag_list(worn(2))
            pinv():set_stack(small, 1, "default:stone")
            pinv():set_stack(large, 1, "default:dirt")

            assert.is_true(move(1, 2))

            assert.equal(large, sbz_ui.equipment.slot_bag_list(player, 1))
            assert.equal(small, sbz_ui.equipment.slot_bag_list(player, 2))
            assert.equal("default:dirt", pinv():get_stack(large, 1):to_string())
            assert.equal("default:stone", pinv():get_stack(small, 1):to_string())
        end)

        it("gives a cloned bag with a taken id a fresh id and its own empty list", function()
            put(1, "sbz_ui:portable_storinator_1row")
            local first = worn(1)
            pinv():set_stack(bag_list(first), 1, "default:stone")

            local clone = ItemStack("sbz_ui:portable_storinator_1row")
            clone:get_meta():set_string("sbz_ui:bag_id", bag_id(first))
            assert.is_true(put(2, clone))

            assert.equal(bag_id(first), bag_id(worn(1)))
            assert.not_equal(bag_id(first), bag_id(worn(2)))
            assert.equal(8, pinv():get_size(bag_list(worn(2))))
            assert.is_true(pinv():is_empty(bag_list(worn(2))))
            assert.equal("default:stone", pinv():get_stack(bag_list(first), 1):to_string())
        end)

        it("keeps the id of a bag whose id is free", function()
            local stack = ItemStack("sbz_ui:portable_storinator_1row")
            stack:get_meta():set_string("sbz_ui:bag_id", "cafe0001")

            put(1, stack)

            assert.equal("cafe0001", bag_id(worn(1)))
            assert.equal(8, pinv():get_size("sbz_ui_bag_cafe0001"))
        end)

        it("treats a bagslots item of another mod as storage with that capacity", function()
            core.register_tool("other:pack", { description = "Pack", groups = { bagslots = 12 } })

            assert.is_true(put(1, "other:pack"))

            assert.equal(12, pinv():get_size(bag_list(worn(1))))
        end)

        it("gives utility items no id and no contents list", function()
            sbz_ui.register_equipment("zz:jet", (recorder()))

            put(1, "zz:jet")

            assert.equal("", bag_id(worn(1)))
            assert.is_nil(sbz_ui.equipment.slot_bag_list(player, 1))
        end)
    end)

    describe("taking a worn bag", function()
        local STONE = "default:stone 5"

        before_each(function()
            env.join(player)
            put(1, "sbz_ui:portable_storinator_1row")
        end)

        it("packs the contents into the stack and drops the live list", function()
            local id = bag_id(worn(1))
            pinv():set_stack("sbz_ui_bag_" .. id, 4, STONE)

            local taken = take(1)

            assert.not_nil(taken)
            assert.not_equal("", taken:get_meta():get_string("sbz_ui:bag_contents"))
            assert.equal(0, pinv():get_size("sbz_ui_bag_" .. id))
            assert.is_true(worn(1):is_empty())
        end)

        it("labels a bag that carries items", function()
            pinv():set_stack(bag_list(worn(1)), 1, STONE)

            local taken = take(1)

            assert.equal("Storinator Clutch with items", taken:get_meta():get_string("description"))
        end)

        it("packs nothing and adds no label for an empty bag", function()
            local taken = take(1)

            assert.equal("", taken:get_meta():get_string("sbz_ui:bag_contents"))
            assert.equal("", taken:get_meta():get_string("description"))
        end)

        it("restores the contents when the bag is worn again", function()
            local id = bag_id(worn(1))
            pinv():set_stack("sbz_ui_bag_" .. id, 4, STONE)
            local taken = take(1)

            assert.is_true(put(3, taken))

            local again = worn(3)
            assert.equal(id, bag_id(again))
            assert.equal(STONE, pinv():get_stack("sbz_ui_bag_" .. id, 4):to_string())
            assert.equal("", again:get_meta():get_string("sbz_ui:bag_contents"))
            assert.equal("", again:get_meta():get_string("description"))
        end)

        it("keeps unrelated stack meta and wear while packing", function()
            local stack = ItemStack("sbz_ui:portable_storinator_2row 1 300")
            stack:get_meta():set_string("note", "mine")
            put(2, stack)
            pinv():set_stack(bag_list(worn(2)), 1, STONE)

            local taken = take(2)

            assert.equal(300, taken:get_wear())
            assert.equal("mine", taken:get_meta():get_string("note"))
        end)

        it("returns packed items beyond the capacity to the player", function()
            local id = "cafe0002"
            local stack = ItemStack("sbz_ui:portable_storinator_1row")
            stack:get_meta():set_string("sbz_ui:bag_id", id)
            stack:get_meta():set_string(
                "sbz_ui:bag_contents",
                core.encode_base64(
                    core.compress(core.serialize { [1] = "default:stone 2", [12] = "default:dirt 3" }, "deflate")
                )
            )

            put(3, stack)

            assert.equal("default:stone 2", pinv():get_stack("sbz_ui_bag_" .. id, 1):to_string())
            assert.is_true(pinv():contains_item("main", "default:dirt 3"))
        end)

        it("refuses to take a bag whose packed contents would be too large", function()
            local id = bag_id(worn(1))
            local heavy = ItemStack("default:stone")
            heavy:get_meta():set_string("junk", string.rep("x", 70000))
            pinv():set_stack("sbz_ui_bag_" .. id, 1, heavy)
            local shown
            sbz_ui.equipment.register_on_take_refused(function(_, text)
                shown = text
            end)

            local taken = take(1)

            assert.is_nil(taken)
            assert.matches("too large", shown)
            -- Nothing changed: the bag stays worn with its live contents, unpacked.
            assert.equal("sbz_ui:portable_storinator_1row", worn(1):get_name())
            assert.equal("", worn(1):get_meta():get_string("sbz_ui:bag_contents"))
            assert.equal("", worn(1):get_meta():get_string("description"))
            assert.equal(8, pinv():get_size("sbz_ui_bag_" .. id))
            assert.is_false(pinv():get_stack("sbz_ui_bag_" .. id, 1):is_empty())
        end)

        it("shows the refusal as an error on the player's screen", function()
            local id = bag_id(worn(1))
            local heavy = ItemStack("default:stone")
            heavy:get_meta():set_string("junk", string.rep("x", 70000))
            pinv():set_stack("sbz_ui_bag_" .. id, 1, heavy)
            local shown = {}
            local real = sbz_ui.show_error
            sbz_ui.show_error = function(_, text)
                shown[#shown + 1] = text
            end

            take(1)
            sbz_ui.show_error = real

            assert.equal(1, #shown)
            assert.matches("too large", shown[1])
        end)

        it("repairs an item that a swap left in the slot after the old one was taken", function()
            local old = take(1)
            -- The engine can swap without asking allow_put: a fresh bag sits in the slot.
            inv():set_stack("equipment1", 1, "sbz_ui:portable_storinator_2row")

            cb().on_take(inv(), "equipment1", 1, old, player)

            local id = bag_id(worn(1))
            assert.not_equal("", id)
            assert.equal(16, pinv():get_size("sbz_ui_bag_" .. id))
        end)

        it("drops unreadable packed contents when a bag is worn", function()
            local stack = ItemStack("sbz_ui:portable_storinator_1row")
            stack:get_meta():set_string("sbz_ui:bag_contents", "not packed data")
            stack:get_meta():set_string("description", "Clutch with items")

            assert.is_true(put(3, stack))

            assert.equal("", worn(3):get_meta():get_string("sbz_ui:bag_contents"))
            assert.equal("", worn(3):get_meta():get_string("description"))
            assert.is_true(pinv():is_empty(bag_list(worn(3))))
        end)

        it("always allows taking an item that is not a bag", function()
            sbz_ui.register_equipment("zz:jet", (recorder()))
            put(2, "zz:jet")

            assert.not_nil(take(2))
        end)
    end)

    describe("hooks", function()
        before_each(function()
            env.join(player)
        end)

        it("passes the player, the stack and the slot to can_equip", function()
            local seen
            sbz_ui.register_equipment(
                "zz:jet",
                (
                    recorder {
                        can_equip = function(p, stack, info)
                            seen = { player = p, name = stack:get_name(), info = info }
                            return true
                        end,
                    }
                )
            )

            put(3, "zz:jet")

            assert.equal(player, seen.player)
            assert.equal("zz:jet", seen.name)
            assert.same({ list = "equipment3", index = 3, kind = "utility" }, seen.info)
        end)

        it("refuses an item when can_equip returns false", function()
            sbz_ui.register_equipment("zz:jet", (recorder { can_equip = function() return false end }))

            assert.is_false(put(1, "zz:jet"))
            assert.is_true(worn(1):is_empty())
        end)

        it("accepts an item when can_equip returns nothing", function()
            sbz_ui.register_equipment("zz:jet", (recorder { can_equip = function() end }))

            assert.is_true(put(1, "zz:jet"))
        end)

        it("refuses an item whose can_equip raises", function()
            sbz_ui.register_equipment("zz:jet", (recorder { can_equip = function() error("boom") end }))

            assert.is_false(put(1, "zz:jet"))
        end)

        it("logs the error when can_equip raises", function()
            sbz_ui.register_equipment("zz:jet", (recorder { can_equip = function() error("kaboom") end }))

            put(1, "zz:jet")

            assert.matches("kaboom", env.log_matches("error", "can_equip failed"))
        end)

        it("names the item and the list in the can_equip error", function()
            sbz_ui.register_equipment("zz:jet", (recorder { can_equip = function() error("kaboom") end }))

            put(1, "zz:jet")

            local text = env.log_matches("error", "can_equip failed")
            assert.matches("zz:jet", text, 1, true)
            assert.matches("equipment1", text, 1, true)
        end)

        it("logs nothing when can_equip refuses without raising", function()
            sbz_ui.register_equipment("zz:jet", (recorder { can_equip = function() return false end }))

            put(1, "zz:jet")

            assert.is_nil(env.log_matches("error", "can_equip failed"))
        end)

        it("lets can_equip refuse single slots, for puts and for moves", function()
            sbz_ui.register_equipment(
                "zz:jet",
                (recorder { can_equip = function(_, _, info) return info.index ~= 2 end })
            )
            put(1, "zz:jet")

            assert.is_false(put(2, "zz:jet"))
            assert.is_false(move(1, 2))
            assert.is_true(move(1, 3))
        end)

        it("checks the item that a swap sends back, too", function()
            sbz_ui.register_equipment(
                "zz:jet",
                (recorder { can_equip = function(_, _, info) return info.index ~= 2 end })
            )
            put(1, "zz:jet")
            put(2, "sbz_ui:portable_storinator_1row")

            -- The bag may go to slot 1, but the jet it displaces would land in slot 2.
            assert.is_false(move(2, 1))
            assert.equal("zz:jet", worn(1):get_name())
            assert.equal("sbz_ui:portable_storinator_1row", worn(2):get_name())
        end)

        it("refuses moves onto the same slot and onto non-slot lists", function()
            put(1, "sbz_ui:portable_storinator_1row")

            assert.equal(0, cb().allow_move(inv(), "equipment1", 1, "equipment1", 1, 1, player))
            assert.equal(0, cb().allow_move(inv(), "equipment1", 1, "main", 1, 1, player))
            assert.equal(0, cb().allow_move(inv(), "main", 1, "equipment1", 1, 1, player))
        end)

        it("runs on_equip when an item is put in, with no reason flag", function()
            local def, calls = recorder()
            sbz_ui.register_equipment("zz:jet", def)

            put(2, "zz:jet")

            assert.equal(1, #calls)
            assert.equal("on_equip", calls[1].hook)
            assert.same({ list = "equipment2", index = 2, kind = "utility" }, calls[1].info)
        end)

        it("runs on_unequip when an item is taken out, with no reason flag", function()
            local def, calls = recorder()
            sbz_ui.register_equipment("zz:jet", def)
            put(2, "zz:jet")

            take(2)

            assert.equal(2, #calls)
            assert.equal("on_unequip", calls[2].hook)
            assert.same({ list = "equipment2", index = 2, kind = "utility" }, calls[2].info)
        end)

        it("runs no hooks when worn items only move", function()
            local def, calls = recorder()
            sbz_ui.register_equipment("zz:jet", def)
            put(1, "zz:jet")

            move(1, 4)

            assert.equal(1, #calls)
        end)

        it("passes the stack that is worn to on_equip", function()
            local got
            local def = recorder {
                on_equip = function(_, stack)
                    got = stack
                end,
            }
            sbz_ui.register_equipment("zz:jet", def)
            local stack = ItemStack("zz:jet 1 250")

            put(1, stack)

            assert.equal(250, got:get_wear())
        end)

        it("calls hooks for storage items too", function()
            local seen = {}
            sbz_ui.register_equipment("zz:bag", {
                kind = "storage",
                capacity = 4,
                item = { description = "Bag" },
                on_equip = function(_, _, info)
                    seen[#seen + 1] = info.kind
                end,
            })

            put(1, "zz:bag")

            assert.same({ "storage" }, seen)
        end)

        it("logs a failing on_equip and keeps the item worn", function()
            sbz_ui.register_equipment("zz:jet", (recorder { on_equip = function() error("boom") end }))

            assert.is_true(put(1, "zz:jet"))

            assert.equal("zz:jet", worn(1):get_name())
            assert.is_true(error_logged("equipment hook on_equip failed"))
        end)

        it("logs a failing on_unequip and still lets the item go", function()
            sbz_ui.register_equipment("zz:jet", (recorder { on_unequip = function() error("boom") end }))
            put(1, "zz:jet")

            assert.not_nil(take(1))

            assert.is_true(worn(1):is_empty())
            assert.is_true(error_logged("equipment hook on_unequip failed"))
        end)

        it("includes the error text in the log line", function()
            sbz_ui.register_equipment("zz:jet", (recorder { on_equip = function() error("kaboom", 0) end }))

            put(1, "zz:jet")

            assert.matches("kaboom", env.log_matches("error", "on_equip failed"))
        end)

        it("logs a failing on_step and keeps stepping other items", function()
            local stepped = 0
            sbz_ui.register_equipment("zz:bad", (recorder { on_step = function() error("boom") end }))
            sbz_ui.register_equipment("zz:good", (recorder {
                on_step = function()
                    stepped = stepped + 1
                end,
            }))
            put(1, "zz:bad")
            put(2, "zz:good")

            env.step(0.1)

            assert.equal(1, stepped)
            assert.is_true(error_logged("equipment on_step failed"))
        end)

        it("steps worn items with the player, the stack and dtime", function()
            local seen
            sbz_ui.register_equipment("zz:jet", (recorder {
                on_step = function(p, stack, dtime)
                    seen = { player = p, name = stack:get_name(), dtime = dtime }
                end,
            }))
            put(1, "zz:jet")

            env.step(0.25)

            assert.same({ player = player, name = "zz:jet", dtime = 0.25 }, seen)
        end)

        it("does not step items that are not worn", function()
            local stepped = 0
            sbz_ui.register_equipment("zz:jet", (recorder {
                on_step = function()
                    stepped = stepped + 1
                end,
            }))
            pinv():set_stack("main", 1, "zz:jet")

            env.step(0.1)

            assert.equal(0, stepped)
        end)

        it("does not step a player's gear while the player is dead", function()
            local stepped = 0
            sbz_ui.register_equipment("zz:jet", (recorder {
                on_step = function()
                    stepped = stepped + 1
                end,
            }))
            put(1, "zz:jet")
            env.die(player)

            env.step(0.1)
            env.respawn(player)
            env.step(0.1)

            assert.equal(1, stepped)
        end)
    end)

    describe("EquipmentInfo reasons", function()
        local def, calls

        local function last()
            return calls[#calls]
        end

        before_each(function()
            def, calls = recorder()
            sbz_ui.register_equipment("zz:jet", def)
            env.join(player)
            put(2, "zz:jet")
        end)

        it("flags joined when saved gear is applied on join", function()
            env.leave(player)
            local before = #calls

            env.join(player)

            assert.equal(before + 1, #calls)
            assert.equal("on_equip", last().hook)
            assert.same({ list = "equipment2", index = 2, kind = "utility", joined = true }, last().info)
        end)

        it("flags left when a player leaves", function()
            env.leave(player)

            assert.equal("on_unequip", last().hook)
            assert.same({ list = "equipment2", index = 2, kind = "utility", left = true }, last().info)
        end)

        it("flags died on death and respawned on respawn", function()
            env.die(player)
            assert.equal("on_unequip", last().hook)
            assert.same({ list = "equipment2", index = 2, kind = "utility", died = true }, last().info)

            env.respawn(player)
            assert.equal("on_equip", last().hook)
            assert.same({ list = "equipment2", index = 2, kind = "utility", respawned = true }, last().info)
        end)

        it("flags toggled when the player switches an item off and on", function()
            sbz_ui.equipment.toggle_slot(player, "equipment2")
            assert.equal("on_unequip", last().hook)
            assert.same({ list = "equipment2", index = 2, kind = "utility", toggled = true }, last().info)

            sbz_ui.equipment.toggle_slot(player, "equipment2")
            assert.equal("on_equip", last().hook)
            assert.same({ list = "equipment2", index = 2, kind = "utility", toggled = true }, last().info)
        end)

        it("flags removed when collect_equipment takes the gear", function()
            sbz_ui.collect_equipment(player)

            assert.equal("on_unequip", last().hook)
            assert.same({ list = "equipment2", index = 2, kind = "utility", removed = true }, last().info)
        end)

        it("does not unequip twice when a dead player leaves", function()
            env.die(player)
            local before = #calls

            env.leave(player)

            assert.equal(before, #calls)
        end)

        it("does not unequip twice when a player dies again before respawning", function()
            env.die(player)
            local before = #calls

            env.die(player)

            assert.equal(before, #calls)
        end)

        it("does not equip on respawn when the player did not die", function()
            local before = #calls

            env.respawn(player)

            assert.equal(before, #calls)
        end)

        it("treats a rejoin after death as a fresh join", function()
            env.die(player)
            env.leave(player)
            local before = #calls

            env.join(player)
            env.die(player)

            assert.equal("on_equip", calls[before + 1].hook)
            assert.is_true(calls[before + 1].info.joined)
            assert.equal("on_unequip", last().hook)
            assert.is_true(last().info.died)
        end)

        it("fires no hook for a player that is not joined", function()
            local bob = env.add_player("bob")
            local before = #calls

            env.die(bob)
            env.respawn(bob)

            assert.equal(before, #calls)
        end)
    end)

    describe("utility items", function()
        local def, calls

        local function toggle(i)
            return sbz_ui.equipment.toggle_slot(player, "equipment" .. i)
        end

        before_each(function()
            def, calls = recorder()
            sbz_ui.register_equipment("zz:jet", def)
            env.join(player)
            put(1, "zz:jet")
        end)

        it("switches off, then on again, keeping the state in the stack meta", function()
            assert.is_true(toggle(1))
            assert.is_true(sbz_ui.equipment.is_disabled(worn(1)))
            assert.equal("zz:jet", worn(1):get_name())

            assert.is_true(toggle(1))
            assert.is_false(sbz_ui.equipment.is_disabled(worn(1)))
        end)

        it("runs on_unequip when switched off and on_equip when switched on", function()
            toggle(1)
            toggle(1)

            assert.same({ "on_equip", "on_unequip", "on_equip" }, {
                calls[1].hook,
                calls[2].hook,
                calls[3].hook,
            })
        end)

        it("saves the switched-off state", function()
            toggle(1)

            local saved = core.deserialize(player:get_meta():get_string("sbz_ui:equipment"))

            assert.matches("sbz_ui:disabled", saved[1])
        end)

        it("keeps an item switched off across leave and join, without applying it", function()
            toggle(1)
            env.leave(player)
            local before = #calls

            env.join(player)

            assert.is_true(sbz_ui.equipment.is_disabled(worn(1)))
            assert.equal(before, #calls)
        end)

        it("does not unequip a switched-off item on leave, death or removal", function()
            toggle(1)
            local before = #calls

            env.die(player)
            env.respawn(player)
            env.leave(player)
            env.join(player)
            sbz_ui.collect_equipment(player)

            assert.equal(before, #calls)
        end)

        it("does not unequip a switched-off item when it is taken out", function()
            toggle(1)
            local before = #calls

            take(1)

            assert.equal(before, #calls)
        end)

        it("does not step a switched-off item", function()
            local stepped = 0
            sbz_ui.register_equipment("zz:fan", (recorder {
                on_step = function()
                    stepped = stepped + 1
                end,
            }))
            put(2, "zz:fan")
            toggle(2)

            env.step(0.1)

            assert.equal(0, stepped)
        end)

        it("switches an item on when it is equipped", function()
            take(1)
            local off = ItemStack("zz:jet")
            off:get_meta():set_string("sbz_ui:disabled", "1")
            local before = #calls

            put(1, off)

            assert.is_false(sbz_ui.equipment.is_disabled(worn(1)))
            assert.equal("on_equip", calls[before + 1].hook)
        end)

        it("cannot be toggled when toggleable is false", function()
            sbz_ui.register_equipment("zz:fixed", (recorder { toggleable = false }))
            put(2, "zz:fixed")

            assert.is_false(toggle(2))
            assert.is_false(sbz_ui.equipment.is_disabled(worn(2)))
        end)

        it("cannot toggle storage or empty slots", function()
            put(3, "sbz_ui:portable_storinator_1row")

            assert.is_false(toggle(3))
            assert.is_false(toggle(4))
            assert.is_false(sbz_ui.equipment.is_disabled(worn(3)))
        end)

        it("ignores slot names that are not equipment slots", function()
            assert.is_false(sbz_ui.equipment.toggle_slot(player, "main"))
            assert.is_false(sbz_ui.equipment.toggle_slot(player, "equipment5"))
        end)
    end)

    describe("collect_equipment", function()
        before_each(function()
            env.join(player)
        end)

        it("returns nothing for a player without worn gear or without an inventory", function()
            assert.same({}, sbz_ui.collect_equipment(player))
            assert.same({}, sbz_ui.collect_equipment(env.add_player("bob")))
        end)

        it("returns every worn item in slot order and empties the slots", function()
            put(3, "sbz_ui:portable_storinator_2row")
            put(1, "sbz_ui:portable_storinator_1row")

            local out = sbz_ui.collect_equipment(player)

            assert.equal(2, #out)
            assert.equal("sbz_ui:portable_storinator_1row", out[1]:get_name())
            assert.equal("sbz_ui:portable_storinator_2row", out[2]:get_name())
            for i = 1, 4 do
                assert.is_true(worn(i):is_empty())
            end
        end)

        it("packs the contents into each returned bag and removes the live lists", function()
            put(1, "sbz_ui:portable_storinator_1row")
            local id = bag_id(worn(1))
            pinv():set_stack("sbz_ui_bag_" .. id, 2, "default:stone 9")

            local out = sbz_ui.collect_equipment(player)

            -- Contents travel inside the bag, not also as loose items.
            assert.equal(1, #out)
            assert.equal(id, bag_id(out[1]))
            assert.not_equal("", out[1]:get_meta():get_string("sbz_ui:bag_contents"))
            assert.equal(0, pinv():get_size("sbz_ui_bag_" .. id))
        end)

        it("returns the packed bag to full strength when it is worn again", function()
            put(1, "sbz_ui:portable_storinator_1row")
            local id = bag_id(worn(1))
            pinv():set_stack("sbz_ui_bag_" .. id, 2, "default:stone 9")
            local out = sbz_ui.collect_equipment(player)

            put(2, out[1])

            assert.equal("default:stone 9", pinv():get_stack("sbz_ui_bag_" .. id, 2):to_string())
        end)

        it("hands over the contents as loose items when the pack would be too large", function()
            put(1, "sbz_ui:portable_storinator_1row")
            local id = bag_id(worn(1))
            local heavy = ItemStack("default:stone")
            heavy:get_meta():set_string("junk", string.rep("x", 70000))
            pinv():set_stack("sbz_ui_bag_" .. id, 1, heavy)
            pinv():set_stack("sbz_ui_bag_" .. id, 2, "default:dirt 4")

            local out = sbz_ui.collect_equipment(player)

            assert.equal(3, #out)
            assert.equal("sbz_ui:portable_storinator_1row", out[1]:get_name())
            assert.equal("", out[1]:get_meta():get_string("sbz_ui:bag_contents"))
            assert.equal("default:stone", out[2]:get_name())
            assert.equal("default:dirt 4", out[3]:to_string())
            assert.equal(0, pinv():get_size("sbz_ui_bag_" .. id))
        end)

        it("also returns the items of bag lists that no worn item owns", function()
            pinv():set_size("sbz_ui_bag_feedbeef", 8)
            pinv():set_stack("sbz_ui_bag_feedbeef", 5, "default:dirt 2")

            local out = sbz_ui.collect_equipment(player)

            assert.equal(1, #out)
            assert.equal("default:dirt 2", out[1]:to_string())
            assert.equal(0, pinv():get_size("sbz_ui_bag_feedbeef"))
        end)

        it("leaves the player's other lists alone", function()
            put(1, "sbz_ui:portable_storinator_1row")
            pinv():set_stack("main", 1, "default:stone 3")

            sbz_ui.collect_equipment(player)

            assert.equal("default:stone 3", pinv():get_stack("main", 1):to_string())
        end)

        it("clears the saved gear", function()
            put(1, "sbz_ui:portable_storinator_1row")
            assert.not_equal("", player:get_meta():get_string("sbz_ui:equipment"))

            sbz_ui.collect_equipment(player)

            assert.equal("", player:get_meta():get_string("sbz_ui:equipment"))
        end)

        it("reports that every slot was emptied", function()
            put(1, "sbz_ui:portable_storinator_1row")
            local seen = {}
            sbz_ui.equipment.register_on_changed(function(_, slot)
                seen[#seen + 1] = slot
            end)

            sbz_ui.collect_equipment(player)

            assert.same({ "all" }, seen)
        end)

        it("reports the changes of puts, takes and moves", function()
            local seen = {}
            sbz_ui.equipment.register_on_changed(function(_, slot)
                seen[#seen + 1] = slot or "none"
            end)

            put(1, "sbz_ui:portable_storinator_1row")
            move(1, 2)
            take(2)

            assert.same({ "none", "none", 2 }, seen)
        end)
    end)

    describe("dying", function()
        local def, calls

        before_each(function()
            def, calls = recorder()
            sbz_ui.register_equipment("zz:jet", def)
            env.join(player)
            put(1, "sbz_ui:portable_storinator_1row")
            put(2, "zz:jet")
            player:set_pos({ x = 4, y = 5, z = 6 })
        end)

        it("keeps worn gear by default", function()
            env.die(player)

            assert.equal(0, #env.drops)
            assert.equal("sbz_ui:portable_storinator_1row", worn(1):get_name())
            assert.equal("zz:jet", worn(2):get_name())
        end)

        it("keeps the contents of worn bags by default", function()
            local list = bag_list(worn(1))
            pinv():set_stack(list, 1, "default:stone 2")

            env.die(player)

            assert.equal("default:stone 2", pinv():get_stack(list, 1):to_string())
        end)

        it("drops every worn item where the player died when configured", function()
            sbz_ui.config.drop_equipment_on_death = true

            env.die(player)

            assert.equal(2, #env.drops)
            local names = { env.drops[1].stack:get_name(), env.drops[2].stack:get_name() }
            assert.same({ "sbz_ui:portable_storinator_1row", "zz:jet" }, names)
            for _, drop in ipairs(env.drops) do
                assert.equal(player, drop.dropper)
                assert.same({ x = 4, y = 5, z = 6 }, drop.pos)
            end
            for i = 1, 4 do
                assert.is_true(worn(i):is_empty())
            end
        end)

        it("drops the bag contents packed into the dropped stack", function()
            sbz_ui.config.drop_equipment_on_death = true
            local id = bag_id(worn(1))
            pinv():set_stack("sbz_ui_bag_" .. id, 1, "default:stone 2")

            env.die(player)

            local dropped = env.drops[1].stack
            assert.not_equal("", dropped:get_meta():get_string("sbz_ui:bag_contents"))
            assert.equal(0, pinv():get_size("sbz_ui_bag_" .. id))
        end)

        it("calls on_unequip with removed, not died, when it drops the gear", function()
            sbz_ui.config.drop_equipment_on_death = true
            local before = #calls

            env.die(player)

            assert.equal(before + 1, #calls)
            assert.is_true(calls[#calls].info.removed)
            assert.is_nil(calls[#calls].info.died)
        end)

        it("drops nothing twice and applies nothing on respawn after dropping", function()
            sbz_ui.config.drop_equipment_on_death = true
            env.die(player)
            local before = #calls

            env.die(player)
            env.respawn(player)

            assert.equal(2, #env.drops)
            assert.equal(before, #calls)
        end)

        it("forgets dropped gear across a rejoin", function()
            sbz_ui.config.drop_equipment_on_death = true
            env.die(player)
            env.leave(player)

            env.join(player)

            for i = 1, 4 do
                assert.is_true(worn(i):is_empty())
            end
        end)

        it("does nothing for a player that has no equipment inventory", function()
            sbz_ui.config.drop_equipment_on_death = true
            local bob = env.add_player("bob")

            env.die(bob)

            assert.equal(0, #env.drops)
        end)
    end)

    describe("storinators in contents lists", function()
        local function main_move(to_list, from_index)
            return env.allow_inventory_action(player, "move", pinv(), {
                from_list = "main",
                from_index = from_index or 1,
                to_list = to_list,
                to_index = 1,
                count = 1,
            })
        end

        before_each(function()
            env.join(player)
            put(1, "sbz_ui:portable_storinator_1row")
            pinv():set_stack("main", 1, "sbz_ui:portable_storinator_2row")
            pinv():set_stack("main", 2, "default:stone")
        end)

        it("refuses to move a storinator into a bag's contents list", function()
            assert.equal(0, main_move(bag_list(worn(1))))
        end)

        it("refuses it for a list of a bag that is not worn, too", function()
            assert.equal(0, main_move("sbz_ui_bag_deadbeef"))
        end)

        it("refuses a bagslots item of another mod", function()
            core.register_tool("other:pack", { description = "Pack", groups = { bagslots = 4 } })
            pinv():set_stack("main", 3, "other:pack")

            assert.equal(0, main_move(bag_list(worn(1)), 3))
        end)

        it("refuses to put a storinator into a bag list", function()
            local result = env.allow_inventory_action(player, "put", pinv(), {
                listname = bag_list(worn(1)),
                index = 1,
                stack = ItemStack("sbz_ui:portable_storinator_1row"),
            })

            assert.equal(0, result)
        end)

        it("lets other items into a bag's contents list", function()
            assert.equal(1, main_move(bag_list(worn(1)), 2))

            local put_result = env.allow_inventory_action(player, "put", pinv(), {
                listname = bag_list(worn(1)),
                index = 1,
                stack = ItemStack("default:stone 5"),
            })
            assert.equal(5, put_result)
        end)

        it("lets a storinator move between ordinary lists", function()
            assert.equal(1, main_move("main", 1))
            assert.equal(1, main_move("craft", 1))
        end)

        it("lets a storinator leave a contents list", function()
            -- Only possible through old data; getting it out must not be blocked.
            pinv():set_stack(bag_list(worn(1)), 1, "sbz_ui:portable_storinator_1row")

            local result = env.allow_inventory_action(player, "move", pinv(), {
                from_list = bag_list(worn(1)),
                from_index = 1,
                to_list = "main",
                to_index = 3,
                count = 1,
            })

            assert.equal(1, result)
        end)

        it("lets items be taken from a contents list", function()
            local result = env.allow_inventory_action(player, "take", pinv(), {
                listname = bag_list(worn(1)),
                index = 1,
                stack = ItemStack("default:stone 3"),
            })

            assert.equal(3, result)
        end)

        it("refuses put and take actions that carry no stack", function()
            assert.equal(0, env.allow_inventory_action(player, "put", pinv(), { listname = "main", index = 1 }))
            assert.equal(0, env.allow_inventory_action(player, "take", pinv(), { stack = ItemStack("default:stone") }))
        end)
    end)

    describe("persistence", function()
        local function rejoin()
            env.leave(player)
            env.join(player)
        end

        before_each(function()
            env.join(player)
        end)

        it("restores worn gear into the same slots after leave and join", function()
            put(1, "sbz_ui:portable_storinator_1row")
            put(3, "sbz_ui:portable_storinator_2row")

            rejoin()

            assert.equal("sbz_ui:portable_storinator_1row", worn(1):get_name())
            assert.is_true(worn(2):is_empty())
            assert.equal("sbz_ui:portable_storinator_2row", worn(3):get_name())
            assert.is_true(worn(4):is_empty())
        end)

        it("restores ids and contents", function()
            put(2, "sbz_ui:portable_storinator_1row")
            local id = bag_id(worn(2))
            pinv():set_stack("sbz_ui_bag_" .. id, 6, "default:stone 12")

            rejoin()

            assert.equal(id, bag_id(worn(2)))
            assert.equal("default:stone 12", pinv():get_stack("sbz_ui_bag_" .. id, 6):to_string())
            assert.equal(8, pinv():get_size("sbz_ui_bag_" .. id))
        end)

        it("restores wear and stack meta", function()
            local stack = ItemStack("sbz_ui:portable_storinator_1row 1 777")
            stack:get_meta():set_string("note", "kept")
            put(1, stack)

            rejoin()

            assert.equal(777, worn(1):get_wear())
            assert.equal("kept", worn(1):get_meta():get_string("note"))
        end)

        it("saves on put, move and take", function()
            local function saved()
                local raw = player:get_meta():get_string("sbz_ui:equipment")
                return core.deserialize(raw ~= "" and raw or "return {}")
            end

            put(1, "sbz_ui:portable_storinator_1row")
            assert.not_nil(saved()[1])

            move(1, 2)
            assert.is_nil(saved()[1])
            assert.not_nil(saved()[2])

            take(2)
            assert.is_nil(next(saved()))
            assert.equal("", player:get_meta():get_string("sbz_ui:equipment"))
        end)

        it("gives an empty player four empty slots", function()
            rejoin()

            for i = 1, 4 do
                assert.equal(1, inv():get_size("equipment" .. i))
                assert.is_true(worn(i):is_empty())
            end
        end)

        it("returns saved items that are no longer registered and forgets them", function()
            player:get_meta():set_string("sbz_ui:equipment", core.serialize { [2] = "zz:gone 1" })

            rejoin()

            assert.is_true(worn(2):is_empty())
            assert.is_true(pinv():contains_item("main", "zz:gone"))
            assert.equal("", player:get_meta():get_string("sbz_ui:equipment"))
        end)

        it("creates a missing contents list without a warning", function()
            put(1, "sbz_ui:portable_storinator_1row")
            local id = bag_id(worn(1))
            pinv():set_size("sbz_ui_bag_" .. id, 0)

            rejoin()

            assert.equal(8, pinv():get_size("sbz_ui_bag_" .. id))
            assert.is_nil(env.log_matches("warning", "repairing"))
        end)

        it("resizes a contents list that disagrees with the capacity and warns", function()
            put(1, "sbz_ui:portable_storinator_1row")
            local list = bag_list(worn(1))
            pinv():set_size(list, 4)

            rejoin()

            assert.equal(8, pinv():get_size(list))
            assert.matches("repairing equipment slot 1 of alice", env.log_matches("warning", "repairing"))
        end)

        it("returns the overflow of a list that is too large", function()
            put(1, "sbz_ui:portable_storinator_1row")
            local list = bag_list(worn(1))
            pinv():set_size(list, 12)
            pinv():set_stack(list, 3, "default:stone")
            pinv():set_stack(list, 9, "default:gravel")
            pinv():set_stack(list, 11, "default:dirt 2")

            rejoin()

            assert.equal(8, pinv():get_size(list))
            assert.equal("default:stone", pinv():get_stack(list, 3):to_string())
            assert.is_true(pinv():contains_item("main", "default:gravel"))
            assert.is_true(pinv():contains_item("main", "default:dirt 2"))
        end)

        it("drops returned items at the player's feet when main is full", function()
            for i = 1, pinv():get_size("main") do
                pinv():set_stack("main", i, "default:stone 99")
            end
            player:set_pos({ x = 1, y = 2, z = 3 })
            player:get_meta():set_string("sbz_ui:equipment", core.serialize { [2] = "zz:gone 1" })

            rejoin()

            assert.equal(1, #env.drops)
            assert.equal("zz:gone", env.drops[1].stack:get_name())
            assert.same({ x = 1, y = 2, z = 3 }, env.drops[1].pos)
        end)

        it("returns the contents of orphaned bag lists and removes them", function()
            pinv():set_size("sbz_ui_bag_deadbeef", 8)
            pinv():set_stack("sbz_ui_bag_deadbeef", 2, "default:dirt 3")

            rejoin()

            assert.equal(0, pinv():get_size("sbz_ui_bag_deadbeef"))
            assert.is_true(pinv():contains_item("main", "default:dirt 3"))
            assert.matches("orphaned storage sbz_ui_bag_deadbeef", env.log_matches("warning", "orphaned"))
        end)

        it("keeps the lists of worn bags when sweeping orphans", function()
            put(1, "sbz_ui:portable_storinator_1row")
            local list = bag_list(worn(1))
            pinv():set_stack(list, 1, "default:stone")
            pinv():set_size("sbz_ui_bag_deadbeef", 8)

            rejoin()

            assert.equal("default:stone", pinv():get_stack(list, 1):to_string())
            assert.is_nil(env.log_matches("warning", "orphaned storage " .. list))
        end)

        it("prefers a live list over stale packed data on a worn bag", function()
            put(1, "sbz_ui:portable_storinator_1row")
            local stack = worn(1)
            local list = bag_list(stack)
            pinv():set_stack(list, 1, "default:stone")
            stack:get_meta():set_string(
                "sbz_ui:bag_contents",
                core.encode_base64(core.compress(core.serialize { [1] = "default:dirt" }, "deflate"))
            )
            inv():set_stack("equipment1", 1, stack)
            sbz_ui.equipment.save_equipment_metadata(player, inv())

            rejoin()

            assert.equal("default:stone", pinv():get_stack(list, 1):to_string())
            assert.equal("", worn(1):get_meta():get_string("sbz_ui:bag_contents"))
        end)

        it("is per player", function()
            local bob = env.add_player("bob")
            env.join(bob)
            put(1, "sbz_ui:portable_storinator_1row")

            assert.is_true(env.detached.bob_equipment:get_stack("equipment1", 1):is_empty())
        end)

        it("removes the detached inventory on leave", function()
            env.leave(player)

            assert.is_nil(env.detached.alice_equipment)
        end)
    end)
end)
