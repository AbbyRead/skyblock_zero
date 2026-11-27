-- Home: set a home position and teleport back to it (docs/FEATURES.md).

describe("home", function()
    local env, player

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice", { pos = { x = 0, y = 0, z = 0 } })
    end)

    it("saves the rounded position to the home file and teleports back to it", function()
        sbz_ui.set_home(player, { x = 1.2, y = 2.6, z = -3.4 })

        assert.same({ x = 1, y = 3, z = -3 }, sbz_ui.home_pos.alice)
        local file = assert(io.open(sbz_ui.home_filename, "r"))
        assert.equal("1 3 -3 alice\n", file:read("*a"))
        file:close()

        assert.is_true(sbz_ui.go_home(player))
        assert.same({ x = 1, y = 3, z = -3 }, player:get_pos())
    end)

    it("does nothing without a saved home", function()
        assert.is_false(sbz_ui.go_home(player))
        assert.same({ x = 0, y = 0, z = 0 }, player:get_pos())
    end)

    -- Re-run only home.lua so load_home reads the file again (buttons are stubbed out).
    local function reload_home_file()
        local register_button = sbz_ui.register_button
        sbz_ui.register_button = function() end
        dofile(sbz_env.root .. "/src/misc/home.lua")
        sbz_ui.register_button = register_button
    end

    local function button(name)
        for _, def in ipairs(sbz_ui.buttons) do
            if def.name == name then return def end
        end
    end

    describe("persistence", function()
        it("writes every player's home and reads them all back on the next load", function()
            local bob = env.add_player("bob")
            sbz_ui.set_home(player, { x = 1, y = 2, z = 3 })
            sbz_ui.set_home(bob, { x = -4, y = 0, z = 9 })

            sbz_ui.home_pos = nil
            reload_home_file()

            assert.same({ alice = { x = 1, y = 2, z = 3 }, bob = { x = -4, y = 0, z = 9 } }, sbz_ui.home_pos)
        end)

        it("starts empty when the file does not exist", function()
            sbz_ui.home_pos = { stale = { x = 1, y = 1, z = 1 } }
            os.remove(sbz_ui.home_filename)

            reload_home_file()

            assert.same({}, sbz_ui.home_pos)
        end)

        it("reads the legacy file format: x y z, a space, then the name", function()
            local file = assert(io.open(sbz_ui.home_filename, "w"))
            file:write("10 -20 30 carol\n-1.5 2 0 dave\n")
            file:close()

            reload_home_file()

            assert.same({ x = 10, y = -20, z = 30 }, sbz_ui.home_pos.carol)
            assert.same({ x = -1.5, y = 2, z = 0 }, sbz_ui.home_pos.dave)
        end)

        it("keeps the home in memory and warns when the file cannot be written", function()
            sbz_ui.home_filename = "/nonexistent_dir_for_spec/home.home"

            sbz_ui.set_home(player, { x = 5, y = 5, z = 5 })

            assert.same({ x = 5, y = 5, z = 5 }, sbz_ui.home_pos.alice)
            assert.is_truthy(env.log_matches("warning", "Failed to save file"))
        end)

        it("overwrites a player's earlier home instead of appending a second entry", function()
            sbz_ui.set_home(player, { x = 1, y = 1, z = 1 })
            sbz_ui.set_home(player, { x = 2, y = 2, z = 2 })

            local file = assert(io.open(sbz_ui.home_filename, "r"))
            local text = file:read("*a")
            file:close()
            assert.equal("2 2 2 alice\n", text)
        end)
    end)

    describe("can_use_home_buttons", function()
        it("is off unless the server enables the buttons", function()
            assert.is_false(sbz_ui.can_use_home_buttons(player))
        end)

        it("is off for a missing player", function()
            local e = sbz_env.load { settings = { sbz_ui_enable_home_set_go_buttons = true } }
            e.add_player("alice")
            assert.is_false(sbz_ui.can_use_home_buttons(nil))
        end)

        it("is on for everyone once enabled", function()
            local e = sbz_env.load { settings = { sbz_ui_enable_home_set_go_buttons = true } }
            assert.is_true(sbz_ui.can_use_home_buttons(e.add_player("plain")))
        end)

        it("is limited to creative players when require_creative_home_set_go is on", function()
            local e = sbz_env.load {
                settings = { sbz_ui_enable_home_set_go_buttons = true, sbz_ui_require_creative_home_set_go = true },
            }
            assert.is_false(sbz_ui.can_use_home_buttons(e.add_player("plain")))
            assert.is_true(sbz_ui.can_use_home_buttons(e.add_player("maker", { creative = true })))
        end)

        it("does not need the home privilege", function()
            local e = sbz_env.load { settings = { sbz_ui_enable_home_set_go_buttons = true } }
            local p = e.add_player("plain", { privs = {} })
            assert.is_true(sbz_ui.can_use_home_buttons(p))
        end)
    end)

    describe("tab buttons", function()
        local function strip_tooltips(e, p, lite)
            local tree = sbz_ui.tab_buttons(p, sbz_ui.get_context(p), sbz_ui.get_layout_style(lite))
            local out = {}
            for _, widget in ipairs(sbz_env.widgets.find_all(tree, function(n)
                return n.type == "ImageButton"
            end)) do
                out[#out + 1] = widget.tooltip
            end
            return out
        end

        it("are registered with the documented order", function()
            assert.equal(sbz_ui.button_order.home_pos_set, button("home_pos_set").order)
            assert.equal(sbz_ui.button_order.home_pos_go, button("home_pos_go").order)
        end)

        it("are hidden by default", function()
            local tips = strip_tooltips(env, player, false)

            assert.equal(-1, table.indexof(tips, "Set Home Position"))
            assert.equal(-1, table.indexof(tips, "Go Home"))
        end)

        it("are shown in both layouts when enabled, as they are not hide_lite", function()
            local e = sbz_env.load { settings = { sbz_ui_enable_home_set_go_buttons = true } }
            local p = e.add_player("alice")

            for _, lite in ipairs { false, true } do
                local tips = strip_tooltips(e, p, lite)
                assert.is_true(table.indexof(tips, "Set Home Position") > 0, "lite=" .. tostring(lite))
                assert.is_true(table.indexof(tips, "Go Home") > 0, "lite=" .. tostring(lite))
            end
        end)
    end)

    describe("set button", function()
        local function enabled_env()
            local e = sbz_env.load { settings = { sbz_ui_enable_home_set_go_buttons = true } }
            return e, e.add_player("alice", { pos = { x = 1.2, y = 2.6, z = -3.4 } })
        end

        it("saves the current position, plays a sound and chats the rounded position", function()
            local e, p = enabled_env()

            button("home_pos_set").on_event(p)

            assert.same({ x = 1, y = 3, z = -3 }, sbz_ui.home_pos.alice)
            assert.same({ { to = "alice", text = "Home position set to: (1,3,-3)" } }, e.chat)
            assert.equal("dingdong", e.sounds[1])
        end)

        it("does nothing when the buttons are disabled", function()
            local p = player
            button("home_pos_set").on_event(p)

            assert.is_nil(sbz_ui.home_pos.alice)
            assert.same({}, env.chat)
        end)
    end)

    describe("go button", function()
        it("teleports to the saved home with a sound", function()
            local e = sbz_env.load { settings = { sbz_ui_enable_home_set_go_buttons = true } }
            local p = e.add_player("alice")
            sbz_ui.set_home(p, { x = 7, y = 8, z = 9 })

            button("home_pos_go").on_event(p)

            assert.same({ x = 7, y = 8, z = 9 }, p:get_pos())
            assert.equal("teleport", e.sounds[1])
        end)

        it("is silent without a saved home", function()
            local e = sbz_env.load { settings = { sbz_ui_enable_home_set_go_buttons = true } }
            local p = e.add_player("alice")

            button("home_pos_go").on_event(p)

            assert.same({}, e.sounds)
        end)

        it("does not teleport when the buttons are disabled", function()
            sbz_ui.set_home(player, { x = 7, y = 8, z = 9 })

            button("home_pos_go").on_event(player)

            assert.same({ x = 0, y = 0, z = 0 }, player:get_pos())
        end)
    end)
end)
