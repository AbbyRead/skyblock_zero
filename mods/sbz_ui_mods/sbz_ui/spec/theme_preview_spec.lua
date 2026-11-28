-- Theme preview: the sample widgets embedded in the Themes tab (src/player_settings/theme_preview.lua).

describe("theme preview", function()
    local env, player
    local widgets = sbz_env.widgets

    -- Minimal valid theme; fields in `extra` override the defaults.
    local function register(id, extra)
        local def = { name = id, description = id .. " theme" }
        for k, v in pairs(extra or {}) do
            def[k] = v
        end
        assert(sbz_ui.register_theme(id, def))
    end

    local function select_theme(id)
        player:get_meta():set_string("theme_name", id)
    end

    ---@return table tree, table ctx
    local function build(ctx)
        ctx = ctx or {}
        return sbz_ui.theme_preview(player, ctx), ctx
    end

    local function section_titles(tree)
        local body = assert(widgets.first(tree, { type = "ScrollableVBox" }))
        local titles = {}
        for _, section in ipairs(body) do
            titles[#titles + 1] = section[1].label
        end
        return titles
    end

    ---The section whose title label is `title`.
    local function section(tree, title)
        local body = assert(widgets.first(tree, { type = "ScrollableVBox" }))
        for _, node in ipairs(body) do
            if node[1].label == title then return node end
        end
        error("no section " .. title)
    end

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice")
        env.join(player)
    end)

    describe("layout", function()
        it("is a scrollable body named preview_body that expands into its panel", function()
            local tree = build()
            local body = assert(widgets.first(tree, { type = "ScrollableVBox", name = "preview_body" }))

            assert.is_true(body.expand)
            assert.equal(0.5, body.spacing)
        end)

        it("spaces the rows inside each section", function()
            local body = assert(widgets.first(build(), { type = "ScrollableVBox" }))

            for _, node in ipairs(body) do
                assert.equal(0.3, node.spacing, node[1].label)
            end
        end)

        it("lists its sections in a fixed order", function()
            assert.same({
                "Theme",
                "Text",
                "Inputs",
                "Buttons",
                "Slots",
                "Table and text list",
                "Panels and boxes",
                "Colors",
            }, section_titles((build())))
        end)

        it("resets the scrollbar options to the engine defaults, so config sliders cannot leak in", function()
            local tree = build()
            local options = widgets.query(tree, { type = "ScrollbarOptions" })

            -- One before the body and one before the preview's own scrollbar
            assert.equal(2, #options)
            for _, option in ipairs(options) do
                assert.same({ min = 0, max = 1000, smallstep = 10, largestep = 100, thumbsize = 1 }, option.opts)
            end
        end)

        it("puts the scrollbar options ahead of the widgets that rely on them", function()
            local tree = build()

            assert.equal("ScrollbarOptions", tree[1].type)
            local inputs = section(tree, "Inputs")
            local scrollbar_at, options_at
            for i, child in ipairs(inputs) do
                if child.type == "ScrollbarOptions" then options_at = i end
                if child.type == "Scrollbar" then scrollbar_at = i end
            end
            assert.is_truthy(options_at)
            assert.is_true(options_at < scrollbar_at)
        end)
    end)

    describe("theme section", function()
        it("names the theme with its id", function()
            local tree = build()

            assert.is_true(widgets.has_label(section(tree, "Theme"), sbz_ui.theme_data.space.name .. " (id: space)"))
        end)

        it("says so when the theme has no settings", function()
            register("zz_plain")
            select_theme("zz_plain")

            assert.is_true(widgets.has_label(section(build(), "Theme"), "Settings: none"))
        end)

        it("lists setting values sorted by key", function()
            local settings = {}
            for _, key in ipairs { "ZED", "ALPHA", "MID", "BETA", "OMEGA", "GAMMA", "DELTA", "KAPPA", "SIGMA" } do
                settings[key] = { type = "int", default = 1, min = 0, max = 10, description = key }
            end
            register("zz_cfg", { settings = settings })
            select_theme("zz_cfg")
            player:get_meta():set_string("theme_config_zz_cfg", core.serialize { ZED = 7 })

            assert.is_true(widgets.has_label(
                section(build(), "Theme"),
                "Settings: ALPHA=1, BETA=1, DELTA=1, GAMMA=1, KAPPA=1, MID=1, OMEGA=1, SIGMA=1, ZED=7"
            ))
        end)

        it("shows the values as stored, not as the formspec fragments they expand to", function()
            register("zz_raw", {
                settings = {
                    FLAG = { type = "bool", default = true, description = "f", when_true = "font=mono", when_false = "" },
                    NAME = { type = "string", default = "a;b", description = "n" },
                },
            })
            select_theme("zz_raw")

            assert.is_true(widgets.has_label(section(build(), "Theme"), "Settings: FLAG=true, NAME=a;b"))
        end)

        it("shows the client protocol version", function()
            local other = env.add_player("bob", { protocol_version = 44 })
            env.join(other)

            local tree = sbz_ui.theme_preview(other, {})

            assert.is_true(widgets.has_label(section(tree, "Theme"), "Client protocol version: 44"))
        end)

        it("shows 0 when the client information is unavailable", function()
            sbz_ui.invalidate_theme_cache(player) -- Joining cached the real version
            core.get_player_information = function()
                return nil
            end

            assert.is_true(widgets.has_label(section(build(), "Theme"), "Client protocol version: 0"))
        end)
    end)

    describe("text section", function()
        local function hypertext_of(tree)
            local node = assert(widgets.first(section(tree, "Text"), { type = "Hypertext", h = 3.5 }))
            return node.text
        end

        it("always has a label, a heading and plain and escaped hypertext", function()
            register("zz_bare")
            select_theme("zz_bare")

            local tree = build()
            local text = hypertext_of(tree)

            assert.is_true(widgets.has_label(section(tree, "Text"), "Label"))
            assert.matches("Plain hypertext", text, 1, true)
            assert.matches(core.hypertext_escape("Escaped: <not a tag> and a \\ backslash"), text, 1, true)
            assert.is_nil(text:find("<big>", 1, true))
            assert.is_nil(text:find("<bigger>", 1, true))
            assert.is_nil(text:find("<mono>", 1, true))
        end)

        it("shows each tag sample only for the tags the theme defines", function()
            register("zz_tags", { hypertext_tags = { big = "title", bigger = "title", mono = "mono" } })
            select_theme("zz_tags")

            local text = hypertext_of(build())

            assert.matches("<big>Big tag</big>", text, 1, true)
            assert.matches("<bigger>Bigger tag</bigger>", text, 1, true)
            assert.matches("<mono>Mono tag</mono>", text, 1, true)
        end)

        it("does not mix up the tags", function()
            register("zz_one_tag", { hypertext_tags = { mono = "mono" } })
            select_theme("zz_one_tag")

            local text = hypertext_of(build())

            assert.is_nil(text:find("<big>", 1, true))
            assert.is_nil(text:find("<bigger>", 1, true))
            assert.matches("<mono>Mono tag</mono>", text, 1, true)
        end)

        it("shows the bigger sample without the big one", function()
            register("zz_bigger", { hypertext_tags = { bigger = "title" } })
            select_theme("zz_bigger")

            local text = hypertext_of(build())

            assert.matches("<bigger>Bigger tag</bigger>", text, 1, true)
            assert.is_nil(text:find("<big>", 1, true))
        end)

        it("orders the samples big, bigger, plain, mono, escaped", function()
            register("zz_order", { hypertext_tags = { big = "title", bigger = "title", mono = "mono" } })
            select_theme("zz_order")

            local text = hypertext_of(build())
            local at = {
                text:find("Big tag", 1, true),
                text:find("Bigger tag", 1, true),
                text:find("Plain hypertext", 1, true),
                text:find("Mono tag", 1, true),
                text:find("Escaped:", 1, true),
            }

            for i = 1, 4 do
                assert.is_true(at[i] < at[i + 1], "sample " .. i)
            end
        end)

        it("escapes the sample that contains markup", function()
            local escaped = {}
            local real = core.hypertext_escape
            core.hypertext_escape = function(text)
                escaped[#escaped + 1] = text
                return real(text)
            end

            build()

            local sample
            for _, text in ipairs(escaped) do
                if text:find("not a tag", 1, true) then sample = text end
            end
            assert.is_truthy(sample)
        end)

        it("renders the heading through the theme's big tag", function()
            local tree = build()
            local heading = assert(widgets.first(section(tree, "Text"), { type = "Hypertext", h = 1.1 }))

            assert.matches("<big>Heading (big_hypertext)</big>", heading.text, 1, true)
        end)
    end)

    describe("inputs section", function()
        it("offers themed and plain fields with the same sample text", function()
            local inputs = section(build(), "Inputs")

            local themed = assert(widgets.first(inputs, { type = "Field", name = "preview_themed_field" }))
            local plain = assert(widgets.first(inputs, { type = "Field", name = "preview_field" }))
            assert.equal("Sample text", themed.default)
            assert.equal("Sample text", plain.default)
            assert.equal("Themed field", themed.label)
            assert.equal("Plain field", plain.label)
        end)

        it("has a password field and a dropdown with three options", function()
            local inputs = section(build(), "Inputs")

            assert.is_truthy(widgets.first(inputs, { type = "Pwdfield", name = "preview_pwdfield" }))
            local dropdown = assert(widgets.first(inputs, { type = "Dropdown", name = "preview_dropdown" }))
            assert.same({ "Option one", "Option two", "Option three" }, dropdown.items)
            assert.equal(1, dropdown.selected_idx)
        end)

        it("shows one checked and one unchecked checkbox", function()
            local inputs = section(build(), "Inputs")

            assert.is_true(widgets.first(inputs, { type = "Checkbox", name = "preview_checked" }).selected)
            assert.is_false(widgets.first(inputs, { type = "Checkbox", name = "preview_unchecked" }).selected)
        end)

        it("has a horizontal scrollbar and a textarea", function()
            local inputs = section(build(), "Inputs")

            local bar = assert(widgets.first(inputs, { type = "Scrollbar", name = "preview_scrollbar" }))
            assert.equal("horizontal", bar.orientation)
            assert.equal(300, bar.value)
            local area = assert(widgets.first(inputs, { type = "Textarea", name = "preview_textarea" }))
            assert.equal("Sample text", area.default)
            assert.equal(2, area.h)
        end)

        it("draws the themed field inside a stack when the theme has a box color", function()
            register("zz_boxed", { colors = { box = "#102030" } })
            select_theme("zz_boxed")

            local inputs = section(build(), "Inputs")
            local themed = assert(widgets.first(inputs, { type = "Field", name = "preview_themed_field" }))

            assert.is_false(themed.style.border)
            assert.is_truthy(widgets.first(inputs, {
                type = "Stack",
                bgcolor = "#102030",
            }))
        end)
    end)

    describe("buttons section", function()
        local function buttons(tree)
            return section(tree, "Buttons")
        end

        it("counts clicks on the first button and asks for a redraw", function()
            local tree, ctx = build()
            local button = assert(widgets.first(buttons(tree), { type = "Button", label = "Clicked 0 times" }))

            assert.is_true(widgets.click(button, player, ctx))
            assert.is_true(widgets.click(button, player, ctx))

            assert.equal(2, ctx.clicks)
        end)

        it("shows the click count it was built with", function()
            local tree = build { clicks = 5 }

            assert.is_truthy(widgets.first(buttons(tree), { type = "Button", label = "Clicked 5 times" }))
        end)

        it("plays the click sound when clicked", function()
            local tree, ctx = build()
            local before = #env.sounds

            widgets.click(widgets.first(buttons(tree), { type = "Button", label = "Clicked 0 times" }), player, ctx)

            assert.equal(before + 1, #env.sounds)
        end)

        it("styles the second button with the palette's neutral green", function()
            local pal = sbz_ui.get_theme(player).palette or sbz_ui.default_palette
            local tree = build()

            local button = assert(widgets.first(buttons(tree), { type = "Button", label = "Selected style" }))

            assert.equal(pal.neutral_green, button.style.bgcolor)
        end)

        it("falls back to the default palette for a theme without one", function()
            register("zz_nopal")
            select_theme("zz_nopal")

            local button = widgets.first(buttons(build()), { type = "Button", label = "Selected style" })

            assert.equal(sbz_ui.default_palette.neutral_green, button.style.bgcolor)
        end)

        it("has an exit button, an image button with the trash icon and an item button", function()
            local tree = build()

            assert.is_truthy(widgets.first(buttons(tree), { type = "ButtonExit", label = "Exit button (closes)" }))
            local image = assert(widgets.first(buttons(tree), { type = "ImageButton", name = "preview_image_button" }))
            assert.equal(sbz_ui.icons.trash, image.texture_name)
        end)

        it("shows the first listed item on the item button, or unknown when there is none", function()
            local item = assert(widgets.first(build(), { type = "ItemImageButton", name = "preview_item_button" }))
            assert.equal("unknown", item.item_name)

            sbz_ui.items_list = { "zz:first", "zz:second" }
            item = assert(widgets.first(build(), { type = "ItemImageButton", name = "preview_item_button" }))
            assert.equal("zz:first", item.item_name)
        end)
    end)

    describe("slots section", function()
        local DEMO = "detached:alice_theme_demo_slots"

        local function slots(tree)
            return section(tree, "Slots")
        end

        it("draws the lookup and trash demo slots from the player's demo inventory", function()
            local lists = widgets.query(slots(build()), { type = "List", inventory_location = DEMO })

            local names = {}
            for _, list in ipairs(lists) do
                names[#names + 1] = list.list_name
            end
            table.sort(names)
            assert.same({ "lookup", "trash" }, names)
        end)

        it("gives each demo slot its icon", function()
            local images = widgets.query(slots(build()), { type = "Image" })
            local found = {}
            for _, image in ipairs(images) do
                found[#found + 1] = image.texture_name
            end

            assert.same({
                sbz_ui.get_slot_icon_texture(player, "sbz_lookup_slot_icon.png"),
                sbz_ui.get_slot_icon_texture(player, "ui_trash_slot_icon.png"),
            }, found)
        end)

        it("tints the icons with the theme's slot icon color", function()
            register("zz_tint", { slot_icon_color = "#336699" })
            select_theme("zz_tint")

            local images = widgets.query(slots(build()), { type = "Image" })

            assert.equal("sbz_lookup_slot_icon.png^[colorize:#336699:alpha", images[1].texture_name)
            assert.equal("ui_trash_slot_icon.png^[colorize:#336699:alpha", images[2].texture_name)
        end)

        it("leaves the icons untinted for a theme without a slot icon color", function()
            register("zz_notint")
            select_theme("zz_notint")

            local images = widgets.query(slots(build()), { type = "Image" })

            assert.equal("sbz_lookup_slot_icon.png", images[1].texture_name)
            assert.equal("ui_trash_slot_icon.png", images[2].texture_name)
        end)

        it("sizes the lookup icon like the craft page and the trash icon like a slot", function()
            local images = widgets.query(slots(build()), { type = "Image" })

            assert.equal(1.2, images[1].w)
            assert.equal(sbz_ui.metrics.slot_size, images[2].w)
        end)

        it("explains the demo slots in a tooltip", function()
            local stacks = widgets.query(slots(build()), {
                type = "Stack",
                tooltip = "Demo slot: the item comes straight back.",
            })

            assert.equal(2, #stacks)
        end)

        it("offers one inventory row of the player's main list to drag from", function()
            local list = assert(widgets.first(slots(build()), { type = "List", inventory_location = "current_player" }))

            assert.equal("main", list.list_name)
            assert.equal(sbz_ui.metrics.inv_cols, list.w)
            assert.equal(1, list.h)
        end)

        it("counts accepted drops in its label", function()
            local tree = build { drops = 3 }

            assert.is_true(widgets.has_label(slots(tree), "Accepted drops: 3"))
        end)

        it("starts the drop count at 0", function()
            assert.is_true(widgets.has_label(slots(build()), "Accepted drops: 0"))
        end)

        describe("a drop", function()
            local demo, main

            before_each(function()
                demo = env.detached.alice_theme_demo_slots
                main = player:get_inventory()
                main:set_size("main", 4)
            end)

            local function drop(stack, user)
                local def = demo.callbacks
                demo:set_stack("lookup", 1, stack)
                def.on_put(demo, "lookup", 1, stack, user)
            end

            it("counts it and asks the window to redraw", function()
                local redraws = {}
                local _, ctx = build {
                    request_redraw = function(name)
                        redraws[#redraws + 1] = name
                    end,
                }

                drop(ItemStack("default:stone 3"), player)

                assert.equal(1, ctx.drops)
                assert.same({ "alice" }, redraws)

                drop(ItemStack("default:stone"), player)
                assert.equal(2, ctx.drops)
            end)

            it("still counts it when the context has no redraw request", function()
                local _, ctx = build()

                assert.has_no.errors(function()
                    drop(ItemStack("default:stone"), player)
                end)
                assert.equal(1, ctx.drops)
            end)

            it("does nothing until a preview has been built", function()
                assert.has_no.errors(function()
                    drop(ItemStack("default:stone"), player)
                end)
            end)

            it("empties the demo slot and returns the stack to the player's inventory", function()
                build()

                drop(ItemStack("default:stone 3"), player)

                assert.is_true(demo:get_stack("lookup", 1):is_empty())
                assert.equal("default:stone 3", main:get_stack("main", 1):to_string())
                assert.same({}, env.drops)
            end)

            it("drops what does not fit into the world", function()
                build()
                main:set_size("main", 1)
                main:set_stack("main", 1, ItemStack("default:dirt"))

                drop(ItemStack("default:stone 2"), player)

                assert.equal(1, #env.drops)
                assert.equal("default:stone 2", env.drops[1].stack:to_string())
                assert.equal(player, env.drops[1].dropper)
                assert.same(player:get_pos(), env.drops[1].pos)
            end)

            it("only drops the leftover, not the part that fit", function()
                build()
                main:set_size("main", 1)
                main:set_stack("main", 1, ItemStack("default:stone 98"))

                drop(ItemStack("default:stone 5"), player)

                assert.equal("default:stone 99", main:get_stack("main", 1):to_string())
                assert.equal("default:stone 4", env.drops[1].stack:to_string())
            end)

            it("only clears the slot and does nothing else without a player", function()
                local _, ctx = build()

                drop(ItemStack("default:stone"), nil)

                assert.is_true(demo:get_stack("lookup", 1):is_empty())
                assert.is_true(main:get_stack("main", 1):is_empty())
                assert.is_nil(ctx.drops)
            end)

            it("only reaches the preview of the player who dropped", function()
                local other = env.add_player("bob")
                env.join(other)
                local redraws = {}
                local _, ctx = build {
                    request_redraw = function(name)
                        redraws[#redraws + 1] = name
                    end,
                }
                local bob_demo = env.detached.bob_theme_demo_slots

                bob_demo.callbacks.on_put(bob_demo, "lookup", 1, ItemStack("default:stone"), other)

                -- Bob has no preview built, so alice's counter and redraw stay untouched
                assert.same({}, redraws)
                assert.is_nil(ctx.drops)
            end)
        end)
    end)

    describe("demo inventory", function()
        it("is created on join, one slot per list", function()
            local inv = assert(env.detached.alice_theme_demo_slots)

            assert.equal(1, inv:get_size("lookup"))
            assert.equal(1, inv:get_size("trash"))
        end)

        it("exists per player", function()
            env.join(env.add_player("bob"))

            assert.is_truthy(env.detached.bob_theme_demo_slots)
            assert.are_not.equal(env.detached.alice_theme_demo_slots, env.detached.bob_theme_demo_slots)
        end)

        it("is removed when the player leaves", function()
            env.leave(player)

            assert.is_nil(env.detached.alice_theme_demo_slots)
        end)

        it("accepts any put in full, so the drop reaches on_put", function()
            local callbacks = env.detached.alice_theme_demo_slots.callbacks

            assert.equal(7, callbacks.allow_put(nil, "lookup", 1, ItemStack("default:stone 7")))
        end)

        it("never lets items be taken out", function()
            local callbacks = env.detached.alice_theme_demo_slots.callbacks

            assert.equal(0, callbacks.allow_take(nil, "lookup", 1, ItemStack("default:stone")))
        end)
    end)

    describe("lists section", function()
        it("shows the same four rows in a table and a text list, second selected", function()
            local lists = section(build(), "Table and text list")

            local table_widget = assert(widgets.first(lists, { type = "Table", name = "preview_table" }))
            local textlist = assert(widgets.first(lists, { type = "Textlist", name = "preview_textlist" }))
            local rows = { "Row one", "Row two", "Row three", "Row four" }
            assert.same(rows, table_widget.cells)
            assert.same(rows, textlist.listelems)
            assert.equal(2, table_widget.selected_idx)
            assert.equal(2, textlist.selected_idx)
            assert.equal(3, table_widget.h)
            assert.equal(3, textlist.h)
        end)
    end)

    describe("boxes section", function()
        it("shows a panel and a magenta box", function()
            local boxes = section(build(), "Panels and boxes")

            assert.is_true(widgets.has_label(boxes, "Panel"))
            assert.is_true(widgets.has_label(boxes, "Magenta box"))
            local box = assert(widgets.first(boxes, { type = "Box" }))
            assert.equal("#ff00ff", box.color)
        end)

        it("lets the panel expand", function()
            local boxes = section(build(), "Panels and boxes")
            local panel = assert(widgets.first(boxes, { type = "Stack", padding = sbz_ui.metrics.panel_pad }))

            assert.is_true(panel.expand)
        end)

        it("explains what a non-magenta box means", function()
            local boxes = section(build(), "Panels and boxes")

            assert.is_true(widgets.has_label(boxes, "If that box is not magenta,"))
            assert.is_true(widgets.has_label(boxes, "explicit box colors."))
        end)
    end)

    describe("colors section", function()
        local function swatch_labels(tree)
            return widgets.labels(section(tree, "Colors"))
        end

        it("lists every theme color sorted by name with its value", function()
            register("zz_colors", { colors = { text = "#eeeeee", box = "#101010", accent = "#ff8800" } })
            select_theme("zz_colors")

            local labels = swatch_labels(build())

            assert.same({ "Colors", "accent #ff8800", "box #101010", "text #eeeeee" }, labels)
        end)

        it("draws each swatch as a flat image of its color", function()
            register("zz_colors", { colors = { text = "#eeeeee" } })
            select_theme("zz_colors")

            local images = widgets.query(section(build(), "Colors"), { type = "Image" })

            assert.equal(1, #images)
            assert.equal(sbz_ui.solid_texture("#eeeeee"), images[1].texture_name)
            assert.equal(0.8, images[1].w)
            assert.equal(0.5, images[1].h)
        end)

        it("names the list colors by role", function()
            register("zz_list", { list_colors = { "#111111", "#222222", "#333333", "#444444", "#555555" } })
            select_theme("zz_list")

            local labels = swatch_labels(build())

            assert.same({
                "Colors",
                "list: slot #111111",
                "list: slot hover #222222",
                "list: slot border #333333",
                "list: tooltip bg #444444",
                "list: tooltip text #555555",
            }, labels)
        end)

        it("names a shorter list color set by the same roles", function()
            register("zz_list2", { list_colors = { "#111111", "#222222" } })
            select_theme("zz_list2")

            assert.same({ "Colors", "list: slot #111111", "list: slot hover #222222" }, swatch_labels(build()))
        end)

        it("shows the box border with its width", function()
            register("zz_border", { colors = { box = "#101010" }, box_border = { color = "#abcdef", width = -2 } })
            select_theme("zz_border")

            local labels = swatch_labels(build())

            assert.equal("box border (-2) #abcdef", labels[#labels])
        end)

        it("shows no border swatch when the theme has none", function()
            register("zz_noborder", { colors = { box = "#101010" } })
            select_theme("zz_noborder")

            assert.same({ "Colors", "box #101010" }, swatch_labels(build()))
        end)

        it("puts theme colors first, then list colors, then the border", function()
            register("zz_all", {
                colors = { box = "#101010" },
                list_colors = { "#111111", "#222222" },
                box_border = { color = "#abcdef", width = 1 },
            })
            select_theme("zz_all")

            assert.same({
                "Colors",
                "box #101010",
                "list: slot #111111",
                "list: slot hover #222222",
                "box border (1) #abcdef",
            }, swatch_labels(build()))
        end)

        it("only has the title for a theme without colors", function()
            register("zz_none")
            select_theme("zz_none")

            assert.same({ "Colors" }, swatch_labels(build()))
        end)
    end)

    it("follows the player's theme", function()
        register("zz_follow", { colors = { text = "#123456" } })

        assert.is_false(widgets.has_label(build(), "#123456"))
        select_theme("zz_follow")

        assert.is_true(widgets.has_label(build(), "zz_follow (id: zz_follow)"))
        assert.is_true(widgets.has_label(build(), "text #123456"))
    end)
end)
