-- Player Settings screen: HUD and inventory options, BGM volume, themes (docs/FEATURES.md).

describe("player settings screen", function()
    local env, player
    local widgets = sbz_env.widgets

    ---Build the settings window for `selected` the way flow does, with a fresh form table.
    ---@return table tree, table ctx
    local function build(selected, ctx_extra)
        local ctx = { selected = selected, form = {} }
        for k, v in pairs(ctx_extra or {}) do
            ctx[k] = v
        end
        return sbz_ui.settings_form:build(player, ctx), ctx
    end

    local function field(tree, name)
        return assert(widgets.first(tree, { type = "Field", name = name }), "no field " .. name)
    end

    local function checkbox(tree, name)
        return assert(widgets.first(tree, { type = "Checkbox", name = name }), "no checkbox " .. name)
    end

    local function sidebar_button(tree, label)
        return assert(widgets.first(tree, { type = "Button", label = label }), "no button " .. label)
    end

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

    describe("window", function()
        it("builds every built-in tab in the full layout", function()
            for _, screen in ipairs(sbz_ui.settings_screens) do
                local tree = build(screen.name)

                assert.equal("Stack", tree.type, screen.name)
                for _, other in ipairs(sbz_ui.settings_screens) do
                    sidebar_button(tree, other.display_name)
                end
            end
        end)

        it("builds every built-in tab in the lite layout", function()
            sbz_ui.set_setting(player, "lite", true)
            assert.is_true(sbz_ui.get_style(player).is_lite_mode)

            for _, screen in ipairs(sbz_ui.settings_screens) do
                local tree = build(screen.name)

                assert.equal("Stack", tree.type, screen.name)
            end
        end)

        it("shows the first tab when nothing is selected or the name is unknown", function()
            local first = sbz_ui.settings_screens[1]
            local pal = sbz_ui.get_theme(player).palette or sbz_ui.default_palette

            for _, selected in ipairs { false, "nope" } do
                local tree = build(selected or nil)

                assert.same({ bgcolor = pal.neutral_green }, sidebar_button(tree, first.display_name).style)
            end
        end)

        it("highlights only the selected tab in the sidebar", function()
            local pal = sbz_ui.get_theme(player).palette or sbz_ui.default_palette
            local tree = build("bgm")

            assert.same({ bgcolor = pal.neutral_green }, sidebar_button(tree, "BGM volume").style)
            assert.is_nil(sidebar_button(tree, "HUD/Inventory").style)
            assert.is_nil(sidebar_button(tree, sbz_ui.settings_screens[1].display_name).style)
        end)

        it("draws the selected tab's content", function()
            assert.is_not_nil(widgets.first(build("hud"), { type = "Field", name = "hotbar_size" }))
            assert.is_nil(widgets.first(build("bgm"), { type = "Field", name = "hotbar_size" }))
            assert.is_not_nil(widgets.first(build("bgm"), { type = "Scrollbar", name = "bgm_slider" }))
        end)

        it("switches tabs from the sidebar, with a click sound and a redraw", function()
            local tree, ctx = build("hud")

            local redraw = sidebar_button(tree, "BGM volume").on_event(player, ctx)

            assert.is_true(redraw)
            assert.equal("bgm", ctx.selected)
            assert.is_true(table.indexof(env.sounds, "foley_click_generic") > 0)
        end)

        it("ignores a click on the tab that is already shown", function()
            local tree, ctx = build("hud")

            local redraw = sidebar_button(tree, "HUD/Inventory").on_event(player, ctx)

            assert.is_false(redraw)
            assert.equal(0, #env.sounds)
        end)

        it("opens on the tab that was last viewed", function()
            local tree, ctx = build("hud")
            sidebar_button(tree, "BGM volume").on_event(player, ctx)

            sbz_ui.settings_form.shown = {}
            -- The mock builds with the show() context, which has no form table
            local builder_ctx
            local real_build = sbz_ui.settings_form.build
            sbz_ui.settings_form.build = function(self, p, c)
                builder_ctx = c
                c.form = c.form or {}
                return real_build(self, p, c)
            end
            sbz_ui.show_settings_formspec(player)
            sbz_ui.settings_form.build = real_build

            assert.equal("bgm", builder_ctx.selected)
            assert.is_not_nil(widgets.first(sbz_ui.settings_form.shown.alice, { type = "Scrollbar", name = "bgm_slider" }))
        end)

        it("forgets the last viewed tab when the player leaves", function()
            local tree, ctx = build("hud")
            sidebar_button(tree, "BGM volume").on_event(player, ctx)
            env.leave(player)
            player = env.add_player("alice")

            local builder_ctx
            local real_build = sbz_ui.settings_form.build
            sbz_ui.settings_form.build = function(self, p, c)
                builder_ctx = c
                c.form = c.form or {}
                return real_build(self, p, c)
            end
            sbz_ui.show_settings_formspec(player)
            sbz_ui.settings_form.build = real_build

            assert.is_nil(builder_ctx.selected)
        end)

        it("hands screens a request_redraw that updates only that player's window", function()
            local updated = {}
            sbz_ui.settings_form.update_where = function(_, predicate)
                for name, p in pairs(env.players) do
                    if predicate(p) then updated[#updated + 1] = name end
                end
            end
            env.add_player("bob")
            local builder_ctx
            local real_build = sbz_ui.settings_form.build
            sbz_ui.settings_form.build = function(self, p, c)
                builder_ctx = c
                c.form = {}
                return real_build(self, p, c)
            end
            sbz_ui.show_settings_formspec(player)
            sbz_ui.settings_form.build = real_build

            builder_ctx.request_redraw("alice")

            assert.same({ "alice" }, updated)
        end)

        it("closes back to the inventory from the X button", function()
            local tree, ctx = build("hud")
            local close = assert(widgets.first(tree, { type = "Button", label = "X" }))
            sbz_ui.form.shown.alice = nil

            local redraw = close.on_event(player, ctx)

            assert.is_false(redraw)
            assert.is_table(sbz_ui.form.shown.alice)
            assert.is_true(table.indexof(env.sounds, "foley_click_generic") > 0)
        end)
    end)

    describe("HUD tab", function()
        local update_calls

        before_each(function()
            update_calls = {}
            env = sbz_env.load {
                globals = {
                    update_hudbar_positions = function(p, offset)
                        update_calls[#update_calls + 1] = { player = p:get_player_name(), offset = offset }
                    end,
                },
            }
            player = env.add_player("alice")
        end)

        describe("hotbar size", function()
            it("starts from the player's current hotbar size", function()
                player._hotbar = 12

                assert.equal("12", field(build("hud"), "hotbar_size").default)
            end)

            it("saves the size in meta, applies it and keeps one row up to 22 slots", function()
                local tree, ctx = build("hud")
                ctx.form.hotbar_size = "12"

                local redraw = field(tree, "hotbar_size").on_key_enter(player, ctx)

                assert.is_true(redraw)
                assert.equal(12, player:get_meta():get_int("hotbar_size"))
                assert.equal(12, player:hud_get_hotbar_itemcount())
                assert.equal(1, player:get_meta():get_int("hotbar_rows"))
                assert.is_false(ctx.form.cb_double_row)
                assert.same({ { player = "alice", offset = 22 } }, update_calls)
            end)

            it("guesses two rows above 22 slots and tells the hudbars mod", function()
                local tree, ctx = build("hud")
                ctx.form.hotbar_size = "23"

                field(tree, "hotbar_size").on_key_enter(player, ctx)

                assert.equal(2, player:get_meta():get_int("hotbar_rows"))
                assert.is_true(ctx.form.cb_double_row)
                assert.same({ { player = "alice", offset = 44 } }, update_calls)
            end)

            it("keeps one row at exactly 22 slots", function()
                local tree, ctx = build("hud")
                ctx.form.hotbar_size = "22"

                field(tree, "hotbar_size").on_key_enter(player, ctx)

                assert.equal(1, player:get_meta():get_int("hotbar_rows"))
            end)

            it("clamps to 1..32 and rounds down", function()
                local tree, ctx = build("hud")
                local cases = { { "0", 1 }, { "-4", 1 }, { "99", 32 }, { "5.7", 5 }, { "32", 32 } }

                for _, case in ipairs(cases) do
                    ctx.form.hotbar_size = case[1]
                    field(tree, "hotbar_size").on_key_enter(player, ctx)

                    assert.equal(case[2], player:hud_get_hotbar_itemcount(), case[1])
                    assert.equal(case[2], player:get_meta():get_int("hotbar_size"), case[1])
                    assert.equal(tostring(case[2]), ctx.form.hotbar_size, case[1])
                end
            end)

            it("ignores text that is not a number", function()
                local tree, ctx = build("hud")
                ctx.form.hotbar_size = "many"

                local redraw = field(tree, "hotbar_size").on_key_enter(player, ctx)

                assert.is_false(redraw)
                assert.equal(8, player:hud_get_hotbar_itemcount())
                assert.equal(0, player:get_meta():get_int("hotbar_size"))
                assert.same({}, update_calls)
            end)

            it("works without the hudbars mod", function()
                _G.update_hudbar_positions = nil
                local tree, ctx = build("hud")
                ctx.form.hotbar_size = "30"

                assert.has_no.errors(function()
                    field(tree, "hotbar_size").on_key_enter(player, ctx)
                end)
                assert.equal(2, player:get_meta():get_int("hotbar_rows"))
            end)
        end)

        describe("damage/breath bar rows checkbox", function()
            it("reflects the stored row count", function()
                assert.is_false(checkbox(build("hud"), "cb_double_row").selected)

                player:get_meta():set_int("hotbar_rows", 2)

                assert.is_true(checkbox(build("hud"), "cb_double_row").selected)
            end)

            it("stores 2 rows when ticked and 1 when cleared, and tells hudbars", function()
                local tree, ctx = build("hud")

                ctx.form.cb_double_row = true
                checkbox(tree, "cb_double_row").on_event(player, ctx)
                assert.equal(2, player:get_meta():get_int("hotbar_rows"))

                ctx.form.cb_double_row = false
                checkbox(tree, "cb_double_row").on_event(player, ctx)
                assert.equal(1, player:get_meta():get_int("hotbar_rows"))

                assert.same({ 44, 22 }, { update_calls[1].offset, update_calls[2].offset })
            end)
        end)

        describe("zoom", function()
            it("starts from the player's zoom_fov", function()
                player:set_properties { zoom_fov = 15 }

                assert.equal("15", field(build("hud"), "zoom_fov").default)
            end)

            it("saves the value in meta and applies it, without a redraw", function()
                local tree, ctx = build("hud")
                ctx.form.zoom_fov = "22.5"

                local redraw = field(tree, "zoom_fov").on_key_enter(player, ctx)

                assert.is_false(redraw)
                assert.equal(22.5, player:get_meta():get_float("zoom_fov"))
                assert.equal(22.5, player:get_properties().zoom_fov)
            end)

            it("ignores text that is not a number", function()
                local tree, ctx = build("hud")
                ctx.form.zoom_fov = "wide"

                field(tree, "zoom_fov").on_key_enter(player, ctx)

                assert.equal(0, player:get_properties().zoom_fov)
                assert.equal(0, player:get_meta():get_float("zoom_fov"))
                assert.is_nil(player:get_meta():get("zoom_fov")) -- nothing stored at all
            end)
        end)

        describe("autohide HP", function()
            it("is on by default and off once no_autohide_hp is stored", function()
                assert.is_true(checkbox(build("hud"), "autohide_hp").selected)

                player:get_meta():set_int("no_autohide_hp", 1)

                assert.is_false(checkbox(build("hud"), "autohide_hp").selected)
            end)

            it("stores the opposite of the checkbox", function()
                local tree, ctx = build("hud")

                ctx.form.autohide_hp = false
                checkbox(tree, "autohide_hp").on_event(player, ctx)
                assert.equal(1, player:get_meta():get_int("no_autohide_hp"))

                ctx.form.autohide_hp = true
                checkbox(tree, "autohide_hp").on_event(player, ctx)
                assert.equal(0, player:get_meta():get_int("no_autohide_hp"))
            end)
        end)

        describe("lite mode checkbox", function()
            it("reflects the lite setting", function()
                assert.is_false(checkbox(build("hud"), "cb_lite_mode").selected)

                sbz_ui.set_setting(player, "lite", true)

                assert.is_true(checkbox(build("hud"), "cb_lite_mode").selected)
            end)

            it("changes the setting and asks for a redraw", function()
                local tree, ctx = build("hud")
                ctx.form.cb_lite_mode = true

                local redraw = checkbox(tree, "cb_lite_mode").on_event(player, ctx)

                assert.is_true(redraw)
                assert.is_true(sbz_ui.get_setting(player, "lite"))

                ctx.form.cb_lite_mode = false
                checkbox(tree, "cb_lite_mode").on_event(player, ctx)
                assert.is_false(sbz_ui.get_setting(player, "lite"))
            end)

            it("rebuilds the inventory filter with the current search text and redraws it", function()
                local filtered = {}
                sbz_ui.apply_filter = function(p, text)
                    filtered[#filtered + 1] = { player = p:get_player_name(), text = text }
                end
                sbz_ui.get_context(player).form.searchbox = "iron"
                local redraws = env.inventory_redraws or 0
                local tree, ctx = build("hud")
                ctx.form.cb_lite_mode = true

                checkbox(tree, "cb_lite_mode").on_event(player, ctx)

                assert.same({ { player = "alice", text = "iron" } }, filtered)
                assert.is_true((env.inventory_redraws or 0) > redraws)
            end)

            it("filters with an empty search when none was typed", function()
                local filtered = {}
                sbz_ui.apply_filter = function(_, text)
                    filtered[#filtered + 1] = text
                end
                local tree, ctx = build("hud")
                ctx.form.cb_lite_mode = true

                checkbox(tree, "cb_lite_mode").on_event(player, ctx)

                assert.same({ "" }, filtered)
            end)

            it("does not refilter when the value did not change", function()
                local count = 0
                sbz_ui.apply_filter = function()
                    count = count + 1
                end
                local tree, ctx = build("hud")
                ctx.form.cb_lite_mode = false

                checkbox(tree, "cb_lite_mode").on_event(player, ctx)

                assert.equal(0, count)
            end)
        end)

        describe("layout", function()
            local function hotbar_row(tree)
                return assert(widgets.find(tree, function(node)
                    return (node.type == "HBox" or node.type == "VBox")
                        and node[1] ~= nil
                        and node[1].type == "Field"
                        and node[1].name == "hotbar_size"
                end))
            end

            it("puts the row checkbox beside the hotbar field in the full layout", function()
                local row = hotbar_row(build("hud"))

                assert.equal("HBox", row.type)
                assert.equal("cb_double_row", row[2].name)
            end)

            it("puts the row checkbox under the hotbar field in the lite layout", function()
                sbz_ui.set_setting(player, "lite", true)

                local row = hotbar_row(build("hud"))

                assert.equal("VBox", row.type)
                assert.equal("cb_double_row", row[2].name)
            end)
        end)

        describe("on join", function()
            it("reapplies the saved hotbar size and zoom", function()
                local meta = player:get_meta()
                meta:set_int("hotbar_size", 20)
                meta:set_float("zoom_fov", 70)

                env.join(player)

                assert.equal(20, player:hud_get_hotbar_itemcount())
                assert.equal(70, player:get_properties().zoom_fov)
            end)

            it("leaves the engine defaults for players who never changed them", function()
                env.join(player)

                assert.equal(8, player:hud_get_hotbar_itemcount())
                assert.equal(0, player:get_properties().zoom_fov)
                env.run_after()
                assert.same({}, update_calls)
            end)

            it("tells hudbars about the saved rows after a short delay", function()
                player:get_meta():set_int("hotbar_rows", 2)

                env.join(player)
                assert.same({}, update_calls) -- not before hudbars has finished its own join setup

                local delays = {}
                for _, entry in ipairs(env.after_queue) do
                    delays[#delays + 1] = entry.delay
                end
                assert.is_true(table.indexof(delays, 0.5) > 0)
                env.run_after()
                assert.same({ { player = "alice", offset = 44 } }, update_calls)
            end)

            it("skips the hudbars update when the player left in the meantime", function()
                player:get_meta():set_int("hotbar_rows", 2)

                env.join(player)
                env.leave(player)
                env.run_after()

                assert.same({}, update_calls)
            end)

            it("works without the hudbars mod", function()
                _G.update_hudbar_positions = nil
                player:get_meta():set_int("hotbar_rows", 2)

                env.join(player)

                assert.has_no.errors(function()
                    env.run_after()
                end)
            end)
        end)
    end)

    describe("BGM tab", function()
        local fades

        local function slider(tree)
            return assert(widgets.first(tree, { type = "Scrollbar", name = "bgm_slider" }))
        end

        before_each(function()
            fades = {}
            core.sound_fade = function(handle, step, gain)
                fades[#fades + 1] = { handle = handle, step = step, gain = gain }
            end
        end)

        it("starts at full volume until the player sets one", function()
            assert.equal(100, slider(build("bgm")).value)
        end)

        it("starts at the stored volume, including an explicit 0", function()
            local meta = player:get_meta()
            meta:set_int("has_set_volume", 1)

            meta:set_int("bgm_volume", 35)
            assert.equal(35, slider(build("bgm")).value)

            meta:set_int("bgm_volume", 0)
            assert.equal(0, slider(build("bgm")).value)
        end)

        it("caps a stored volume above 100", function()
            local meta = player:get_meta()
            meta:set_int("has_set_volume", 1)
            meta:set_int("bgm_volume", 250)

            assert.equal(100, slider(build("bgm")).value)
        end)

        it("ignores a stored volume until has_set_volume is set", function()
            player:get_meta():set_int("bgm_volume", 10)

            assert.equal(100, slider(build("bgm")).value)
        end)

        it("shows the slider position kept in the form while dragging", function()
            local _, ctx = build("bgm")
            ctx.form.bgm_slider = 61

            assert.equal(61, slider(sbz_ui.settings_form:build(player, ctx)).value)
        end)

        it("offers a 0-100 scrollbar", function()
            local tree = build("bgm")
            local options = assert(widgets.first(tree, { type = "ScrollbarOptions" }))

            assert.equal(0, options.opts.min)
            assert.equal(100, options.opts.max)
        end)

        it("labels 0% to 100% in the hidden scroll container", function()
            local container = assert(widgets.first(build("bgm"), { type = "ScrollContainer" }))
            local labels = {}
            for _, child in ipairs(container) do
                labels[#labels + 1] = child.label
            end

            assert.equal(101, #labels)
            assert.equal("0%", labels[1])
            assert.equal("100%", labels[101])
            assert.equal("bgm_slider", container.scrollbar_name)
        end)

        describe("changing the volume", function()
            local function drag(value, handle)
                sbz_api.bgm_handles.alice = handle
                local tree, ctx = build("bgm")
                ctx.form.bgm_slider = value
                local result = slider(tree).on_event(player, ctx)
                return result, ctx
            end

            it("saves the value, marks it as chosen and does not redraw", function()
                local redraw = drag(40, "h1")

                assert.is_false(redraw)
                assert.equal(40, player:get_meta():get_int("bgm_volume"))
                assert.equal(1, player:get_meta():get_int("has_set_volume"))
            end)

            it("fades the playing handle to the new level", function()
                drag(40, "h1")

                assert.equal(1, #fades)
                assert.equal("h1", fades[1].handle)
                assert.equal(4, fades[1].step)
                assert.near(0.401, fades[1].gain, 1e-9) -- 0.40 plus the zero-volume workaround offset
            end)

            it("keeps the engine from deleting the handle at zero volume", function()
                drag(0, "h1")

                assert.near(0.001, fades[1].gain, 1e-9)
                assert.equal(1, player:get_meta():get_int("has_set_volume"))
                assert.equal(0, player:get_meta():get_int("bgm_volume"))
            end)

            it("clamps out-of-range values, in the saved value, the fade and the form", function()
                local _, ctx = drag(150, "h1")
                assert.equal(100, player:get_meta():get_int("bgm_volume"))
                assert.equal(100, ctx.form.bgm_slider)
                assert.near(1.001, fades[1].gain, 1e-9)

                _, ctx = drag(-5, "h1")
                assert.equal(0, player:get_meta():get_int("bgm_volume"))
                assert.equal(0, ctx.form.bgm_slider)
            end)

            it("only updates meta when no music is playing", function()
                drag(70, nil)

                assert.equal(70, player:get_meta():get_int("bgm_volume"))
                assert.same({}, fades)
            end)

            it("fades only this player's handle", function()
                sbz_api.bgm_handles.bob = "other"

                drag(30, "mine")

                assert.same({ "mine" }, { fades[1].handle })
                assert.equal(1, #fades)
            end)

            it("ignores a value that is not a number", function()
                local redraw = drag("loud", "h1")

                assert.is_false(redraw)
                assert.equal(0, player:get_meta():get_int("has_set_volume"))
                assert.same({}, fades)
            end)
        end)
    end)

    describe("themes tab", function()
        it("builds with the theme list", function()
            local tree = build("themes")

            assert.equal("Stack", tree.type)
        end)
    end)
end)
