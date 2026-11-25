-- Player UI themes (API.md "Themes").

describe("themes", function()
    local env, player

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice")
    end)

    describe("validation", function()
        it("accepts every built-in theme", function()
            for _, id in ipairs(sbz_ui.theme_order) do
                assert.same({}, sbz_ui.validate_theme(sbz_ui.theme_data[id]), id)
            end
        end)

        it("reports schema problems without raising", function()
            local problems = sbz_ui.validate_theme {
                description = "no name",
                list_colors = { "#111111", "#222222", "#333333", "#444444" }, -- 4 is not allowed
                button = { shared = "bgimg=x.png@@MISSING" },
                settings = {
                    HUE = { type = "int", default = 0, description = "Hue" }, -- legacy name, no role
                },
            }

            local text = table.concat(problems, "\n")
            assert.matches("name is missing", text)
            assert.matches("list_colors needs 2, 3 or 5", text)
            assert.matches("@@MISSING", text)
            assert.matches("legacy name without a role", text)
        end)
    end)

    describe("per-player theme", function()
        it("falls back to the default theme when the stored one is unknown", function()
            assert.equal(sbz_ui.default_theme, sbz_ui.get_theme_id(player))

            player:get_meta():set_string("theme_name", "gruvbox")
            assert.equal("gruvbox", sbz_ui.get_theme_id(player))

            player:get_meta():set_string("theme_name", "deleted_theme")
            assert.equal(sbz_ui.default_theme, sbz_ui.get_theme_id(player))
        end)

        it("sends the theme prepend on join", function()
            env.join(player)

            assert.is_string(player.formspec_prepend)
            assert.is_true(#player.formspec_prepend > 0)
        end)
    end)

    pending("TODO: register_theme rejects bad ids/defs with an error and returns false for a taken id")
    pending("TODO: themes list in registration order (theme_order)")
    pending("TODO: settings are validated on every read, invalid saved values fall back to default")
    pending("TODO: role = hue rotates colors; role = mono_font applies when_true to text elements")
    pending("TODO: @@NAME placeholders substitute numbers, escaped strings and bool fragments")
    pending("TODO: migrate_theme_names moves the old `builtin` id and its config to `utilitarian`")
    pending("TODO: cached snapshot follows meta changes; invalidate_theme_cache after editing a registered table")
    pending("TODO: find_missing_theme_textures lists textures no mod provides (needs get_modnames mock)")
    pending("TODO: a broken theme does not abort join (error is logged, prepend cleared)")
end)
