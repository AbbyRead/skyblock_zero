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

    pending("TODO: trash slot is only drawn in the window when can_use_trash is true")
    pending("TODO: the slot is shared, so nothing can be taken back out of it")
end)
