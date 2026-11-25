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

    pending("TODO: storage contents live in the player's sbz_ui_bag_<id> list and follow the item between slots")
    pending("TODO: taking a worn bag packs its contents into the stack; refused when too large")
    pending("TODO: can_equip / on_equip / on_unequip hooks run via pcall, bad hooks only log an error")
    pending("TODO: hooks get joined / left / died / respawned / toggled / removed in EquipmentInfo")
    pending("TODO: utility items toggle on and off unless toggleable = false (NOT FULLY IMPLEMENTED upstream)")
    pending("TODO: collect_equipment removes worn items and returns them with contents packed")
    pending("TODO: drop_equipment_on_death drops gear on death; otherwise it is kept")
    pending("TODO: storinators cannot be placed into any storinator contents list")
    pending("TODO: worn gear persists across leave and join (player meta)")
end)
