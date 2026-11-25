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

    pending("TODO: the player's own value wins over the server value")
    pending("TODO: changing lite notifies setting-changed listeners once, and only on a real change")
    pending("TODO: lite style has smaller window_min_size and tab strip of 6 columns")
    pending("TODO: hide_lite buttons are hidden in lite mode unless the player has ui_full")
end)
