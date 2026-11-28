-- Themes tab: theme list, config widgets, apply and reset (src/player_settings/themes_tab.lua).

describe("themes tab", function()
    local env, player
    local W = sbz_env.widgets

    local CLICK = "foley_click_generic"

    ---@param id string
    ---@param extra? table
    local function register(id, extra)
        local def = { name = id, description = id .. " theme" }
        for k, v in pairs(extra or {}) do
            def[k] = v
        end
        assert(sbz_ui.register_theme(id, def))
    end

    -- One setting of each plain type; custom_formspec shows the values in the prepend.
    local function register_cfg(extra)
        local def = {
            custom_formspec = "size=@@SIZE;name=@@NAME;flag=@@FLAG;",
            settings = {
                FLAG = { type = "bool", default = false, description = "Flag", when_true = "yes", when_false = "no" },
                SIZE = { type = "int", default = 5, min = 1, max = 10, description = "Size" },
                NAME = { type = "string", default = "bob", max_length = 5, description = "Name" },
            },
        }
        for k, v in pairs(extra or {}) do
            def[k] = v
        end
        register("zz_cfg", def)
        player:get_meta():set_string("theme_name", "zz_cfg")
    end

    local function select_theme(id)
        player:get_meta():set_string("theme_name", id)
    end

    local function screen()
        for _, s in ipairs(sbz_ui.settings_screens) do
            if s.name == "themes" then return s end
        end
        error("no themes screen")
    end

    ---@return table tree, table ctx
    local function build(ctx)
        ctx = ctx or {}
        ctx.form = ctx.form or {}
        return screen().build(player, ctx), ctx
    end

    -- Tree parts: [1] list panel, [2] right column with the config panel and the preview.
    local function list_of(tree)
        return tree[1][1]
    end

    local function config_of(tree)
        return tree[2][1][1]
    end

    local function preview_of(tree)
        return tree[2][2]
    end

    local function theme_button(tree, label)
        return assert(W.first(list_of(tree), { type = "Button", label = label }), "no button " .. label)
    end

    local function reset_button(tree)
        return assert(W.first(config_of(tree), { type = "Button", label = "Reset to defaults" }))
    end

    local function named(tree, widget_type, key)
        return assert(W.first(config_of(tree), { type = widget_type, name = "config_" .. key }), key)
    end

    ---Names of the config widgets, in order.
    local function config_names(tree)
        local names = {}
        for _, node in ipairs(W.find_all(config_of(tree), function(n)
            return type(n.name) == "string" and n.name:sub(1, 7) == "config_"
        end)) do
            names[#names + 1] = node.name
        end
        return names
    end

    local function count(name)
        local n = 0
        for _, played in ipairs(env.sounds) do
            if played == name then n = n + 1 end
        end
        return n
    end

    local function redraws()
        return env.inventory_redraws or 0
    end

    local function stored(id)
        local text = player:get_meta():get_string("theme_config_" .. id)
        return text ~= "" and core.deserialize(text) or nil
    end

    local function messages()
        local out = {}
        for _, m in ipairs(env.chat) do
            out[#out + 1] = m.to .. ": " .. m.text
        end
        return out
    end

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice")
        env.join(player)
    end)

    describe("registration", function()
        it("is the Themes tab with a build function", function()
            assert.equal("Themes", screen().display_name)
            assert.is_function(screen().build)
        end)

        it("is the first tab, so it is the default one", function()
            assert.equal("themes", sbz_ui.settings_screens[1].name)
        end)
    end)

    describe("layout", function()
        it("puts the theme list and a right column side by side with the column gap", function()
            local tree = build()

            assert.equal("HBox", tree.type)
            assert.equal(sbz_ui.metrics.column_gap, tree.spacing)
            assert.equal(2, #tree)
            assert.equal("VBox", tree[2].type)
            assert.is_true(tree[2].expand)
        end)

        it("wraps the list, the config and the preview in panels", function()
            local tree = build()

            assert.equal("Stack", tree[1].type)
            assert.equal("Stack", tree[2][1].type)
            assert.equal("Stack", preview_of(tree).type)
        end)

        it("lets the preview take the remaining height", function()
            assert.is_true(preview_of((build())).expand)
        end)

        it("embeds the preview of the selected theme, built with the same ctx", function()
            register("zz_a")
            select_theme("zz_a")
            local tree = build()

            assert.is_truthy(W.first(preview_of(tree), { type = "ScrollableVBox", name = "preview_body" }))
            assert.is_true(W.has_label(preview_of(tree), "(id: zz_a)"))
        end)

        it("shares the screen's ctx with the preview, so its click counter survives rebuilds", function()
            local tree, ctx = build({ clicks = 4 })
            local counter = W.first(preview_of(tree), { type = "Button", label = "Clicked 4 times" })

            W.click(counter, player, ctx)

            assert.equal(5, ctx.clicks)
            assert.is_truthy(W.first(preview_of((build(ctx))), { type = "Button", label = "Clicked 5 times" }))
        end)
    end)

    describe("theme list", function()
        it("starts with the Themes heading", function()
            local list = list_of((build()))

            assert.equal("Label", list[1].type)
            assert.equal("Themes", list[1].label)
        end)

        it("has one button per registered theme, in registration order", function()
            register("zz_a")
            register("zz_b")
            local list = list_of((build()))

            local labels = {}
            for _, button in ipairs(W.query(list, { type = "Button" })) do
                labels[#labels + 1] = button.label
            end
            local expected = {}
            for _, id in ipairs(sbz_ui.theme_order) do
                expected[#expected + 1] = sbz_ui.theme_data[id].name or id
            end
            assert.same(expected, labels)
            assert.equal("zz_a", labels[#labels - 1])
            assert.equal("zz_b", labels[#labels])
        end)

        it("labels a theme without a name by its id", function()
            assert(sbz_ui.register_theme("zz_anon", { description = "d" }))

            assert.is_truthy(W.first(list_of((build())), { type = "Button", label = "zz_anon" }))
        end)

        it("highlights only the selected theme, with the theme's neutral green", function()
            register("zz_a", { palette = { neutral_green = "#112233" } })
            register("zz_b")
            select_theme("zz_a")
            local tree = build()

            assert.same({ bgcolor = "#112233" }, theme_button(tree, "zz_a").style)
            assert.is_nil(theme_button(tree, "zz_b").style)
            assert.is_nil(theme_button(tree, sbz_ui.theme_data.space.name or "space").style)
        end)

        it("falls back to the default palette when the theme has none", function()
            register("zz_a")
            select_theme("zz_a")

            assert.same({ bgcolor = sbz_ui.default_palette.neutral_green }, theme_button((build()), "zz_a").style)
        end)

        it("ends with the theme description, escaped, bottom-aligned and expanding", function()
            register("zz_a", { description = "a <b> & more" })
            select_theme("zz_a")
            local list = list_of((build()))
            local text = list[#list]

            assert.equal("Hypertext", text.type)
            assert.is_true(text.expand)
            assert.equal(1, text.w)
            assert.equal(3, text.h)
            assert.is_truthy(text.text:find("<global valign=bottom halign=left>", 1, true))
            assert.is_truthy(text.text:find(core.hypertext_escape("a <b> & more"), 1, true))
        end)

        it("uses the roomy spacing and list width outside lite mode", function()
            local list = list_of((build()))

            assert.equal(0.3, list.spacing)
            assert.equal(2.8, list.min_w)
        end)
    end)

    describe("selecting a theme", function()
        local tree, ctx

        before_each(function()
            register("zz_a", { custom_formspec = "mark_a;" })
            register("zz_b", { custom_formspec = "mark_b;" })
            select_theme("zz_a")
            tree, ctx = build()
        end)

        it("stores the choice and applies it to the player", function()
            local result = W.click(theme_button(tree, "zz_b"), player, ctx)

            assert.is_true(result)
            assert.equal("zz_b", player:get_meta():get_string("theme_name"))
            assert.equal("zz_b", sbz_ui.get_theme_id(player))
            assert.is_truthy(player.formspec_prepend:find("mark_b;", 1, true))
            assert.is_nil(player.formspec_prepend:find("mark_a;", 1, true))
        end)

        it("rebuilds the inventory form once", function()
            local before = redraws()

            W.click(theme_button(tree, "zz_b"), player, ctx)

            assert.equal(before + 1, redraws())
        end)

        it("plays the click sound", function()
            local before = count(CLICK)

            W.click(theme_button(tree, "zz_b"), player, ctx)

            assert.equal(before + 1, count(CLICK))
        end)

        it("forgets the remembered config values but keeps other form values", function()
            ctx.form.config_SIZE = "9"
            ctx.form.other_config_x = "keep"
            ctx.form.search = "keep"

            W.click(theme_button(tree, "zz_b"), player, ctx)

            assert.is_nil(ctx.form.config_SIZE)
            assert.equal("keep", ctx.form.other_config_x)
            assert.equal("keep", ctx.form.search)
        end)

        it("does nothing for the theme that is already selected", function()
            local before = redraws()
            ctx.form.config_SIZE = "9"
            player:set_formspec_prepend("untouched")

            local result = W.click(theme_button(tree, "zz_a"), player, ctx)

            assert.is_false(result)
            assert.equal("zz_a", player:get_meta():get_string("theme_name"))
            assert.equal(before, redraws())
            assert.equal("untouched", player.formspec_prepend)
            assert.equal("9", ctx.form.config_SIZE)
        end)

        it("still plays the click sound for the selected theme", function()
            local before = count(CLICK)

            W.click(theme_button(tree, "zz_a"), player, ctx)

            assert.equal(before + 1, count(CLICK))
        end)
    end)

    describe("config panel", function()
        it("starts with the Theme configuration heading", function()
            local config = config_of((build()))

            assert.equal("Theme configuration", config[1].label)
            assert.equal(0.3, config.spacing)
        end)

        it("says so when the theme has no settings, and offers no reset", function()
            register("zz_plain")
            select_theme("zz_plain")
            local tree = build()
            local config = config_of(tree)

            assert.equal(2, #config)
            assert.equal("This theme cannot be configured", config[2].label)
            assert.same({}, config_names(tree))
            assert.is_nil(W.first(config, { type = "Button" }))
        end)

        it("offers reset but no widgets for an empty settings table", function()
            register("zz_empty", { settings = {} })
            select_theme("zz_empty")
            local tree = build()

            assert.is_false(W.has_label(config_of(tree), "This theme cannot be configured"))
            assert.same({}, config_names(tree))
            assert.is_truthy(reset_button(tree))
        end)

        it("lists the widgets sorted by setting name, then the reset button", function()
            local settings = {}
            for _, key in ipairs { "ZED", "ALPHA", "MID", "BETA", "OMEGA" } do
                settings[key] = { type = "int", default = 1, min = 0, max = 10, description = key }
            end
            register("zz_many", { settings = settings })
            select_theme("zz_many")
            local tree = build()
            local config = config_of(tree)

            assert.same({
                "config_ALPHA",
                "config_BETA",
                "config_MID",
                "config_OMEGA",
                "config_ZED",
            }, config_names(tree))
            local last = config[#config]
            assert.equal("Button", last.type)
            assert.equal("Reset to defaults", last.label)
            assert.equal("left", last.align_h)
        end)

        it("uses the compact spacing and list width in lite mode", function()
            sbz_ui.set_setting(player, "lite", true)
            local tree = build()

            assert.equal(0.15, config_of(tree).spacing)
            assert.equal(0.15, list_of(tree).spacing)
            assert.equal(2.4, list_of(tree).min_w)
        end)

        it("gives the description less room in lite mode", function()
            sbz_ui.set_setting(player, "lite", true)
            local list = list_of((build()))

            assert.equal(1.5, list[#list].h)
        end)
    end)

    describe("config widgets", function()
        describe("checkbox", function()
            it("is used for bool settings, labelled with the description", function()
                register_cfg()
                local box = named(build(), "Checkbox", "FLAG")

                assert.equal("Flag", box.label)
                assert.is_false(box.selected)
            end)

            it("shows the stored value", function()
                register_cfg()
                player:get_meta():set_string("theme_config_zz_cfg", core.serialize { FLAG = true })

                assert.is_true(named(build(), "Checkbox", "FLAG").selected)
            end)

            it("ignores a widget property on a bool setting", function()
                register("zz_w", {
                    settings = { FLAG = { type = "bool", default = true, description = "F", widget = "slider" } },
                })
                select_theme("zz_w")

                assert.is_truthy(named(build(), "Checkbox", "FLAG"))
            end)
        end)

        describe("field", function()
            it("is used for int and string settings, showing the value as text", function()
                register_cfg()
                local tree = build()

                local size = named(tree, "Field", "SIZE")
                assert.equal("Size", size.label)
                assert.equal("5", size.default)
                assert.is_true(size.enter_after_edit)
                assert.equal("bob", named(tree, "Field", "NAME").default)
            end)

            it("shows the stored value", function()
                register_cfg()
                player:get_meta():set_string("theme_config_zz_cfg", core.serialize { SIZE = 8, NAME = "ann" })
                local tree = build()

                assert.equal("8", named(tree, "Field", "SIZE").default)
                assert.equal("ann", named(tree, "Field", "NAME").default)
            end)

            it("is empty for a setting that has no value", function()
                register("zz_nil", { settings = { NAME = { type = "string", description = "N" } } })
                select_theme("zz_nil")

                assert.equal("", named(build(), "Field", "NAME").default)
            end)

            it("is used for a float setting", function()
                register("zz_f", { settings = { K = { type = "float", default = 0.5, description = "K" } } })
                select_theme("zz_f")

                assert.equal("0.5", named(build(), "Field", "K").default)
            end)

            it("is used when a slider has no range", function()
                register("zz_nr", {
                    settings = {
                        A = { type = "int", default = 1, min = 0, widget = "slider", description = "A" },
                        B = { type = "int", default = 1, max = 5, widget = "slider", description = "B" },
                    },
                })
                select_theme("zz_nr")
                local tree = build()

                assert.is_truthy(named(tree, "Field", "A"))
                assert.is_truthy(named(tree, "Field", "B"))
                assert.is_nil(W.first(config_of(tree), { type = "Scrollbar" }))
            end)

            it("is used when a slider is asked for on a string setting", function()
                register("zz_ss", {
                    settings = { S = { type = "string", default = "x", min = 0, max = 9, widget = "slider", description = "S" } },
                })
                select_theme("zz_ss")

                assert.is_truthy(named(build(), "Field", "S"))
            end)

            it("is used when the widget is field, even with a range", function()
                register("zz_ff", {
                    settings = { N = { type = "int", default = 1, min = 0, max = 9, widget = "field", description = "N" } },
                })
                select_theme("zz_ff")

                assert.is_truthy(named(build(), "Field", "N"))
            end)
        end)

        describe("slider", function()
            local function register_slider(min, max, default, type_name)
                register("zz_sl", {
                    settings = {
                        LEVEL = {
                            type = type_name or "int",
                            default = default,
                            min = min,
                            max = max,
                            widget = "slider",
                            description = "Level",
                        },
                    },
                })
                select_theme("zz_sl")
            end

            ---@return table vbox
            local function slider_box(tree)
                local box = config_of(tree)[2]
                assert.equal("VBox", box.type)
                return box
            end

            it("is a labelled row with the value, the scrollbar options and the scrollbar", function()
                register_slider(0, 100, 30)
                local box = slider_box(build())

                assert.equal(0.1, box.spacing)
                assert.equal("Level", box[1].label)
                local row = box[2]
                assert.equal("HBox", row.type)
                assert.equal(0.2, row.spacing)
                assert.equal("Label", row[1].type)
                assert.equal("30", row[1].label)
                assert.equal(1.6, row[1].min_w)
                assert.equal("ScrollbarOptions", row[2].type)
                assert.equal("Scrollbar", row[3].type)
            end)

            it("configures a horizontal scrollbar named after the setting", function()
                register_slider(0, 100, 30)
                local bar = named(build(), "Scrollbar", "LEVEL")

                assert.equal("horizontal", bar.orientation)
                assert.equal(1, bar.w)
                assert.equal(0.4, bar.h)
                assert.is_true(bar.expand)
                assert.equal(30, bar.value)
            end)

            it("sets the range and steps of the scrollbar", function()
                register_slider(10, 110, 30)
                local opts = W.first(config_of((build())), { type = "ScrollbarOptions" }).opts

                assert.equal(10, opts.min)
                assert.equal(110, opts.max)
                assert.equal(1, opts.smallstep)
                assert.equal(10, opts.largestep)
                assert.equal(5, opts.thumbsize)
            end)

            it("sizes the thumb to a twentieth of the range, rounded up, at least 1", function()
                local cases = { { 0, 41, 3 }, { 0, 10, 1 }, { 0, 5, 1 }, { 5, 5, 1 }, { 0, 200, 10 } }
                for _, case in ipairs(cases) do
                    local sub_env = sbz_env.load()
                    local p = sub_env.add_player("bob")
                    sub_env.join(p)
                    assert(sbz_ui.register_theme("zz_th", {
                        name = "t",
                        description = "t",
                        settings = {
                            L = { type = "int", default = case[1], min = case[1], max = case[2], widget = "slider", description = "L" },
                        },
                    }))
                    p:get_meta():set_string("theme_name", "zz_th")
                    local tree = screen().build(p, { form = {} })

                    local opts = W.first(config_of(tree), { type = "ScrollbarOptions" }).opts
                    assert.equal(case[3], opts.thumbsize, ("range %d..%d"):format(case[1], case[2]))
                end
            end)

            it("shows the stored value", function()
                register_slider(0, 100, 30)
                player:get_meta():set_string("theme_config_zz_sl", core.serialize { LEVEL = 77 })
                local tree = build()

                assert.equal(77, named(tree, "Scrollbar", "LEVEL").value)
                assert.equal("77", slider_box(tree)[2][1].label)
            end)

            it("falls back to the minimum when there is no value", function()
                register_slider(4, 100, nil)
                local tree = build()

                assert.equal(4, named(tree, "Scrollbar", "LEVEL").value)
                assert.equal("4", slider_box(tree)[2][1].label)
            end)

            it("works for float settings", function()
                register_slider(0, 1, 0.5, "float")
                local tree = build()

                assert.equal(0.5, named(tree, "Scrollbar", "LEVEL").value)
                assert.equal("0.5", slider_box(tree)[2][1].label)
            end)
        end)
    end)

    describe("applying config", function()
        local tree, ctx

        before_each(function()
            register_cfg()
            tree, ctx = build()
        end)

        local function apply_via_checkbox()
            return W.click(named(tree, "Checkbox", "FLAG"), player, ctx)
        end

        it("stores a changed value with the full config and applies it", function()
            ctx.form.config_FLAG = true

            local result = apply_via_checkbox()

            assert.is_true(result)
            assert.same({ FLAG = true, SIZE = 5, NAME = "bob" }, stored("zz_cfg"))
            assert.is_truthy(player.formspec_prepend:find("flag=yes;", 1, true))
        end)

        it("rebuilds the inventory form once", function()
            local before = redraws()
            ctx.form.config_FLAG = true

            apply_via_checkbox()

            assert.equal(before + 1, redraws())
        end)

        it("stores under the selected theme only", function()
            register("zz_other", { settings = { X = { type = "int", default = 1, description = "X" } } })
            player:get_meta():set_string("theme_config_zz_other", core.serialize { X = 3 })
            ctx.form.config_FLAG = true

            apply_via_checkbox()

            assert.same({ X = 3 }, stored("zz_other"))
        end)

        it("accepts text for a number and stores it as a number", function()
            ctx.form.config_SIZE = "8"

            local redraw = named(tree, "Field", "SIZE").on_key_enter(player, ctx)

            assert.is_true(redraw)
            assert.equal(8, stored("zz_cfg").SIZE)
            assert.is_truthy(player.formspec_prepend:find("size=8;", 1, true))
        end)

        it("does nothing when the value equals the stored one", function()
            local before = redraws()
            ctx.form.config_FLAG = false
            ctx.form.config_SIZE = "5"
            ctx.form.config_NAME = "bob"
            player:set_formspec_prepend("untouched")

            local result = apply_via_checkbox()

            assert.is_false(result)
            assert.is_nil(stored("zz_cfg"))
            assert.equal(before, redraws())
            assert.equal("untouched", player.formspec_prepend)
            assert.same({}, messages())
        end)

        it("does nothing when the form holds no config values", function()
            ctx.form.search = "x"

            assert.is_false(apply_via_checkbox())
            assert.is_nil(stored("zz_cfg"))
        end)

        it("ignores config keys that are not settings of the theme", function()
            ctx.form.config_GHOST = "boom"

            assert.is_false(apply_via_checkbox())
            assert.equal("boom", ctx.form.config_GHOST)
            assert.same({}, messages())
        end)

        it("stores nothing more on a second identical apply", function()
            ctx.form.config_SIZE = "8"
            named(tree, "Field", "SIZE").on_key_enter(player, ctx)
            local before = redraws()

            local result = named(tree, "Field", "SIZE").on_key_enter(player, ctx)

            assert.is_false(result)
            assert.equal(before, redraws())
        end)

        describe("invalid values", function()
            local cases = {
                { "SIZE", "abc", "Value needs to be a number" },
                { "SIZE", "5.5", "Value is an integer, meaning that it can't have a decimal part" },
                { "SIZE", "11", "Value too large, max value: 10" },
                { "SIZE", "0", "Value too small, min value: 1" },
                { "NAME", "toolong", "Value too long, max length: 5" },
                { "NAME", "a\nb", "Value contains invalid characters" },
            }

            for _, case in ipairs(cases) do
                it(("reports %s=%q to the player"):format(case[1], case[2]), function()
                    ctx.form["config_" .. case[1]] = case[2]

                    named(tree, "Field", case[1]).on_key_enter(player, ctx)

                    assert.same({ "alice: Issue while configuring: " .. case[3] }, messages())
                end)
            end

            it("clears the form value so the stored one shows again, and asks for a redraw", function()
                ctx.form.config_SIZE = "99"

                local redraw = named(tree, "Field", "SIZE").on_key_enter(player, ctx)

                assert.is_true(redraw)
                assert.is_nil(ctx.form.config_SIZE)
            end)

            it("stores nothing and does not rebuild the inventory", function()
                local before = redraws()
                ctx.form.config_SIZE = "99"

                named(tree, "Field", "SIZE").on_key_enter(player, ctx)

                assert.is_nil(stored("zz_cfg"))
                assert.equal(before, redraws())
            end)

            it("keeps valid values and reports only the invalid ones", function()
                ctx.form.config_FLAG = true
                ctx.form.config_SIZE = "99"
                ctx.form.config_NAME = "ann"

                local redraw = apply_via_checkbox()

                assert.is_true(redraw)
                assert.same({ FLAG = true, SIZE = 5, NAME = "ann" }, stored("zz_cfg"))
                assert.same({ "alice: Issue while configuring: Value too large, max value: 10" }, messages())
                assert.is_nil(ctx.form.config_SIZE)
                assert.is_true(ctx.form.config_FLAG)
                assert.equal("ann", ctx.form.config_NAME)
            end)

            it("reports every invalid value", function()
                ctx.form.config_SIZE = "abc"
                ctx.form.config_NAME = "toolong"

                apply_via_checkbox()

                assert.equal(2, #messages())
                assert.is_nil(ctx.form.config_SIZE)
                assert.is_nil(ctx.form.config_NAME)
            end)

            it("rejects a non-boolean value for a checkbox", function()
                ctx.form.config_FLAG = "true"

                assert.is_true(apply_via_checkbox())
                assert.same({ "alice: Issue while configuring: Invalid boolean input" }, messages())
                assert.is_nil(stored("zz_cfg"))
            end)
        end)

        describe("by widget", function()
            it("applies from the checkbox with the click sound", function()
                local before = count(CLICK)
                ctx.form.config_FLAG = true

                apply_via_checkbox()

                assert.equal(before + 1, count(CLICK))
            end)

            it("applies from Enter in a field without a click sound", function()
                local before = count(CLICK)
                ctx.form.config_NAME = "ann"

                local redraw = named(tree, "Field", "NAME").on_key_enter(player, ctx)

                assert.is_true(redraw)
                assert.equal("ann", stored("zz_cfg").NAME)
                assert.equal(before, count(CLICK))
            end)

            it("applies from a slider without a click sound", function()
                register("zz_sl", {
                    settings = { LEVEL = { type = "int", default = 1, min = 0, max = 100, widget = "slider", description = "L" } },
                })
                select_theme("zz_sl")
                local sl_tree, sl_ctx = build()
                local before = count(CLICK)
                sl_ctx.form.config_LEVEL = 40

                local redraw = W.click(named(sl_tree, "Scrollbar", "LEVEL"), player, sl_ctx)

                assert.is_true(redraw)
                assert.equal(40, stored("zz_sl").LEVEL)
                assert.equal(before, count(CLICK))
            end)

            it("rejects a slider value outside the range", function()
                register("zz_sl", {
                    settings = { LEVEL = { type = "int", default = 1, min = 0, max = 100, widget = "slider", description = "L" } },
                })
                select_theme("zz_sl")
                local sl_tree, sl_ctx = build()
                sl_ctx.form.config_LEVEL = 400

                W.click(named(sl_tree, "Scrollbar", "LEVEL"), player, sl_ctx)

                assert.is_nil(stored("zz_sl"))
                assert.equal(1, #messages())
            end)
        end)
    end)

    describe("reset to defaults", function()
        local tree, ctx

        before_each(function()
            register_cfg()
            player:get_meta():set_string("theme_config_zz_cfg", core.serialize { FLAG = true, SIZE = 9, NAME = "ann" })
            tree, ctx = build()
        end)

        it("clears the stored config so the defaults apply again", function()
            local result = W.click(reset_button(tree), player, ctx)

            assert.is_true(result)
            assert.equal("", player:get_meta():get_string("theme_config_zz_cfg"))
            assert.same({ FLAG = false, SIZE = 5, NAME = "bob" }, sbz_ui.get_theme_config(player, true))
        end)

        it("applies the defaults to the player and rebuilds the inventory once", function()
            local before = redraws()

            W.click(reset_button(tree), player, ctx)

            assert.equal(before + 1, redraws())
            assert.is_truthy(player.formspec_prepend:find("size=5;", 1, true))
            assert.is_truthy(player.formspec_prepend:find("flag=no;", 1, true))
        end)

        it("forgets the remembered config values but keeps other form values", function()
            ctx.form.config_SIZE = "12"
            ctx.form.config_NAME = "x"
            ctx.form.other_config_x = "keep"
            ctx.form.search = "keep"

            W.click(reset_button(tree), player, ctx)

            assert.is_nil(ctx.form.config_SIZE)
            assert.is_nil(ctx.form.config_NAME)
            assert.equal("keep", ctx.form.other_config_x)
            assert.equal("keep", ctx.form.search)
        end)

        it("plays the click sound", function()
            local before = count(CLICK)

            W.click(reset_button(tree), player, ctx)

            assert.equal(before + 1, count(CLICK))
        end)

        it("leaves the other themes' stored configs alone", function()
            register("zz_other", { settings = { X = { type = "int", default = 1, description = "X" } } })
            player:get_meta():set_string("theme_config_zz_other", core.serialize { X = 3 })

            W.click(reset_button(tree), player, ctx)

            assert.same({ X = 3 }, stored("zz_other"))
        end)

        it("only drops the form values, with no rebuild, when nothing was stored", function()
            player:get_meta():set_string("theme_config_zz_cfg", "")
            local before = redraws()
            ctx.form.config_SIZE = "12"
            player:set_formspec_prepend("untouched")

            local result = W.click(reset_button(tree), player, ctx)

            assert.is_true(result)
            assert.is_nil(ctx.form.config_SIZE)
            assert.equal(before, redraws())
            assert.equal("untouched", player.formspec_prepend)
        end)

        it("shows the defaults in the rebuilt widgets", function()
            W.click(reset_button(tree), player, ctx)
            local rebuilt = build(ctx)

            assert.equal("5", named(rebuilt, "Field", "SIZE").default)
            assert.is_false(named(rebuilt, "Checkbox", "FLAG").selected)
        end)
    end)
end)
