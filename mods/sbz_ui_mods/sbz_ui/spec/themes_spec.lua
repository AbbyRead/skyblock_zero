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

    -- Minimal valid theme; fields in `extra` override the defaults.
    local function register(id, extra)
        local def = { name = id, description = id .. " theme" }
        for k, v in pairs(extra or {}) do
            def[k] = v
        end
        assert(sbz_ui.register_theme(id, def))
        return def
    end

    local function select_theme(id, config)
        local meta = player:get_meta()
        meta:set_string("theme_name", id)
        if config then meta:set_string("theme_config_" .. id, core.serialize(config)) end
    end

    describe("register_theme", function()
        it("stores the definition, stamps its id and appends it to theme_order", function()
            local def = register("zz_one")

            assert.equal(def, sbz_ui.theme_data.zz_one)
            assert.equal("zz_one", def.id)
            assert.equal("zz_one", sbz_ui.theme_order[#sbz_ui.theme_order])
        end)

        it("raises for a malformed id or definition", function()
            for _, bad in ipairs { "", "has space", "dash-ed", "dot.ted" } do
                assert.has_error(function()
                    sbz_ui.register_theme(bad, { name = "x", description = "x" })
                end, nil, bad)
            end
            assert.has_error(function()
                sbz_ui.register_theme(nil, { name = "x", description = "x" })
            end)
            assert.has_error(function()
                sbz_ui.register_theme(42, { name = "x", description = "x" })
            end)
            assert.has_error(function()
                sbz_ui.register_theme("zz_nodef", "not a table")
            end)
            assert.is_nil(sbz_ui.theme_data.zz_nodef)
        end)

        it("returns false and keeps the first definition when the id is taken", function()
            local first = register("zz_dup")
            local count = #sbz_ui.theme_order

            local ok = sbz_ui.register_theme("zz_dup", { name = "Other", description = "other" })

            assert.is_false(ok)
            assert.equal(first, sbz_ui.theme_data.zz_dup)
            assert.equal(count, #sbz_ui.theme_order)
            assert.is_truthy(env.log_matches("warning", "'zz_dup' is already registered"))
        end)

        it("cannot take over a built-in id", function()
            local original = sbz_ui.theme_data.space

            assert.is_false(sbz_ui.register_theme("space", { name = "Mine", description = "mine" }))
            assert.equal(original, sbz_ui.theme_data.space)
        end)

        it("registers a flawed theme anyway and logs each schema problem", function()
            local ok = sbz_ui.register_theme("zz_flawed", { description = "no name", list_colors = { "#111111" } })

            assert.is_true(ok)
            assert.is_not_nil(sbz_ui.theme_data.zz_flawed)
            assert.is_truthy(env.log_matches("warning", "Theme 'zz_flawed': name is missing"))
            assert.is_truthy(env.log_matches("warning", "Theme 'zz_flawed': list_colors needs 2, 3 or 5"))
        end)

        it("stays quiet for a valid theme", function()
            register("zz_fine")

            assert.is_nil(env.log_matches("warning", "zz_fine"))
        end)
    end)

    describe("theme_order", function()
        it("lists themes in registration order, built-ins first", function()
            local before = #sbz_ui.theme_order
            register("zz_b")
            register("zz_a")

            assert.is_true(before >= 4)
            assert.equal("space", sbz_ui.theme_order[1])
            assert.equal("zz_b", sbz_ui.theme_order[before + 1])
            assert.equal("zz_a", sbz_ui.theme_order[before + 2])
        end)

        it("has an entry in theme_data for every id and no duplicates", function()
            local seen = {}
            for _, id in ipairs(sbz_ui.theme_order) do
                assert.is_not_nil(sbz_ui.theme_data[id], id)
                assert.is_nil(seen[id], id)
                seen[id] = true
            end
            assert.is_not_nil(sbz_ui.theme_data[sbz_ui.default_theme])
        end)
    end)

    describe("settings", function()
        local function register_settings()
            return register("zz_set", {
                settings = {
                    N = { type = "int", default = 5, min = 0, max = 10, description = "N" },
                    F = { type = "float", default = 0.5, min = 0, max = 1, description = "F" },
                    B = { type = "bool", default = true, description = "B" },
                    T = { type = "string", default = "hi", max_length = 5, description = "T" },
                },
            })
        end

        it("returns the defaults when nothing is saved", function()
            register_settings()
            select_theme("zz_set")

            assert.same({ N = 5, F = 0.5, B = true, T = "hi" }, sbz_ui.get_theme_config(player, true))
        end)

        it("returns saved valid values", function()
            register_settings()
            select_theme("zz_set", { N = 7, F = 0.25, B = false, T = "abc" })

            assert.same({ N = 7, F = 0.25, B = false, T = "abc" }, sbz_ui.get_theme_config(player, true))
        end)

        it("falls back to the default per setting when a saved value is invalid", function()
            register_settings()
            select_theme("zz_set", {
                N = 11, -- above max
                F = "high", -- wrong type (a numeric string would be coerced)
                B = "yes", -- not a boolean
                T = "too long for five", -- over max_length
            })

            assert.same({ N = 5, F = 0.5, B = true, T = "hi" }, sbz_ui.get_theme_config(player, true))
        end)

        it("rejects fractional ints, control characters and infinite numbers", function()
            register_settings()
            select_theme("zz_set", { N = 2.5, F = math.huge, T = "a\nb" })

            local config = sbz_ui.get_theme_config(player, true)
            assert.equal(5, config.N)
            assert.equal(0.5, config.F)
            assert.equal("hi", config.T)
        end)

        it("keeps valid settings next to invalid ones", function()
            register_settings()
            select_theme("zz_set", { N = 99, B = false })

            local config = sbz_ui.get_theme_config(player, true)
            assert.equal(5, config.N)
            assert.is_false(config.B)
        end)

        it("ignores saved keys the theme does not define", function()
            register_settings()
            select_theme("zz_set", { N = 3, GHOST = 1 })

            assert.is_nil(sbz_ui.get_theme_config(player, true).GHOST)
        end)

        it("survives a corrupt or non-table saved config", function()
            register_settings()
            select_theme("zz_set")
            for _, garbage in ipairs { "not lua at all {{{", "return 42", "return nil" } do
                player:get_meta():set_string("theme_config_zz_set", garbage)

                assert.same({ N = 5, F = 0.5, B = true, T = "hi" }, sbz_ui.get_theme_config(player, true), garbage)
            end
        end)

        it("adds raw, colors and protocol_version to the full config", function()
            register("zz_full", {
                colors = { text = "#112233" },
                settings = { B = { type = "bool", default = true, description = "B", when_true = ";x", when_false = "" } },
            })
            select_theme("zz_full")

            local config = sbz_ui.get_theme_config(player)
            assert.same({ B = true }, config.raw)
            assert.same({ text = "#112233" }, config.colors)
            assert.equal(";x", config.B) -- bool with when_true becomes its fragment
            assert.is_number(config.protocol_version)
        end)

        it("hands out private copies", function()
            register_settings()
            select_theme("zz_set")
            sbz_ui.get_theme_config(player, true).N = 99
            sbz_ui.get_theme_list_colors(player)[1] = "mutated"

            assert.equal(5, sbz_ui.get_theme_config(player, true).N)
        end)
    end)

    describe("hue role", function()
        before_each(function()
            function env.rotate_hue(color, hue)
                return color .. "@" .. hue
            end
        end)

        local function hue_theme(extra)
            local def = {
                colors = { text = "#112233", box = "#445566" },
                list_colors = { "#11111180", "#222222", "#333333" },
                background_color = "#000000",
                slot_icon_color = "#aabbcc",
                box_border = { color = "#999999", width = -2 },
                settings = { SHIFT = { type = "int", default = 0, min = -180, max = 180, description = "Shift", role = "hue" } },
            }
            for k, v in pairs(extra or {}) do
                def[k] = v
            end
            return register("zz_hue", def)
        end

        it("rotates every color by the setting's value", function()
            hue_theme()
            select_theme("zz_hue", { SHIFT = 90 })

            assert.equal("#112233@90", sbz_ui.get_theme_color(player, "text"))
            assert.equal("#445566@90", sbz_ui.get_theme_colors(player).box)
            assert.same({ "#11111180@90", "#222222@90", "#333333@90" }, sbz_ui.get_theme_list_colors(player))
            assert.same({ color = "#999999@90", width = -2 }, sbz_ui.get_theme_box_border(player))
            assert.matches("colorize:#aabbcc@90:alpha", sbz_ui.get_slot_icon_texture(player, "x.png"))

            local prepend = sbz_ui.update_theme(player)
            assert.matches("listcolors%[#11111180@90;#222222@90;#333333@90%]", prepend)
            assert.matches("bgcolor%[#000000@90;true%]", prepend)
        end)

        it("skips rotation entirely at hue 0", function()
            hue_theme()
            select_theme("zz_hue", { SHIFT = 0 })

            assert.equal("#112233", sbz_ui.get_theme_color(player, "text"))
            assert.equal(0, #env.hue_calls)
        end)

        it("does not rotate when the theme has no hue setting", function()
            register("zz_nohue", { colors = { text = "#112233" } })
            select_theme("zz_nohue")

            assert.equal("#112233", sbz_ui.get_theme_color(player, "text"))
            assert.equal(0, #env.hue_calls)
        end)

        it("passes function colors the raw config, with bools still booleans", function()
            local seen
            register("zz_fn", {
                colors = {
                    text = function(config)
                        seen = config
                        return "#010203"
                    end,
                },
                settings = {
                    FLAG = { type = "bool", default = true, description = "F", when_true = ";a", when_false = ";b" },
                    SHIFT = { type = "int", default = 10, min = 0, max = 360, description = "S", role = "hue" },
                },
            })
            select_theme("zz_fn")

            assert.equal("#010203@10", sbz_ui.get_theme_color(player, "text"))
            assert.is_true(seen.FLAG)
        end)

        it("still honours the legacy HUE setting on hue_shiftable themes", function()
            register("zz_legacy", {
                hue_shiftable = true,
                colors = { text = "#112233" },
                settings = { HUE = { type = "int", default = 30, min = 0, max = 360, description = "Hue" } },
            })
            select_theme("zz_legacy")

            assert.equal("#112233@30", sbz_ui.get_theme_color(player, "text"))
            assert.is_truthy(env.log_matches("warning", "legacy name without a role"))
        end)

        it("does not rotate palette-style keys outside colors", function()
            hue_theme({ palette = { neutral_green = "#00ff00" } })
            select_theme("zz_hue", { SHIFT = 40 })

            assert.equal("#00ff00", sbz_ui.get_theme(player).palette.neutral_green)
        end)
    end)

    describe("mono_font role", function()
        local function mono_theme()
            return register("zz_mono", {
                colors = { text = "#ffffff", mono = "#00ff00" },
                hypertext_tags = { global = "text", mono = "mono" },
                settings = {
                    FONT = {
                        type = "bool",
                        default = false,
                        description = "Mono",
                        when_true = ";font=mono",
                        when_false = "",
                        role = "mono_font",
                    },
                },
            })
        end

        it("adds no font style while off", function()
            mono_theme()
            select_theme("zz_mono")

            assert.is_nil(sbz_ui.update_theme(player):find("font=mono", 1, true))
        end)

        it("applies the fragment to every text element while on", function()
            mono_theme()
            select_theme("zz_mono", { FONT = true })
            local prepend = sbz_ui.update_theme(player)

            local types = prepend:match("style_type%[([^;]*);font=mono%]")
            assert.is_truthy(types)
            for _, element in ipairs { "label", "button", "button_exit", "image_button", "field", "textarea", "textlist" } do
                assert.is_truthy((","..types..","):find(","..element..",", 1, true), element)
            end
        end)

        it("includes table[] only for clients new enough to style its font", function()
            mono_theme()
            select_theme("zz_mono", { FONT = true })

            local function types_for(protocol)
                local cfg = sbz_ui.get_theme_config(player)
                cfg.protocol_version = protocol
                local prepend = sbz_ui.prepend_from_theme(sbz_ui.theme_data.zz_mono, cfg)
                return prepend:match("style_type%[([^;]*);font=mono%]")
            end
            assert.is_nil(types_for(48):find("table", 1, true))
            assert.is_truthy((","..types_for(49)..","):find(",table,", 1, true))
        end)

        it("switches the hypertext global tag to the mono font", function()
            mono_theme()
            select_theme("zz_mono")
            assert.is_nil(sbz_ui.get_hypertext_prepend(player):find("<global font=mono", 1, true))

            sbz_ui.invalidate_theme_cache(player)
            select_theme("zz_mono", { FONT = true })
            assert.matches("<global font=mono color=#ffffff>", sbz_ui.get_hypertext_prepend(player))
        end)

        it("always makes the mono hypertext tag mono", function()
            mono_theme()
            select_theme("zz_mono")

            assert.matches("<tag name=mono color=#00ff00 font=mono>", sbz_ui.get_hypertext_prepend(player))
        end)
    end)

    describe("@@ placeholders", function()
        local function placeholder_theme(extra)
            local def = {
                button = {
                    shared = "bgimg=a.png;n=@@N;t=@@TXT;b=@@FLAG;p=@@PLAIN",
                    states = { normal = ";x=@@N" },
                },
                background = { image = "bg.png^[hsl:@@N" },
                custom_formspec = "tooltip[x;@@TXT]",
                settings = {
                    N = { type = "int", default = 3, min = 0, max = 9, description = "N" },
                    TXT = { type = "string", default = "a;b[c]", description = "T" },
                    FLAG = { type = "bool", default = true, description = "F", when_true = "ON", when_false = "OFF" },
                    PLAIN = { type = "bool", default = false, description = "P" },
                },
            }
            for k, v in pairs(extra or {}) do
                def[k] = v
            end
            return register("zz_ph", def)
        end

        it("substitutes numbers, escaped strings and bool fragments", function()
            placeholder_theme()
            select_theme("zz_ph")
            local prepend = sbz_ui.update_theme(player)

            assert.matches("n=3;t=a\\;b\\%[c\\%];b=ON;p=false", prepend, nil, false)
            assert.is_truthy(prepend:find("tooltip[x;a\\;b\\[c\\]]", 1, true))
        end)

        it("uses when_false for a false bool and true/false for bools without fragments", function()
            placeholder_theme()
            select_theme("zz_ph", { FLAG = false, PLAIN = true })
            local prepend = sbz_ui.update_theme(player)

            assert.is_truthy(prepend:find("b=OFF;p=true", 1, true))
        end)

        it("substitutes in button states, the background image and custom_formspec", function()
            placeholder_theme()
            select_theme("zz_ph", { N = 8 })
            local prepend = sbz_ui.update_theme(player)

            assert.is_truthy(prepend:find("x=8", 1, true))
            assert.is_truthy(prepend:find("bg.png^[hsl:8", 1, true))
            assert.is_truthy(prepend:find("n=8;", 1, true))
        end)

        it("treats a bool when_false as empty when it is unset", function()
            placeholder_theme({
                settings = { OPT = { type = "bool", default = false, description = "O", when_true = ";z" } },
                button = { shared = "a@@OPT", states = { normal = "" } },
            })
            select_theme("zz_ph")

            assert.is_truthy(sbz_ui.update_theme(player):find("style_type[button;a]", 1, true))
        end)

        it("leaves an unknown placeholder as written and logs it once per theme", function()
            placeholder_theme({ custom_formspec = "x@@MISSING y" })
            select_theme("zz_ph")
            local first = sbz_ui.update_theme(player)
            sbz_ui.update_theme(player)

            assert.is_truthy(first:find("x@@MISSING y", 1, true))
            local warnings = 0
            for _, entry in ipairs(env.logs) do
                if entry.level == "warning" and entry.text:find("uses @@MISSING but has no such setting", 1, true) then
                    warnings = warnings + 1
                end
            end
            assert.equal(1, warnings)
        end)

        it("keeps the theme-side validation warning for placeholders without a setting", function()
            placeholder_theme({ custom_formspec = "x@@GHOST" })

            assert.is_truthy(env.log_matches("warning", "custom_formspec uses @@GHOST but there is no such setting"))
        end)
    end)

    describe("migrate_theme_names", function()
        it("moves the old builtin id to utilitarian", function()
            player:get_meta():set_string("theme_name", "builtin")
            sbz_ui.migrate_theme_names(player)

            assert.equal("utilitarian", player:get_meta():get_string("theme_name"))
            assert.equal("utilitarian", sbz_ui.get_theme_id(player))
        end)

        it("moves the saved config and clears the old key", function()
            player:get_meta():set_string("theme_name", "builtin")
            player:get_meta():set_string("theme_config_builtin", "return { X = 1 }")
            sbz_ui.migrate_theme_names(player)

            assert.equal("return { X = 1 }", player:get_meta():get_string("theme_config_utilitarian"))
            assert.equal("", player:get_meta():get_string("theme_config_builtin"))
        end)

        it("lets settings already saved under the new id win", function()
            player:get_meta():set_string("theme_config_builtin", "return { OLD = 1 }")
            player:get_meta():set_string("theme_config_utilitarian", "return { NEW = 1 }")
            sbz_ui.migrate_theme_names(player)

            assert.equal("return { NEW = 1 }", player:get_meta():get_string("theme_config_utilitarian"))
            assert.equal("", player:get_meta():get_string("theme_config_builtin"))
        end)

        it("leaves other players' themes alone and is idempotent", function()
            player:get_meta():set_string("theme_name", "gruvbox")
            sbz_ui.migrate_theme_names(player)
            sbz_ui.migrate_theme_names(player)

            assert.equal("gruvbox", player:get_meta():get_string("theme_name"))
        end)

        it("runs on join", function()
            player:get_meta():set_string("theme_name", "builtin")
            env.join(player)

            assert.equal("utilitarian", player:get_meta():get_string("theme_name"))
        end)
    end)

    describe("snapshot cache", function()
        it("follows changes to the stored name and config on its own", function()
            register("zz_c1", { colors = { text = "#111111" } })
            register("zz_c2", {
                colors = { text = "#222222" },
                settings = { N = { type = "int", default = 1, min = 0, max = 9, description = "N" } },
            })
            select_theme("zz_c1")
            assert.equal("#111111", sbz_ui.get_theme_color(player, "text"))

            select_theme("zz_c2")
            assert.equal("#222222", sbz_ui.get_theme_color(player, "text"))

            select_theme("zz_c2", { N = 4 })
            assert.equal(4, sbz_ui.get_theme_config(player, true).N)
        end)

        it("returns equal config on repeated reads while nothing changed", function()
            register("zz_c1", { colors = { text = "#111111" } })
            select_theme("zz_c1")
            local first = sbz_ui.get_theme_config(player)
            local second = sbz_ui.get_theme_config(player)

            assert.same(first, second)
        end)

        it("misses in-place edits of a registered theme until the cache is invalidated", function()
            local def = register("zz_c1", { colors = { text = "#111111" } })
            select_theme("zz_c1")
            assert.equal("#111111", sbz_ui.get_theme_color(player, "text"))

            def.colors.text = "#999999"
            assert.equal("#111111", sbz_ui.get_theme_color(player, "text"))

            sbz_ui.invalidate_theme_cache(player)
            assert.equal("#999999", sbz_ui.get_theme_color(player, "text"))
        end)

        it("re-reads the protocol version after invalidation", function()
            register("zz_c1", { colors = { text = "#111111" } })
            select_theme("zz_c1")
            local before = sbz_ui.get_theme_config(player).protocol_version

            player._protocol = before + 1
            assert.equal(before, sbz_ui.get_theme_config(player).protocol_version)
            sbz_ui.invalidate_theme_cache(player)
            assert.equal(before + 1, sbz_ui.get_theme_config(player).protocol_version)
        end)

        it("caches per player", function()
            register("zz_c1", { colors = { text = "#111111" } })
            register("zz_c2", { colors = { text = "#222222" } })
            local bob = env.add_player("bob")
            select_theme("zz_c1")
            bob:get_meta():set_string("theme_name", "zz_c2")

            assert.equal("#111111", sbz_ui.get_theme_color(player, "text"))
            assert.equal("#222222", sbz_ui.get_theme_color(bob, "text"))
        end)
    end)

    describe("background", function()
        it("uses the theme's own background with its config substituted", function()
            register("zz_bg", {
                background = { image = "bg.png^[hsl:@@N" },
                settings = { N = { type = "int", default = 1, min = 0, max = 9, description = "N" } },
            })
            select_theme("zz_bg", { N = 6 })

            assert.equal("bg.png^[hsl:6", sbz_ui.get_theme_background(player))
        end)

        it("falls back to the default theme's background for themes without one", function()
            register("zz_nobg")
            select_theme("zz_nobg")

            local default_bg = sbz_ui.theme_data[sbz_ui.default_theme].background
            assert.is_not_nil(default_bg)
            assert.is_string(sbz_ui.get_theme_background(player))
            assert.not_equal("", sbz_ui.get_theme_background(player))
        end)

        it("tints slot icons only when the theme sets slot_icon_color", function()
            register("zz_icon", { slot_icon_color = "#abcdef" })
            register("zz_noicon")
            select_theme("zz_icon")
            assert.equal("x.png^[colorize:#abcdef:alpha", sbz_ui.get_slot_icon_texture(player, "x.png"))

            select_theme("zz_noicon")
            assert.equal("x.png", sbz_ui.get_slot_icon_texture(player, "x.png"))
        end)
    end)

    describe("list_bg", function()
        it("warns once when list_colors[1] would hide the texture", function()
            register("zz_lb", { list_bg = "slot.png", list_colors = { "#111111", "#222222", "#333333" } })
            select_theme("zz_lb")
            sbz_ui.update_theme(player)
            sbz_ui.update_theme(player)

            local count = 0
            for _, entry in ipairs(env.logs) do
                if entry.text:find("sets list_bg but list_colors[1] is opaque", 1, true) then count = count + 1 end
            end
            assert.equal(1, count)
        end)

        it("warns when list_colors is missing altogether", function()
            register("zz_lb2", { list_bg = "slot.png" })
            select_theme("zz_lb2")
            sbz_ui.update_theme(player)

            assert.is_truthy(env.log_matches("warning", "list_colors%[1%] is missing"))
        end)

        it("stays quiet for a translucent first color", function()
            function core.colorspec_to_table(spec)
                local alpha = tonumber(spec:sub(8, 9), 16)
                return { a = alpha or 255 }
            end
            register("zz_lb3", { list_bg = "slot.png", list_colors = { "#11111140", "#222222", "#333333" } })
            select_theme("zz_lb3")
            sbz_ui.update_theme(player)

            assert.is_nil(env.log_matches("warning", "zz_lb3' sets list_bg"))
        end)
    end)

    describe("find_missing_theme_textures", function()
        local tmp

        before_each(function()
            local lfs = require("lfs")
            tmp = os.tmpname()
            os.remove(tmp)
            lfs.mkdir(tmp)
            lfs.mkdir(tmp .. "/textures")
            local f = assert(io.open(tmp .. "/textures/other_mod_tex.png", "w"))
            f:close()
        end)

        after_each(function()
            os.remove(tmp .. "/textures/other_mod_tex.png")
            os.remove(tmp .. "/textures")
            os.remove(tmp)
        end)

        local function load_with_other_mod()
            env = sbz_env.load { mods = { zz_other = tmp } }
            return env
        end

        it("lists textures no mod provides, sorted and deduplicated", function()
            load_with_other_mod()
            local missing = sbz_ui.find_missing_theme_textures {
                button = { shared = "bgimg=zz_b.png;x=zz_a.png", states = { normal = ";bgimg=zz_b.png" } },
            }

            assert.same({ "zz_a.png", "zz_b.png" }, missing)
        end)

        it("accepts textures from any loaded mod, not only sbz_ui", function()
            load_with_other_mod()
            local own_texture = core.get_dir_list(sbz_env.root .. "/textures", false)[1]

            assert.same({}, sbz_ui.find_missing_theme_textures {
                background = { image = "other_mod_tex.png^[hsl:@@HUE" },
                custom_formspec = "image[0,0;1,1;" .. own_texture .. "]",
            })
        end)

        it("counts blank.png, unknown_item.png and unknown_node.png as present", function()
            load_with_other_mod()

            assert.same({}, sbz_ui.find_missing_theme_textures {
                custom_formspec = "blank.png unknown_item.png unknown_node.png",
            })
        end)

        it("reads every texture-bearing field", function()
            load_with_other_mod()
            local missing = sbz_ui.find_missing_theme_textures {
                button = {
                    shared = "bgimg=s.png",
                    states = { hovered = ";bgimg=hov.png" },
                    image_states = { pressed = ";bgimg=img_press.png" },
                },
                background = { image = "bg.png^[hsl:5" },
                custom_formspec = "image[0,0;1,1;cust.png]",
                list_bg = { "lb1.png", false, "lb2.jpg" },
                list_bg_hotbar = "hotbar.png",
            }

            assert.same(
                { "bg.png", "cust.png", "hotbar.png", "hov.png", "img_press.png", "lb1.png", "lb2.jpg", "s.png" },
                missing
            )
        end)

        it("accepts a string list_bg and ignores other extensions", function()
            load_with_other_mod()

            assert.same({ "one.png" }, sbz_ui.find_missing_theme_textures { list_bg = "one.png", custom_formspec = "file.txt" })
        end)

        it("returns nil when the engine cannot enumerate mods", function()
            core.get_modnames = nil

            assert.is_nil(sbz_ui.find_missing_theme_textures { custom_formspec = "x.png" })
        end)

        it("finds only the documented other-mod art missing from the built-in themes", function()
            -- docs/ARCHITECTURE.md: 14 theme_*.png textures ship with other mods of the game
            local distinct = {}
            for _, id in ipairs(sbz_ui.theme_order) do
                for _, texture in ipairs(sbz_ui.find_missing_theme_textures(sbz_ui.theme_data[id])) do
                    assert.matches("^theme_.*%.png$", texture)
                    distinct[texture] = true
                end
            end
            local count = 0
            for _ in pairs(distinct) do
                count = count + 1
            end
            assert.equal(14, count)
        end)

        it("finds nothing missing once the other mods' textures are loaded", function()
            for _, id in ipairs(sbz_ui.theme_order) do
                for _, texture in ipairs(sbz_ui.find_missing_theme_textures(sbz_ui.theme_data[id])) do
                    local f = assert(io.open(tmp .. "/textures/" .. texture, "w"))
                    f:close()
                end
            end
            local lfs = require("lfs")
            sbz_env.load { mods = { zz_other = tmp } }
            for _, id in ipairs(sbz_ui.theme_order) do
                assert.same({}, sbz_ui.find_missing_theme_textures(sbz_ui.theme_data[id]), id)
            end
            for file in lfs.dir(tmp .. "/textures") do
                os.remove(tmp .. "/textures/" .. file)
            end
        end)

        it("warns per theme when the mods finish loading, and immediately afterwards", function()
            load_with_other_mod()
            register("zz_tex", { custom_formspec = "image[0,0;1,1;zz_gone.png]" })
            assert.is_nil(env.log_matches("warning", "zz_gone.png")) -- other mods may still add it

            env.fire_mods_loaded()
            assert.is_truthy(env.log_matches("warning", "Theme 'zz_tex' uses texture 'zz_gone.png', which no mod provides"))

            register("zz_tex2", { custom_formspec = "image[0,0;1,1;zz_gone2.png]" })
            assert.is_truthy(env.log_matches("warning", "Theme 'zz_tex2' uses texture 'zz_gone2.png'"))
        end)
    end)

    describe("a broken theme", function()
        it("does not abort join: logs the error and clears the prepend", function()
            register("zz_broken", {
                colors = {
                    text = function()
                        error("boom")
                    end,
                },
            })
            select_theme("zz_broken")
            player:set_formspec_prepend("stale")

            assert.has_no.errors(function()
                env.join(player)
            end)
            assert.equal("", player.formspec_prepend)
            assert.is_truthy(env.log_matches("error", "Applying the theme of alice failed"))
            assert.is_truthy(env.log_matches("error", "boom"))
        end)

        it("recovers once the player picks a working theme", function()
            register("zz_broken", {
                colors = {
                    text = function()
                        error("boom")
                    end,
                },
            })
            select_theme("zz_broken")
            env.join(player)
            select_theme("gruvbox")
            env.join(player)

            assert.is_true(#player.formspec_prepend > 0)
        end)
    end)
end)
