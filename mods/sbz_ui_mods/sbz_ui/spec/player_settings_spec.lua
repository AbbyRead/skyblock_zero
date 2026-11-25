-- Player Settings screen: HUD and inventory options, BGM volume, themes (docs/FEATURES.md).

describe("player settings screen", function()
    local env, player

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice")
    end)

    it("registers its built-in tabs, with Themes first", function()
        local names = {}
        for _, screen in ipairs(sbz_ui.settings_screens) do
            names[#names + 1] = screen.name
        end

        assert.same({ "themes", "hud", "bgm" }, names)
    end)

    it("lets other mods add a tab at a position and validates its fields", function()
        assert.has_error(function()
            sbz_ui.register_player_settings_screen { name = "x" }
        end)

        sbz_ui.register_player_settings_screen({
            name = "mine",
            display_name = "Mine",
            build = function()
                return flow.widgets.Label { label = "hi" }
            end,
        }, 1)

        assert.equal("mine", sbz_ui.settings_screens[1].name)
        assert.has_no.errors(function()
            sbz_ui.show_settings_formspec(player)
        end)
        assert.is_table(sbz_ui.settings_form.shown.alice)
    end)

    pending("TODO: every built-in tab builds, in full and lite layouts")
    pending("TODO: HUD tab: hotbar size, zoom and rows are saved in player meta and reapplied on join")
    pending("TODO: HUD tab: changing a sbz_ui setting rebuilds the inventory filter")
    pending("TODO: BGM tab: volume changes the playing handles (sbz_api.bgm_handles)")
    pending("TODO: window remembers the last viewed tab until the player leaves")
end)
