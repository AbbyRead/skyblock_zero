-- Lite mode: compact inventory layout, also `/ui_lite` (docs/SETTINGS.md).

describe("lite mode", function()
    local function run_ui_lite(name, param)
        return core.registered_chatcommands.ui_lite.func(name, param)
    end

    it("is off by default and toggled per player with /ui_lite", function()
        local env = sbz_env.load()
        local player = env.add_player("alice")
        assert.is_false(sbz_ui.get_setting(player, "lite"))
        assert.is_false(sbz_ui.get_style(player).is_lite_mode)

        local ok = run_ui_lite("alice", "on")
        assert.is_true(ok)
        assert.is_true(sbz_ui.get_setting(player, "lite"))
        assert.is_true(sbz_ui.get_style(player).is_lite_mode)

        run_ui_lite("alice", "") -- toggles
        assert.is_false(sbz_ui.get_setting(player, "lite"))

        local bad_ok = run_ui_lite("alice", "sideways")
        assert.is_false(bad_ok)
    end)

    it("follows the server default unless the player has ui_full", function()
        local env = sbz_env.load { settings = { sbz_ui_lite = true } }
        local normal = env.add_player("normal")
        local full = env.add_player("full", { privs = { ui_full = true } })

        assert.is_true(sbz_ui.get_setting(normal, "lite"))
        assert.is_false(sbz_ui.get_setting(full, "lite"))
    end)

    it("lets the player's own value win over the server value", function()
        local env = sbz_env.load { settings = { sbz_ui_lite = true } }
        local player = env.add_player("alice")
        local giver = env.add_player("full", { privs = { ui_full = true } })

        sbz_ui.set_setting(player, "lite", false)
        sbz_ui.set_setting(giver, "lite", true) -- ui_full only changes the fallback

        assert.is_false(sbz_ui.get_setting(player, "lite"))
        assert.is_true(sbz_ui.get_setting(giver, "lite"))
    end)

    it("lets a player opt in to lite mode when the server default is full", function()
        local env = sbz_env.load()
        local player = env.add_player("alice")

        sbz_ui.set_setting(player, "lite", true)

        assert.is_true(sbz_ui.get_style(player).is_lite_mode)
    end)

    describe("change notifications", function()
        local env, player, calls

        before_each(function()
            env = sbz_env.load()
            player = env.add_player("alice")
            calls = {}
            sbz_ui.register_on_setting_changed(function(p, key, old, new)
                calls[#calls + 1] = { player = p:get_player_name(), key = key, old = old, new = new }
            end)
        end)

        it("notifies once per real change, with the old and new value", function()
            assert.is_true(sbz_ui.set_setting(player, "lite", true))
            assert.is_false(sbz_ui.set_setting(player, "lite", true))
            assert.is_true(sbz_ui.set_setting(player, "lite", false))

            assert.same({
                { player = "alice", key = "lite", old = false, new = true },
                { player = "alice", key = "lite", old = true, new = false },
            }, calls)
        end)

        it("does not notify for a setting that already has the value", function()
            sbz_ui.set_setting(player, "lite", false) -- the default

            assert.same({}, calls)
        end)

        it("redraws the inventory only when the value changed", function()
            sbz_ui.set_setting(player, "lite", true)
            assert.equal(1, env.inventory_redraws)

            sbz_ui.set_setting(player, "lite", true)
            assert.equal(1, env.inventory_redraws)
        end)

        it("skips players who are not connected", function()
            local ghost = env.add_player("ghost")
            env.players.ghost = nil

            sbz_ui.set_setting(ghost, "lite", true)

            assert.same({}, calls)
        end)
    end)

    describe("layout", function()
        before_each(function()
            sbz_env.load()
        end)

        it("has a smaller window and a 6-column tab strip", function()
            local full, lite = sbz_ui.get_layout_style(false), sbz_ui.get_layout_style(true)
            local full_size, lite_size = sbz_ui.window_min_size(full), sbz_ui.window_min_size(lite)

            assert.equal(6, lite.tab_cols)
            assert.is_true(lite.tab_cols < full.tab_cols)
            assert.is_true(lite.items_per_page < full.items_per_page)
            assert.is_true(lite_size.w < full_size.w or lite_size.h < full_size.h)
            assert.equal(lite.pagecols * lite.pagerows, lite.items_per_page)
        end)
    end)

    describe("hide_lite buttons", function()
        local env

        before_each(function()
            env = sbz_env.load { settings = { sbz_ui_lite = true } }
            sbz_ui.register_button("zz_wide", {
                texture_name = "blank.png",
                tooltip = "Wide",
                hide_lite = true,
            })
            sbz_ui.register_button("zz_always", { texture_name = "blank.png", tooltip = "Always" })
        end)

        ---Tooltips of the tab strip a player sees.
        local function tooltips(player)
            local ctx = sbz_ui.get_context(player)
            local strip = sbz_ui.tab_buttons(player, ctx, sbz_ui.get_style(player))
            local out = {}
            for _, button in ipairs(sbz_env.widgets.query(strip, { type = "ImageButton" })) do
                out[#out + 1] = button.tooltip
            end
            return out
        end

        it("are hidden in lite mode", function()
            local list = tooltips(env.add_player("alice"))

            assert.equal(-1, table.indexof(list, "Wide"))
            assert.is_true(table.indexof(list, "Always") > 0)
        end)

        it("stay for a player with ui_full", function()
            local list = tooltips(env.add_player("boss", { privs = { ui_full = true } }))

            assert.is_true(table.indexof(list, "Wide") > 0)
        end)
    end)
end)
