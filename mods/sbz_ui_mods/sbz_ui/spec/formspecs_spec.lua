-- Flow widgets shared by several pages (ui/formspecs.lua).

describe("shared widgets", function()
    local env, player
    local widgets = sbz_env.widgets
    local metrics

    ---Register a throwaway theme and switch the player to it.
    local function use_theme(def)
        def.name = def.name or "Zz"
        def.description = def.description or "Spec theme"
        sbz_ui.register_theme("zz_theme", def)
        player:get_meta():set_string("theme_name", "zz_theme")
    end

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice")
        metrics = sbz_ui.metrics
    end)

    describe("solid_texture", function()
        it("builds a flat color texture", function()
            assert.equal("blank.png^[invert:rgba^[multiply:#112233", sbz_ui.solid_texture("#112233"))
        end)

        it("drops the alpha of an 8-digit color", function()
            assert.equal("blank.png^[invert:rgba^[multiply:#112233", sbz_ui.solid_texture("#112233aa"))
        end)
    end)

    describe("list", function()
        it("draws no slot background when the theme has none", function()
            use_theme {}

            local list = sbz_ui.list(player, { inventory_location = "current_player", list_name = "main", w = 1, h = 1 })

            assert.equal("List", list.type)
            assert.is_false(list.bgimg)
        end)

        it("uses the theme's list_bg, which an explicit bgimg beats", function()
            use_theme { list_bg = "slot.png" }

            local themed = sbz_ui.list(player, { w = 1, h = 1 })
            local explicit = sbz_ui.list(player, { w = 1, h = 1, bgimg = "mine.png" })
            local blank = sbz_ui.list(player, { w = 1, h = 1, bgimg = false })

            assert.equal("slot.png", themed.bgimg)
            assert.equal("mine.png", explicit.bgimg)
            assert.is_false(blank.bgimg)
        end)

        it("passes the alignment on to the widget", function()
            use_theme {}

            local list = sbz_ui.list(player, { w = 1, h = 1, align_h = "center", align_v = "end" })

            assert.equal("center", list.align_h)
            assert.equal("end", list.align_v)
        end)

        it("rejects a list_bg that is not a string, table or nil", function()
            use_theme { list_bg = 12 }

            assert.has_error(function()
                sbz_ui.list(player, { w = 1, h = 1 })
            end)
        end)
    end)

    describe("main_inventory", function()
        it("lists the 8x4 main inventory", function()
            use_theme {}

            local list = sbz_ui.main_inventory(player)

            assert.equal("main", list.list_name)
            assert.equal("current_player", list.inventory_location)
            assert.equal(metrics.inv_cols, list.w)
            assert.equal(metrics.inv_rows, list.h)
        end)

        it("gives the hotbar slots their own texture", function()
            use_theme { list_bg = { "a.png", "b.png" }, list_bg_hotbar = "hot.png" }
            player:hud_set_hotbar_itemcount(3)

            local bg = sbz_ui.main_inventory(player).bgimg

            assert.same({ "hot.png", "hot.png", "hot.png", "b.png", "a.png", "b.png" }, { unpack(bg, 1, 6) })
            assert.equal(32, #bg)
        end)

        it("caps the hotbar at the size of the inventory", function()
            use_theme { list_bg = "slot.png", list_bg_hotbar = "hot.png" }
            player:hud_set_hotbar_itemcount(100)

            local bg = sbz_ui.main_inventory(player).bgimg

            assert.equal(32, #bg)
            assert.equal("hot.png", bg[32])
        end)

        it("leaves the background to list_bg without a hotbar texture", function()
            use_theme { list_bg = "slot.png" }

            assert.equal("slot.png", sbz_ui.main_inventory(player).bgimg)
        end)
    end)

    describe("icon_slot", function()
        local function slot(def)
            def.inventory_location = def.inventory_location or "detached:x"
            def.list_name = def.list_name or "main"
            def.icon = def.icon or "icon.png"
            def.icon_size = def.icon_size or 1.2
            return sbz_ui.icon_slot(player, def)
        end

        before_each(function()
            use_theme {}
        end)

        it("stacks a bare one-slot list under the icon", function()
            local stack = slot { inventory_location = "detached:alice_x", list_name = "lookup" }

            assert.equal("Stack", stack.type)
            assert.equal("List", stack[1].type)
            assert.equal("detached:alice_x", stack[1].inventory_location)
            assert.equal("lookup", stack[1].list_name)
            assert.is_false(stack[1].bgimg)
            assert.equal(1, stack[1].w)
            assert.equal("Image", stack[2].type)
        end)

        it("overhangs the slot by half the extra icon size without growing the stack", function()
            local stack = slot { icon_size = 1.5 }

            assert.is_near(-0.25, stack[2].padding, 1e-9)
            assert.equal(1.5, stack[2].w)
        end)

        it("passes other fields, like the tooltip, to the stack", function()
            local stack = slot { tooltip = "Drop here" }

            assert.equal("Drop here", stack.tooltip)
            assert.is_nil(stack.icon)
            assert.is_nil(stack.icon_size)
            assert.is_nil(stack.list_name)
        end)

        it("tints the icon with the theme's slot_icon_color", function()
            env = sbz_env.load()
            player = env.add_player("bob")
            use_theme { slot_icon_color = "#c8bfe7" }

            local stack = slot {}

            assert.equal("icon.png^[colorize:#c8bfe7:alpha", stack[2].texture_name)
        end)
    end)

    describe("trash_slot", function()
        it("is a labelled slot of the shared trash inventory", function()
            use_theme {}

            local box = sbz_ui.trash_slot(player)
            local list = widgets.first(box, { type = "List" })

            assert.is_true(widgets.has_label(box, "Trash"))
            assert.equal("detached:trash", list.inventory_location)
            assert.equal("main", list.list_name)
        end)
    end)

    describe("themed_field", function()
        local function field_def()
            return { name = "f", label = "F", w = 1, h = 1, expand = true, align_h = "left" }
        end

        it("is a plain field when the theme has no box color", function()
            use_theme {}

            local field = sbz_ui.themed_field(player, field_def())

            assert.equal("Field", field.type)
            assert.is_true(field.expand)
        end)

        it("sits on the box color when the theme has one", function()
            use_theme { colors = { box = "#181721" } }

            local stack = sbz_ui.themed_field(player, field_def())

            assert.equal("Stack", stack.type)
            assert.equal("#181721", stack.bgcolor)
            local field = widgets.first(stack, { type = "Field" })
            assert.same({ border = false }, field.style)
        end)

        it("moves expand and alignment from the field to the stack", function()
            use_theme { colors = { box = "#181721" } }

            local stack = sbz_ui.themed_field(player, field_def())
            local field = widgets.first(stack, { type = "Field" })

            assert.is_true(stack.expand)
            assert.equal("left", stack.align_h)
            assert.is_nil(field.expand)
            assert.is_nil(field.align_h)
        end)

        it("fills with field_bg when the theme has one", function()
            use_theme { colors = { box = "#181721", field_bg = "#222222" } }

            local stack = sbz_ui.themed_field(player, field_def())

            assert.equal(2, #stack)
            assert.equal(sbz_ui.solid_texture("#222222"), stack[1].texture_name)
        end)

        it("draws an outline ring under the fill when the theme has field_border", function()
            use_theme { colors = { box = "#181721", field_bg = "#222222", field_border = "#ff0000" } }

            local stack = sbz_ui.themed_field(player, field_def())

            assert.equal(3, #stack)
            assert.equal(sbz_ui.solid_texture("#ff0000"), stack[1].texture_name)
            assert.equal(sbz_ui.solid_texture("#222222"), stack[2].texture_name)
            assert.is_nil(stack[1].padding)
            assert.is_true(stack[2].padding > 0)
        end)
    end)

    describe("panel", function()
        it("wraps the content in a padded stack on the theme's box color", function()
            use_theme { colors = { box = "#181721" } }
            local content = flow.widgets.Label { label = "Hi" }

            local panel = sbz_ui.panel(player, content)

            assert.equal("Stack", panel.type)
            assert.equal("#181721", panel.bgcolor)
            assert.equal(metrics.panel_pad, panel.padding)
            assert.equal(content, panel[1])
        end)

        it("has no background without a box color", function()
            use_theme {}

            assert.is_nil(sbz_ui.panel(player, flow.widgets.Nil {}).bgcolor)
        end)
    end)

    describe("hypertext", function()
        it("prepends the theme's tags", function()
            use_theme { colors = { title = "#ff00ff" }, hypertext_tags = { big = "title" } }

            local node = sbz_ui.hypertext(player, { w = 1, h = 1, text = "Hello" })

            assert.equal("Hypertext", node.type)
            assert.equal(sbz_ui.get_hypertext_prepend(player) .. "Hello", node.text)
        end)

        it("wraps the text where the wrap has %s", function()
            use_theme {}

            local node = sbz_ui.hypertext(player, { w = 1, h = 1, text = "Hello" }, "<center>%s</center>")

            assert.equal("<center>Hello</center>", node.text)
        end)

        it("keeps percent signs in the text intact", function()
            use_theme {}

            local node = sbz_ui.hypertext(player, { w = 1, h = 1, text = "100% %1 %s" }, "<b>%s</b>")

            assert.equal("<b>100% %1 %s</b>", node.text)
        end)

        it("uses the theme's big tag for headings, plain text without one", function()
            use_theme { colors = { title = "#ff00ff" }, hypertext_tags = { big = "title" } }
            assert.matches("<big>Head</big>$", sbz_ui.big_hypertext(player, { w = 1, h = 1, text = "Head" }).text)

            env = sbz_env.load()
            player = env.add_player("bob")
            use_theme {}
            assert.equal("Head", sbz_ui.big_hypertext(player, { w = 1, h = 1, text = "Head" }).text)
        end)
    end)

    describe("notice_banner", function()
        before_each(function()
            use_theme {}
        end)

        local function banner_text(notice, max_w)
            local banner = sbz_ui.notice_banner(player, notice, max_w)
            return widgets.first(banner, { type = "Hypertext" }), banner
        end

        it("is an overlay centered at the top", function()
            local _, banner = banner_text("Oops", 10)

            assert.equal("Stack", banner.type)
            assert.equal("center", banner.align_h)
            assert.equal("top", banner.align_v)
        end)

        it("sizes a short notice to one line", function()
            local text = banner_text("Oops", 10)

            assert.is_near(4 * 0.23, text.w, 1e-9)
            assert.equal(0.5, text.h)
        end)

        it("wraps a long notice to the available width", function()
            local long = ("word "):rep(40)

            local text = banner_text(long, 5)

            assert.is_near(5 - 2 * (0.15 + 0.1), text.w, 1e-9)
            assert.is_true(text.h > 0.5)
            assert.equal(0, text.h % 0.5)
        end)

        it("escapes hypertext and strips formatting from the notice", function()
            local text = banner_text("\27(c@#ff0000)<b>Bad</b>\27(c@#ffffff)", 10)

            assert.is_truthy(text.text:find("\\<b\\>Bad\\</b\\>", 1, true))
            assert.is_nil(text.text:find("\27", 1, true))
        end)
    end)

    describe("grid", function()
        local function buttons(n)
            local list = {}
            for i = 1, n do
                list[i] = flow.widgets.Button { label = "b" .. i }
            end
            return list
        end

        it("is empty for no widgets", function()
            assert.equal("Nil", sbz_ui.grid({}, 4, 1).type)
        end)

        it("makes as many rows as the widgets need", function()
            local grid = sbz_ui.grid(buttons(10), 4, 1)

            assert.equal(4, grid.w)
            assert.equal(3, grid.h)
        end)

        it("pads the last row with blank cells of the given size", function()
            local grid = sbz_ui.grid(buttons(5), 4, 0.75)

            assert.equal("b5", grid.children_by_index(5).label)
            local blank = grid.children_by_index(6)
            assert.equal("Spacer", blank.type)
            assert.equal(0.75, blank.min_w)
            assert.equal(0.75, blank.min_h)
            assert.is_false(blank.expand)
        end)

        it("keeps a fixed number of rows when asked, even with few widgets", function()
            local grid = sbz_ui.grid(buttons(2), 4, 1, { rows = 3 })

            assert.equal(3, grid.h)
            assert.equal("Spacer", grid.children_by_index(12).type)
        end)

        it("never uses fewer rows than the widgets need", function()
            assert.equal(3, sbz_ui.grid(buttons(9), 4, 1, { rows = 1 }).h)
        end)

        it("spaces rows and columns by the button gap, or the given spacing", function()
            local default = sbz_ui.grid(buttons(1), 1, 1)
            local custom = sbz_ui.grid(buttons(1), 1, 1, { spacing = 0.5 })

            assert.equal(metrics.btn_gap, default.VBox({}).spacing)
            assert.equal(metrics.btn_gap, default.HBox({}).spacing)
            assert.equal(0.5, custom.VBox({}).spacing)
        end)
    end)
end)
