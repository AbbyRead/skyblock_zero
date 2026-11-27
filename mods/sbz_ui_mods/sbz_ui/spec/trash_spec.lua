-- Trash slot: deletes a stack of items dropped into it (docs/FEATURES.md).

describe("trash slot", function()
    it("deletes whatever is put into it and plays a sound", function()
        local env = sbz_env.load()
        core.register_craftitem("zz:junk", { description = "Junk" })
        local player = env.add_player("alice")
        local trash = env.detached.trash
        trash:set_stack("main", 1, "zz:junk 20")

        trash.callbacks.on_put(trash, "main", 1, ItemStack("zz:junk 20"), player)

        assert.is_true(trash:get_stack("main", 1):is_empty())
        assert.is_true(table.indexof(env.sounds, "trash_remix") > 0)
    end)

    describe("can_use_trash", function()
        it("is on for everyone by default", function()
            local env = sbz_env.load()
            assert.is_true(sbz_ui.can_use_trash(env.add_player("alice")))
        end)

        it("is limited to creative or give players when sbz_ui_enable_trash_slot is off", function()
            local env = sbz_env.load { settings = { sbz_ui_enable_trash_slot = false } }
            local plain = env.add_player("plain")
            local creative = env.add_player("creative", { creative = true })
            local giver = env.add_player("giver", { privs = { give = true } })

            assert.is_false(sbz_ui.can_use_trash(plain))
            assert.is_true(sbz_ui.can_use_trash(creative))
            assert.is_true(sbz_ui.can_use_trash(giver))
        end)
    end)

    describe("in the craft page", function()
        local function trash_lists(env, player)
            local tree = sbz_ui.pages.craft.build(player, sbz_ui.get_context(player), sbz_ui.get_style(player))
            return sbz_env.widgets.query(tree, { inventory_location = "detached:trash" })
        end

        it("is drawn for a player who can use it", function()
            local env = sbz_env.load()
            local lists = trash_lists(env, env.add_player("alice"))

            assert.equal(1, #lists)
            assert.equal("main", lists[1].list_name)
        end)

        it("is left out when can_use_trash is false", function()
            local env = sbz_env.load { settings = { sbz_ui_enable_trash_slot = false } }

            assert.equal(0, #trash_lists(env, env.add_player("plain")))
            assert.equal(1, #trash_lists(env, env.add_player("giver", { privs = { give = true } })))
        end)
    end)

    describe("the shared inventory", function()
        it("is one single-slot list used by every player", function()
            local env = sbz_env.load()

            assert.equal(1, env.detached.trash:get_size("main"))
        end)

        it("stays empty after each put, so nothing can be taken back", function()
            local env = sbz_env.load()
            core.register_craftitem("zz:junk", { description = "Junk" })
            local alice, bob = env.add_player("alice"), env.add_player("bob")
            local trash = env.detached.trash

            for _, player in ipairs { alice, bob, alice } do
                trash:set_stack("main", 1, "zz:junk 5")
                trash.callbacks.on_put(trash, "main", 1, ItemStack("zz:junk 5"), player)
                assert.is_true(trash:get_stack("main", 1):is_empty())
            end
        end)

        it("clears without a sound when the engine passes no player", function()
            local env = sbz_env.load()
            local trash = env.detached.trash
            trash:set_stack("main", 1, "default:dirt")

            trash.callbacks.on_put(trash, "main", 1, ItemStack("default:dirt"), nil)

            assert.is_true(trash:get_stack("main", 1):is_empty())
            assert.same({}, env.sounds)
        end)

        it("defines no allow_take or allow_put, leaving the engine defaults", function()
            local env = sbz_env.load()

            assert.is_nil(env.detached.trash.callbacks.allow_put)
            assert.is_nil(env.detached.trash.callbacks.allow_take)
        end)
    end)
end)
