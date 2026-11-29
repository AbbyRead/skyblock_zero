-- Wielded item name HUD: text above the hotbar that fades after a few seconds (src/misc/hud.lua).

describe("wielded item name HUD", function()
    local env, player

    ---Session state of the HUD for a player name (nil until the HUD was added).
    local function state(name)
        return sbz_ui.player_store.peek("hud.item_names", name or "alice")
    end

    ---HUD definition of the name text, or nil.
    local function hud_of(p)
        local data = state(p:get_player_name())
        return data and data.hud and p.huds[data.hud] or nil
    end

    local function text_of(p)
        return hud_of(p).text
    end

    ---Every `text` element anchored at the bottom centre of the screen.
    local function name_huds(p)
        local found = {}
        for _, def in pairs(p.huds) do
            if def.type == "text" and def.position and def.position.y == 1 then
                found[#found + 1] = def
            end
        end
        return found
    end

    ---Number of text updates sent for the player's name HUD.
    local function update_count(p)
        local id = state(p:get_player_name()).hud
        local count = 0
        for _, change in ipairs(p.hud_changes) do
            if change.id == id and change.stat == "text" then count = count + 1 end
        end
        return count
    end

    local function wield(p, itemstring, index)
        p:set_wielded_item(itemstring)
        p._wield_index = index or p._wield_index
    end

    ---Join, run the deferred HUD creation, and register the test items.
    local function join(p)
        env.join(p)
        env.run_after()
    end

    local function register_items()
        core.register_craftitem("zz:sword", { description = "Sword\nDamage 5" })
        core.register_craftitem("zz:axe", { description = "Axe" })
        core.register_craftitem("zz:blade", { description = "A very long blade name", short_description = "Blade" })
    end

    before_each(function()
        env = sbz_env.load()
        register_items()
        player = env.add_player("alice")
    end)

    describe("creation", function()
        it("adds a centred text element one tick after joining", function()
            env.join(player)
            assert.is_nil(state())

            env.run_after()

            local hud = hud_of(player)
            assert.equal("text", hud.type)
            assert.same({ x = 0.5, y = 1 }, hud.position)
            assert.same({ x = 0, y = -1 }, hud.alignment)
            assert.equal(0xFFFFFF, hud.number)
            assert.equal("", hud.text)
        end)

        it("names the type field hud_elem_type on engines without hud_def_type_field", function()
            env = sbz_env.load { features = { hud_def_type_field = false } }
            player = env.add_player("alice")

            join(player)

            assert.equal("text", hud_of(player).hud_elem_type)
            assert.is_nil(hud_of(player).type)
        end)

        it("skips a player who left before the tick", function()
            env.join(player)
            env.leave(player)

            env.run_after()

            assert.is_nil(state())
            assert.equal(0, #name_huds(player))
        end)

        it("is added once, even after more steps", function()
            join(player)

            env.step(0.1)
            env.step(0.1)

            assert.equal(1, #name_huds(player))
        end)

        it("is added by the first step for a player who never joined through the callback", function()
            wield(player, "zz:axe")

            env.step(0.1)

            assert.equal(1, #name_huds(player))
            assert.equal("Axe", text_of(player))
        end)

        it("starts blank and sends no update until the item changes", function()
            join(player)

            env.step(0.1)
            env.step(5)

            assert.equal("", text_of(player))
            assert.equal(0, update_count(player))
        end)
    end)

    describe("position", function()
        it("sits one row above the hotbar by default", function()
            join(player)

            assert.same({ x = 0, y = -90 }, hud_of(player).offset)
        end)

        it("clears two hudbars per row when the hudbars mod is present", function()
            for count, y in pairs { [1] = -90, [2] = -90, [3] = -115, [4] = -115, [5] = -140 } do
                env = sbz_env.load {
                    mods = { hudbars = "/hudbars" },
                    globals = { hb = { hudbars_count = count } },
                }
                player = env.add_player("alice")

                join(player)

                assert.same({ x = 0, y = y }, hud_of(player).offset, "hudbars_count = " .. count)
            end
        end)

        it("falls back to one row when hudbars_count is not a number", function()
            env = sbz_env.load {
                mods = { hudbars = "/hudbars" },
                globals = { hb = { hudbars_count = "many" } },
            }
            player = env.add_player("alice")

            join(player)

            assert.equal(-90, hud_of(player).offset.y)
        end)

        it("ignores a stray hb global without the hudbars mod", function()
            env = sbz_env.load { globals = { hb = { hudbars_count = 6 } } }
            player = env.add_player("alice")

            join(player)

            assert.equal(-90, hud_of(player).offset.y)
        end)
    end)

    describe("text", function()
        before_each(function()
            join(player)
        end)

        it("shows the first line of the description by default", function()
            wield(player, "zz:sword")

            env.step(0.1)

            assert.equal("Sword", text_of(player))
        end)

        it("prefers the item's short_description", function()
            wield(player, "zz:blade")

            env.step(0.1)

            assert.equal("Blade", text_of(player))
        end)

        it("shows the whole description when the player turns only_names off", function()
            sbz_ui.set_setting(player, "only_names", false)
            wield(player, "zz:sword")

            env.step(0.1)

            assert.equal("Sword\nDamage 5", text_of(player))
        end)

        it("applies only_names per player", function()
            local bob = env.add_player("bob")
            join(bob)
            sbz_ui.set_setting(player, "only_names", false)
            wield(player, "zz:sword")
            wield(bob, "zz:sword")

            env.step(0.1)

            assert.equal("Sword\nDamage 5", text_of(player))
            assert.equal("Sword", text_of(bob))
        end)

        it("strips color escapes", function()
            core.register_craftitem("zz:red", { description = "\27(c@#ff0000)Red\27E Sword" })
            wield(player, "zz:red")

            env.step(0.1)

            assert.equal("Red Sword", text_of(player))
        end)

        it("clears when the player switches to an empty hand", function()
            wield(player, "zz:sword")
            env.step(0.1)

            wield(player, "")
            env.step(0.1)

            assert.equal("", text_of(player))
        end)

        it("refreshes when only the hotbar slot changes", function()
            wield(player, "zz:sword", 1)
            env.step(0.1)
            env.step(4) -- faded
            assert.equal("", text_of(player))

            wield(player, "zz:sword", 2)
            env.step(0.1)

            assert.equal("Sword", text_of(player))
        end)

        it("does not resend the text while the item stays the same", function()
            wield(player, "zz:sword")
            env.step(0.1)
            local before = update_count(player)

            env.step(0.1)
            env.step(0.1)

            assert.equal(before, update_count(player))
        end)

        it("translates into the language the player had when the HUD was added", function()
            local calls = {}
            env = sbz_env.load()
            register_items()
            env.core.get_translated_string = function(lang, text)
                calls[#calls + 1] = { lang = lang, text = text }
                return "Schwert"
            end
            player = env.add_player("alice", { lang_code = "de" })
            join(player)
            wield(player, "zz:sword")

            env.step(0.1)

            assert.equal("de", calls[1].lang)
            assert.equal("Sword", calls[1].text)
            assert.equal("Schwert", text_of(player))
        end)
    end)

    describe("maximum length", function()
        ---Fresh mod with a length limit and a wielded item of the given description.
        local function with_limit(limit, description)
            local opts = {}
            if limit then opts.settings = { sbz_ui_max_item_name_length = limit } end
            env = sbz_env.load(opts)
            core.register_craftitem("zz:long", { description = description })
            player = env.add_player("alice")
            join(player)
            wield(player, "zz:long")
            env.step(0.1)
            return text_of(player)
        end

        it("keeps a name exactly at the limit", function()
            assert.equal("Abcde", with_limit(5, "Abcde"))
        end)

        it("cuts a longer name and marks the cut", function()
            assert.equal("Abcde [...]", with_limit(5, "Abcdef"))
        end)

        it("measures the name after colors are stripped", function()
            assert.equal("Abcde", with_limit(5, "\27(c@#ff0000)Abcde\27E"))
        end)

        it("defaults to 80 characters", function()
            assert.equal(string.rep("a", 80), with_limit(nil, string.rep("a", 80)))
            assert.equal(string.rep("a", 80) .. " [...]", with_limit(nil, string.rep("a", 81)))
        end)

        it("counts characters and never cuts a multibyte character in half", function()
            local name = "\195\169\195\169\195\169\195\169\195\169\195\169" -- 6 x e-acute, 12 bytes

            assert.equal(name, with_limit(6, name))
            assert.equal("\195\169\195\169\195\169 [...]", with_limit(3, name))
        end)

        it("never cuts when the limit is 0 or negative", function()
            local long = string.rep("a", 300)
            assert.equal(long, with_limit(0, long))
            assert.equal(long, with_limit(-1, long))
        end)
    end)

    describe("fading", function()
        before_each(function()
            join(player)
            wield(player, "zz:sword")
            env.step(0) -- shows the text
        end)

        it("keeps the text for the first 3 seconds", function()
            env.step(1)
            env.step(1.9)

            assert.equal("Sword", text_of(player))
        end)

        it("clears the text once more than 3 seconds passed", function()
            env.step(1)
            env.step(1)
            env.step(1.1)

            assert.equal("", text_of(player))
        end)

        -- Known failure: the timer only advances while it is below 3, so landing exactly on 3
        -- leaves the text up until the item changes.
        it("clears the text even when the elapsed time lands exactly on 3 seconds", function()
            env.step(1)
            env.step(1)
            env.step(1)
            env.step(0.5)

            assert.equal("", text_of(player))
        end)

        it("clears at once after one long step", function()
            env.step(10)

            assert.equal("", text_of(player))
        end)

        it("sends no further updates after the fade", function()
            env.step(10)
            local before = update_count(player)

            env.step(1)
            env.step(1)

            assert.equal(before, update_count(player))
        end)

        it("restarts the timer when the item changes", function()
            env.step(2.5)
            wield(player, "zz:axe")
            env.step(0) -- shows the new name, timer back to 0
            env.step(2.5)
            assert.equal("Axe", text_of(player))

            env.step(0.6)

            assert.equal("", text_of(player))
        end)

        it("tracks each player separately", function()
            local bob = env.add_player("bob")
            join(bob)
            env.step(2) -- alice at 2s
            wield(bob, "zz:axe")
            env.step(0) -- bob starts now

            env.step(1.5) -- alice at 3.5s, bob at 1.5s

            assert.equal("", text_of(player))
            assert.equal("Axe", text_of(bob))
        end)
    end)

    describe("leaving", function()
        it("forgets the HUD so a returning player gets a fresh one", function()
            join(player)
            env.leave(player)
            assert.is_nil(state())

            local back = env.add_player("alice")
            wield(back, "zz:axe")
            env.step(0.1)

            assert.equal(1, #name_huds(back))
            assert.equal("Axe", text_of(back))
        end)
    end)
end)
