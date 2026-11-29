-- Small shared helpers: permissions, text, sounds and the default palette (shared/util.lua).

describe("util", function()
    local env, player

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice")
    end)

    describe("can_give", function()
        it("needs the give privilege or creative mode", function()
            local giver = env.add_player("giver", { privs = { give = true } })
            local creative = env.add_player("creative", { creative = true })

            assert.is_falsy(sbz_ui.can_give(player))
            assert.is_truthy(sbz_ui.can_give(giver))
            assert.is_truthy(sbz_ui.can_give(creative))
        end)
    end)

    describe("clear inventory", function()
        it("is for creative players only", function()
            local creative = env.add_player("creative", { creative = true })

            assert.is_falsy(sbz_ui.can_clear_inventory(player))
            assert.is_truthy(sbz_ui.can_clear_inventory(creative))
        end)

        it("is off for everyone when sbz_ui_enable_clear_inventory is false", function()
            local off = sbz_env.load { settings = { sbz_ui_enable_clear_inventory = false } }
            local creative = off.add_player("creative", { creative = true })

            assert.is_falsy(sbz_ui.can_clear_inventory(creative))
        end)

        it("empties the main list, tells the player and plays a sound", function()
            player:get_inventory():set_stack("main", 3, "zz:a 5")

            sbz_ui.clear_inventory(player)

            assert.is_true(player:get_inventory():is_empty("main"))
            assert.equal("alice", env.chat[1].to)
            assert.equal("Inventory cleared!", env.chat[1].text)
            assert.is_true(table.indexof(env.sounds, "trash_all_remix") > 0)
        end)

        it("leaves the other lists alone", function()
            player:get_inventory():set_stack("craft", 1, "zz:a 5")

            sbz_ui.clear_inventory(player)

            assert.equal("zz:a 5", player:get_inventory():get_stack("craft", 1):to_string())
        end)

        it("is also a tab button, shown only when allowed", function()
            local creative = env.add_player("creative", { creative = true })
            local button
            for _, def in ipairs(sbz_ui.buttons) do
                if def.name == "clear_inventory" then button = def end
            end

            assert.is_not_nil(button)
            assert.equal(sbz_ui.clear_inventory, button.on_event)
            assert.is_falsy(button.condition(player))
            assert.is_truthy(button.condition(creative))
        end)
    end)

    describe("can_use_home_buttons", function()
        it("is false without a player", function()
            assert.is_false(sbz_ui.can_use_home_buttons(nil))
        end)

        it("is off unless sbz_ui_enable_home_set_go_buttons is on", function()
            assert.is_false(sbz_ui.can_use_home_buttons(player))
        end)

        it("is on for everyone when enabled", function()
            local on = sbz_env.load { settings = { sbz_ui_enable_home_set_go_buttons = true } }

            assert.is_true(sbz_ui.can_use_home_buttons(on.add_player("alice")))
        end)

        it("is limited to creative players when sbz_ui_require_creative_home_set_go is on", function()
            local on = sbz_env.load {
                settings = { sbz_ui_enable_home_set_go_buttons = true, sbz_ui_require_creative_home_set_go = true },
            }

            assert.is_falsy(sbz_ui.can_use_home_buttons(on.add_player("plain")))
            assert.is_truthy(sbz_ui.can_use_home_buttons(on.add_player("creative", { creative = true })))
        end)

        it("ignores the creative requirement while the buttons are off", function()
            local off = sbz_env.load { settings = { sbz_ui_require_creative_home_set_go = true } }

            assert.is_false(sbz_ui.can_use_home_buttons(off.add_player("creative", { creative = true })))
        end)
    end)

    describe("plain_text", function()
        it("strips escape sequences", function()
            assert.equal("Red text", sbz_ui.plain_text(player, "\27(c@#ff0000)Red text\27(c@#ffffff)"))
        end)

        it("passes plain text through", function()
            assert.equal("Hello", sbz_ui.plain_text(player, "Hello"))
        end)
    end)

    describe("UTF-8 text helpers", function()
        local E_ACUTE = "\195\169" -- 2 bytes
        local EURO = "\226\130\172" -- 3 bytes
        local WOK = "\240\159\141\179" -- 4 bytes

        it("counts characters, not bytes", function()
            assert.equal(0, sbz_ui.text_length(""))
            assert.equal(5, sbz_ui.text_length("Abcde"))
            assert.equal(4, sbz_ui.text_length("a" .. E_ACUTE .. EURO .. WOK))
        end)

        it("takes a prefix of whole characters", function()
            local text = "a" .. E_ACUTE .. EURO .. WOK .. "z"

            assert.equal("", sbz_ui.text_prefix(text, 0))
            assert.equal("a", sbz_ui.text_prefix(text, 1))
            assert.equal("a" .. E_ACUTE, sbz_ui.text_prefix(text, 2))
            assert.equal("a" .. E_ACUTE .. EURO, sbz_ui.text_prefix(text, 3))
            assert.equal("a" .. E_ACUTE .. EURO .. WOK, sbz_ui.text_prefix(text, 4))
        end)

        it("returns the whole text when the prefix is not shorter", function()
            assert.equal("abc", sbz_ui.text_prefix("abc", 3))
            assert.equal("abc", sbz_ui.text_prefix("abc", 10))
            assert.equal("", sbz_ui.text_prefix("", 3))
        end)

        it("treats a negative count as empty", function()
            assert.equal("", sbz_ui.text_prefix("abc", -2))
        end)
    end)

    describe("sounds", function()
        it("play the click, page turn and error sounds", function()
            sbz_ui.play_click("alice")
            sbz_ui.play_page_turn("alice")
            sbz_ui.play_error("alice")

            assert.same({ "foley_click_generic", "foley_page_turn", "ui_click" }, env.sounds)
        end)

        it("clicking() plays the click, then passes arguments and the result through", function()
            local seen
            local wrapped = sbz_ui.clicking(function(p, ctx, extra)
                seen = { p, ctx, extra }
                return "result"
            end)
            local ctx = {}

            local result = wrapped(player, ctx, 42)

            assert.equal("result", result)
            assert.same({ player, ctx, 42 }, seen)
            assert.same({ "foley_click_generic" }, env.sounds)
        end)
    end)

    describe("default palette", function()
        it("holds only valid colors", function()
            for name, color in pairs(sbz_ui.default_palette) do
                assert.is_table(core.colorspec_to_table(color), name)
            end
        end)

        it("has the keys the settings window reads", function()
            assert.is_string(sbz_ui.default_palette.neutral_green)
        end)
    end)
end)
