-- Page and tab button API (API.md "Pages and buttons").

describe("pages and buttons", function()
    local env, player

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice")
    end)

    it("runs on_leave then on_enter when changing pages, and nothing for the same page", function()
        local calls = {}
        sbz_ui.register_page("pg_a", {
            build = function() end,
            on_enter = function(_, _, from)
                calls[#calls + 1] = "enter_a<-" .. from
            end,
            on_leave = function(_, ctx, to)
                calls[#calls + 1] = "leave_a->" .. to .. " (still on " .. ctx.page .. ")"
            end,
        })
        local ctx = sbz_ui.get_context(player)

        sbz_ui.change_page(player, ctx, "pg_a")
        sbz_ui.change_page(player, ctx, "pg_a")
        sbz_ui.change_page(player, ctx, "craft")

        assert.same({ "enter_a<-craft", "leave_a->craft (still on pg_a)" }, calls)
        assert.equal("craft", ctx.page)
    end)

    it("orders tab buttons by `order`, keeping registration order for ties", function()
        local function def(order)
            return { texture_name = "blank.png", tooltip = "t", order = order }
        end
        sbz_ui.register_button("btn_late", def(sbz_ui.button_order.default))
        sbz_ui.register_button("btn_first", def(1))
        sbz_ui.register_button("btn_tie_1", def(55))
        sbz_ui.register_button("btn_tie_2", def(55))

        local names = {}
        for _, button in ipairs(sbz_ui.buttons) do
            names[#names + 1] = button.name
        end

        assert.equal("btn_first", names[1])
        assert.equal("to_core", names[#names]) -- always last
        assert.is_true(table.indexof(names, "btn_tie_1") < table.indexof(names, "btn_tie_2"))
        assert.is_true(table.indexof(names, "btn_tie_2") < table.indexof(names, "btn_late"))
    end)

    ---Error message of a call that must fail.
    local function err_of(fn)
        local ok, err = pcall(fn)
        assert.is_false(ok, "expected an error")
        return tostring(err)
    end

    local function button_names()
        local names = {}
        for _, def in ipairs(sbz_ui.buttons) do
            names[#names + 1] = def.name
        end
        return names
    end

    local function valid_button(extra)
        local def = { texture_name = "blank.png", tooltip = "t" }
        for k, v in pairs(extra or {}) do
            def[k] = v
        end
        return def
    end

    describe("register_page", function()
        it("rejects a duplicate name", function()
            sbz_ui.register_page("pg_dup", { build = function() end })

            assert.matches("already registered", err_of(function()
                sbz_ui.register_page("pg_dup", { build = function() end })
            end))
        end)

        it("rejects a def without a function build", function()
            assert.matches("build must be a function", err_of(function()
                sbz_ui.register_page("pg_x", {})
            end))
            assert.matches("build must be a function", err_of(function()
                sbz_ui.register_page("pg_x", { build = "nope" })
            end))
            assert.is_nil(sbz_ui.pages.pg_x)
        end)

        it("rejects bad hooks, a non-table def and a non-string name", function()
            assert.matches("on_enter must be a function", err_of(function()
                sbz_ui.register_page("pg_x", { build = function() end, on_enter = 1 })
            end))
            assert.matches("on_leave must be a function", err_of(function()
                sbz_ui.register_page("pg_x", { build = function() end, on_leave = true })
            end))
            assert.matches("def must be a table", err_of(function()
                sbz_ui.register_page("pg_x", "def")
            end))
            assert.matches("name must be a string", err_of(function()
                sbz_ui.register_page(42, { build = function() end })
            end))
        end)
    end)

    describe("override_page", function()
        it("merges into the same def table and logs the override", function()
            local def = { build = function() end }
            sbz_ui.register_page("pg_o", def)
            local new_build = function() end

            sbz_ui.override_page("pg_o", { build = new_build })

            assert.equal(def, sbz_ui.pages.pg_o)
            assert.equal(new_build, def.build)
            assert.is_truthy(env.log_matches("action", "Overriding page 'pg_o'"))
        end)

        it("accepts a partial def without build", function()
            local build = function() end
            sbz_ui.register_page("pg_o", { build = build })

            sbz_ui.override_page("pg_o", { on_enter = function() end })

            assert.equal(build, sbz_ui.pages.pg_o.build)
        end)

        it("rejects an unregistered page and invalid fields", function()
            assert.matches("not registered", err_of(function()
                sbz_ui.override_page("pg_missing", { build = function() end })
            end))
            sbz_ui.register_page("pg_o", { build = function() end })
            assert.matches("build must be a function", err_of(function()
                sbz_ui.override_page("pg_o", { build = 5 })
            end))
            assert.matches("on_leave must be a function", err_of(function()
                sbz_ui.override_page("pg_o", { on_leave = "x" })
            end))
        end)
    end)

    describe("register_button", function()
        it("raises on the old `image` and `action` field names", function()
            assert.matches("`image` was renamed to `texture_name`", err_of(function()
                sbz_ui.register_button("btn_old", valid_button { image = "x.png" })
            end))
            assert.matches("`action` was renamed to `on_event`", err_of(function()
                sbz_ui.register_button("btn_old", valid_button { action = function() end })
            end))
            assert.equal(-1, table.indexof(button_names(), "btn_old"))
        end)

        it("rejects a duplicate name", function()
            sbz_ui.register_button("btn_dup", valid_button())

            assert.matches("already registered", err_of(function()
                sbz_ui.register_button("btn_dup", valid_button())
            end))
        end)

        it("requires texture_name and tooltip as a string or function", function()
            assert.matches("texture_name must be", err_of(function()
                sbz_ui.register_button("btn_x", { tooltip = "t" })
            end))
            assert.matches("tooltip must be", err_of(function()
                sbz_ui.register_button("btn_x", { texture_name = "a.png" })
            end))
            assert.matches("tooltip must be", err_of(function()
                sbz_ui.register_button("btn_x", valid_button { tooltip = 5 })
            end))
            sbz_ui.register_button("btn_fn", {
                texture_name = function() return "a.png" end,
                tooltip = function() return "t" end,
            })
            assert.is_true(table.indexof(button_names(), "btn_fn") > 0)
        end)

        it("validates order, hide_lite, on_event and condition", function()
            assert.matches("order must be a number", err_of(function()
                sbz_ui.register_button("btn_x", valid_button { order = "1" })
            end))
            assert.matches("order must be a number", err_of(function()
                sbz_ui.register_button("btn_x", valid_button { order = 0 / 0 })
            end))
            assert.matches("hide_lite must be a boolean", err_of(function()
                sbz_ui.register_button("btn_x", valid_button { hide_lite = "yes" })
            end))
            assert.matches("on_event must be a function", err_of(function()
                sbz_ui.register_button("btn_x", valid_button { on_event = "f" })
            end))
            assert.matches("condition must be a function", err_of(function()
                sbz_ui.register_button("btn_x", valid_button { condition = true })
            end))
        end)

        it("stores the name in the def and defaults the order", function()
            local def = valid_button()
            sbz_ui.register_button("btn_def", def)

            assert.equal("btn_def", def.name)
            assert.equal(sbz_ui.button_order.default, def.order)
        end)

        it("lists the built-in buttons in the documented order", function()
            local names = button_names()
            local idx = function(n) return table.indexof(names, n) end

            assert.is_true(idx("crafting_grid") < idx("recipe_page"))
            assert.is_true(idx("recipe_page") < idx("fullbright"))
            assert.is_true(idx("fullbright") < idx("settings"))
            assert.is_true(idx("settings") < idx("equipment"))
            assert.is_true(idx("equipment") < idx("waypoints"))
            assert.is_true(idx("waypoints") < idx("clear_inventory"))
            assert.equal("to_core", names[#names])
        end)
    end)

    describe("override_button", function()
        it("moves the button when `order` is passed", function()
            sbz_ui.register_button("btn_a", valid_button { order = 5 })
            sbz_ui.register_button("btn_b", valid_button { order = 6 })

            sbz_ui.override_button("btn_a", { order = 7 })

            local names = button_names()
            assert.is_true(table.indexof(names, "btn_b") < table.indexof(names, "btn_a"))
        end)

        it("keeps the position when `order` is not passed", function()
            sbz_ui.register_button("btn_a", valid_button { order = 5 })
            sbz_ui.register_button("btn_b", valid_button { order = 6 })
            local before = table.indexof(button_names(), "btn_a")

            sbz_ui.override_button("btn_a", { tooltip = "new" })

            assert.equal(before, table.indexof(button_names(), "btn_a"))
        end)

        it("merges fields into the same def", function()
            local def = valid_button()
            sbz_ui.register_button("btn_m", def)

            sbz_ui.override_button("btn_m", { tooltip = "changed" })

            assert.equal("changed", def.tooltip)
            assert.equal("blank.png", def.texture_name)
        end)

        it("rejects an unknown button, a rename and the old field names", function()
            assert.matches("not registered", err_of(function()
                sbz_ui.override_button("btn_missing", { tooltip = "t" })
            end))
            sbz_ui.register_button("btn_m", valid_button())
            assert.matches("name cannot be changed", err_of(function()
                sbz_ui.override_button("btn_m", { name = "other" })
            end))
            assert.matches("renamed to `on_event`", err_of(function()
                sbz_ui.override_button("btn_m", { action = function() end })
            end))
        end)

        it("allows passing the same name", function()
            sbz_ui.register_button("btn_m", valid_button())

            assert.has_no.errors(function()
                sbz_ui.override_button("btn_m", { name = "btn_m", tooltip = "x" })
            end)
        end)
    end)

    describe("change_page", function()
        it("falls back to the default page for an unknown page, with a warning", function()
            local ctx = sbz_ui.get_context(player)
            sbz_ui.change_page(player, ctx, "pg_a_missing")
            assert.equal(sbz_ui.default, ctx.page)

            sbz_ui.register_page("pg_b", { build = function() end })
            sbz_ui.change_page(player, ctx, "pg_b")
            sbz_ui.change_page(player, ctx, "pg_gone")

            assert.equal(sbz_ui.default, ctx.page)
            assert.is_truthy(env.log_matches("warning", "Cannot open unknown page 'pg_gone'"))
        end)

        it("requires a string page", function()
            assert.matches("page must be a string", err_of(function()
                sbz_ui.change_page(player, sbz_ui.get_context(player), nil)
            end))
        end)

        it("clears the notice even for the same page", function()
            local ctx = sbz_ui.get_context(player)
            ctx.notice = "old"

            sbz_ui.change_page(player, ctx, ctx.page)

            assert.is_nil(ctx.notice)
        end)

        it("still moves when the old page has no def", function()
            local ctx = sbz_ui.get_context(player)
            ctx.page = "pg_vanished"

            assert.has_no.errors(function()
                sbz_ui.change_page(player, ctx, "recipe_page")
            end)
            assert.equal("recipe_page", ctx.page)
        end)
    end)

    describe("the tab strip", function()
        local ctx, style

        before_each(function()
            ctx = sbz_ui.get_context(player)
            style = sbz_ui.get_style(player)
        end)

        ---ImageButton or Image widget whose tooltip/texture matches.
        local function strip_widget(tooltip)
            local tree = sbz_ui.tab_buttons(player, ctx, style)
            return sbz_env.widgets.first(tree, { tooltip = tooltip })
        end

        it("hides a button whose condition is false", function()
            sbz_ui.register_button("btn_c", valid_button { tooltip = "Cond", condition = function() return false end })

            assert.is_nil(strip_widget("Cond"))
            local greyed = sbz_env.widgets.query(sbz_ui.tab_buttons(player, ctx, style), { type = "Image" })
            assert.equal(0, #greyed)
        end)

        it("greys it out as a plain image when hide_disabled_buttons is off", function()
            sbz_ui.register_button("btn_c", valid_button {
                texture_name = "grey_me.png",
                condition = function() return false end,
            })
            sbz_ui.set_setting(player, "hide_disabled_buttons", false)

            local mine = sbz_env.widgets.query(sbz_ui.tab_buttons(player, ctx, style), {
                type = "Image",
                texture_name = "grey_me.png^[colorize:#808080:alpha",
            })

            assert.equal(1, #mine)
            assert.is_nil(mine[1].on_event)
        end)

        it("shows a button whose condition is true", function()
            sbz_ui.register_button("btn_c", valid_button { tooltip = "Cond", condition = function() return true end })

            assert.equal("ImageButton", strip_widget("Cond").type)
        end)

        it("resolves texture_name and tooltip functions per player", function()
            sbz_ui.register_button("btn_f", {
                texture_name = function(p) return p:get_player_name() .. ".png" end,
                tooltip = function(p) return "Hi " .. p:get_player_name() end,
            })

            local widget = strip_widget("Hi alice")

            assert.equal("alice.png", widget.texture_name)
        end)

        it("strips registry-only fields and sizes the button from the style", function()
            sbz_ui.register_button("btn_s", valid_button { tooltip = "S", order = 3, hide_lite = false })

            local widget = strip_widget("S")

            assert.is_nil(widget.condition)
            assert.is_nil(widget.order)
            assert.is_nil(widget.hide_lite)
            assert.equal(style.btn_size, widget.w)
            assert.equal(style.btn_size, widget.h)
        end)

        it("names only styled buttons", function()
            sbz_ui.register_button("btn_plain", valid_button { tooltip = "Plain" })
            sbz_ui.register_button("btn_styled", valid_button { tooltip = "Styled", style = { bgimg = "x.png" } })

            assert.is_nil(strip_widget("Plain").name)
            assert.equal("btn_styled", strip_widget("Styled").name)
        end)

        it("hides hide_lite buttons in lite layout only", function()
            sbz_ui.register_button("btn_h", valid_button { tooltip = "Hide", hide_lite = true })

            assert.is_not_nil(strip_widget("Hide"))
            style = sbz_ui.get_layout_style(true)
            assert.is_nil(strip_widget("Hide"))
        end)

        describe("clicking", function()
            it("opens the page of the same name when there is no on_event", function()
                sbz_ui.register_page("pg_c", { build = function() end })
                sbz_ui.register_button("pg_c", valid_button { tooltip = "Open" })

                local redraw = strip_widget("Open").on_event(player, ctx)

                assert.is_true(redraw)
                assert.equal("pg_c", ctx.page)
                assert.equal("foley_click_generic", env.sounds[1])
            end)

            it("runs on_event instead, and redraws only when it returns true", function()
                local result = true
                sbz_ui.register_button("btn_e", valid_button {
                    tooltip = "Act",
                    on_event = function() return result end,
                })
                local before = ctx.page

                assert.is_true(strip_widget("Act").on_event(player, ctx))
                result = "yes"
                assert.is_false(strip_widget("Act").on_event(player, ctx))
                result = nil
                assert.is_false(strip_widget("Act").on_event(player, ctx))
                assert.equal(before, ctx.page)
            end)

            it("clears the notice when running an on_event button", function()
                sbz_ui.register_button("btn_e", valid_button { tooltip = "Act", on_event = function() end })
                ctx.notice = "stale"

                strip_widget("Act").on_event(player, ctx)

                assert.is_nil(ctx.notice)
            end)

            it("refuses a button that became disabled after it was drawn", function()
                local allowed = true
                local ran = false
                sbz_ui.register_button("btn_d", valid_button {
                    tooltip = "Dis",
                    condition = function() return allowed end,
                    on_event = function() ran = true end,
                })
                local widget = strip_widget("Dis")
                allowed = false

                local redraw = widget.on_event(player, ctx)

                assert.is_true(redraw)
                assert.is_false(ran)
                assert.equal("Action disallowed. Preconditions not met.", ctx.notice)
            end)
        end)
    end)

    describe("API.md", function()
        it("names only button_order keys that exist", function()
            local file = assert(io.open(sbz_env.root .. "/API.md", "r"))
            local text = file:read("*a")
            file:close()

            for key in text:gmatch("sbz_ui%.button_order%.([%w_]+)") do
                assert.is_not_nil(sbz_ui.button_order[key], "API.md mentions button_order." .. key)
            end
        end)
    end)
end)
