-- Waypoints: five HUD waypoints per player (docs/FEATURES.md).

describe("waypoints", function()
    local env, player, waypoints
    local widgets = sbz_env.widgets

    local function hud_count()
        local n = 0
        for _ in pairs(player.huds) do
            n = n + 1
        end
        return n
    end

    local function hud_names()
        local names = {}
        for _, def in pairs(player.huds) do
            names[#names + 1] = def.name
        end
        table.sort(names)
        return names
    end

    ---The HUD element of the given type (there is one text and one icon per shown slot).
    local function hud_of_type(kind)
        for _, def in pairs(player.huds) do
            if def.type == kind then return def end
        end
    end

    local function show(slot, change)
        waypoints.update_slot(player, slot, function(w)
            w.active = true
            w.world_pos = { x = 1, y = 2, z = 3 }
            if change then change(w) end
        end)
    end

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice")
        waypoints = sbz_ui.waypoints
    end)

    it("saves a slot and adds HUD elements only while it is active", function()
        waypoints.update_slot(player, 2, function(w)
            w.name = "Base"
            w.world_pos = { x = 1, y = 2, z = 3 }
            w.active = true
        end)

        assert.equal("Base", waypoints.get_data(player).data[2].name)
        assert.equal(2, hud_count()) -- text and icon

        waypoints.update_slot(player, 2, function(w)
            w.active = false
        end)

        assert.equal("Base", waypoints.get_data(player).data[2].name) -- still saved
        assert.equal(0, hud_count())
    end)

    it("shows coordinates in the HUD name when display_pos is on", function()
        waypoints.update_slot(player, 1, function(w)
            w.name = "Base"
            w.world_pos = { x = 1, y = 2, z = 3 }
            w.active = true
        end)
        assert.is_true(table.indexof(hud_names(), "Base") > 0)

        waypoints.set_display_pos(player, true)

        assert.equal(2, hud_count()) -- replaced, not duplicated
        assert.is_true(table.indexof(hud_names(), "( 1,  2,  3), Base") > 0)
    end)

    describe("HUD elements", function()
        it("name an unnamed waypoint 'Waypoint <slot>'", function()
            show(4)

            assert.equal("Waypoint 4", hud_of_type("waypoint").name)
        end)

        it("show only the coordinates for an unnamed waypoint when display_pos is on", function()
            show(4)
            waypoints.set_display_pos(player, true)

            assert.equal("( 1,  2,  3)", hud_of_type("waypoint").name)
        end)

        it("turns display_pos back off", function()
            show(1, function(w)
                w.name = "Base"
            end)
            waypoints.set_display_pos(player, true)
            waypoints.set_display_pos(player, false)

            assert.equal("Base", hud_of_type("waypoint").name)
            assert.is_nil(waypoints.get_data(player).display_pos)
        end)

        it("pads coordinates to two characters and keeps negatives", function()
            assert.equal("( 1, 12, -3)", waypoints.format_coords({ x = 1, y = 12, z = -3 }))
        end)

        it("use the world position and an 'm' distance suffix", function()
            show(1)

            local text = hud_of_type("waypoint")
            assert.same({ x = 1, y = 2, z = 3 }, text.world_pos)
            assert.equal("m", text.text)
            assert.same({ x = 1, y = 2, z = 3 }, hud_of_type("image_waypoint").world_pos)
        end)

        it("fall back to the origin without a position", function()
            waypoints.update_slot(player, 1, function(w)
                w.active = true
            end)

            assert.same({ x = 0, y = 0, z = 0 }, hud_of_type("waypoint").world_pos)
        end)

        it("use the old hud_elem_type field on engines without hud_def_type_field", function()
            env = sbz_env.load { features = { hud_def_type_field = false } }
            player = env.add_player("alice")
            waypoints = sbz_ui.waypoints

            show(1)

            local kinds = {}
            for _, def in pairs(player.huds) do
                assert.is_nil(def.type)
                kinds[#kinds + 1] = def.hud_elem_type
            end
            table.sort(kinds)
            assert.same({ "image_waypoint", "waypoint" }, kinds)
        end)

        it("draw the icon enlarged and raised above the text", function()
            show(1)

            local icon = hud_of_type("image_waypoint")
            assert.same({ x = 2.5, y = 2.5 }, icon.scale)
            assert.same({ x = 0, y = -40 }, icon.offset)
        end)

        it("are removed once, not again on later changes of a hidden slot", function()
            show(1)
            local removed = {}
            local hud_remove = player.hud_remove
            function player:hud_remove(id)
                removed[#removed + 1] = id
                return hud_remove(self, id)
            end

            show(1, function(w)
                w.active = false
            end)
            assert.equal(2, #removed)

            show(1, function(w)
                w.active = false
                w.name = "Still hidden"
            end)
            assert.equal(2, #removed)
        end)

        it("replace the previous elements of the slot instead of piling up", function()
            show(1)
            show(1, function(w)
                w.name = "Again"
            end)
            show(1, function(w)
                w.name = "Third"
            end)

            assert.equal(2, hud_count())
            assert.same({ "Third" }, { hud_of_type("waypoint").name })
        end)

        it("keep the other slots' elements when one slot changes", function()
            show(1)
            show(2)
            show(1, function(w)
                w.active = false
            end)

            assert.equal(2, hud_count())
            assert.equal("Waypoint 2", hud_of_type("waypoint").name)
        end)

        it("are not touched by editing a slot that never had a waypoint", function()
            waypoints.update_slot(player, 5, function(w)
                w.name = "Quiet"
            end)

            assert.equal(0, hud_count())
        end)
    end)

    describe("colors", function()
        it("offer 16 colors starting with white, each with a numeric rgb", function()
            assert.equal(16, #waypoints.hud_colors)
            assert.equal("#FFFFFF", waypoints.hud_colors[1].hex)
            assert.equal(0xFFFFFF, waypoints.hud_colors[1].rgb)
            assert.equal(0xF77C52, waypoints.hud_colors[3].rgb)
            assert.equal("Orange", waypoints.hud_colors[3].name)
        end)

        it("default to white", function()
            show(1)

            assert.equal(0xFFFFFF, hud_of_type("waypoint").number)
            assert.is_truthy(hud_of_type("image_waypoint").text:find("#FFFFFF", 1, true))
        end)

        it("pick the stored index from hud_colors for the text and the icon", function()
            show(1, function(w)
                w.color = 3
            end)

            assert.equal(0xF77C52, hud_of_type("waypoint").number)
            assert.is_truthy(hud_of_type("image_waypoint").text:find("#F77C52", 1, true))
        end)

        it("draw the icon bright when active and dark otherwise", function()
            assert.is_truthy(waypoints.icon(true, "#FFFFFF"):find("waypoint_icon_overlay_bright.png", 1, true))
            assert.is_truthy(waypoints.icon(false, "#FFFFFF"):find("waypoint_icon_overlay_dark.png", 1, true))
            assert.is_truthy(waypoints.icon(nil, "#FFFFFF"):find("waypoint_icon_overlay_dark.png", 1, true))
        end)
    end)

    describe("storage", function()
        it("has five slots", function()
            assert.equal(5, waypoints.SLOT_COUNT)
        end)

        it("returns empty data for a new player", function()
            assert.same({}, waypoints.get_data(player).data)
        end)

        it("writes nothing to the player meta while there is no data and no display_pos", function()
            waypoints.set_display_pos(player, true)
            assert.is_truthy(player:get_meta():get("ui_waypoints"))

            waypoints.set_display_pos(player, false)

            assert.equal("", player:get_meta():get_string("ui_waypoints"))
        end)

        it("round-trips slots and display_pos through the meta", function()
            show(3, function(w)
                w.name = "Mine"
                w.color = 7
            end)
            waypoints.set_display_pos(player, true)

            local data = waypoints.get_data(player)

            assert.equal("Mine", data.data[3].name)
            assert.equal(7, data.data[3].color)
            assert.is_true(data.display_pos)
        end)
    end)

    describe("damaged saved data", function()
        ---Store a value as a hand edit or an older version could have left it.
        ---(The mock keeps metadata through core.write_json like the mod does.)
        local function join_with(value)
            player:get_meta():set_string("ui_waypoints", core.write_json(value))
            player.huds = {}
            env.join(player)
        end

        ---One active slot 1 with `fields` on top.
        local function slot(fields)
            fields.active = true
            return { data = { [1] = fields } }
        end

        local POS = { x = 1, y = 2, z = 3 }

        it("shows white for a color index that does not exist", function()
            for _, bad in ipairs { 0, 17, -1, 1.5, "red", {}, true } do
                join_with(slot { color = bad, world_pos = POS })

                assert.equal(0xFFFFFF, hud_of_type("waypoint").number, tostring(bad))
                assert.is_nil(waypoints.get_data(player).data[1].color, tostring(bad))
            end
        end)

        it("keeps a valid color", function()
            join_with(slot { color = 3, world_pos = POS })

            assert.equal(3, waypoints.get_data(player).data[1].color)
            assert.equal(0xF77C52, hud_of_type("waypoint").number)
        end)

        it("ignores a position that is not three numbers", function()
            for _, bad in ipairs { "home", 5, { x = 1 }, { x = 1, y = "2", z = 3 }, {} } do
                join_with(slot { world_pos = bad })

                assert.is_nil(waypoints.get_data(player).data[1].world_pos, tostring(bad))
                assert.same({ x = 0, y = 0, z = 0 }, hud_of_type("waypoint").world_pos, tostring(bad))
            end
        end)

        it("keeps a valid position", function()
            join_with(slot { world_pos = { x = 4, y = 5, z = 6 } })

            assert.same({ x = 4, y = 5, z = 6 }, waypoints.get_data(player).data[1].world_pos)
        end)

        it("ignores a name that is not text", function()
            for _, bad in ipairs { 5, true, {} } do
                join_with(slot { name = bad })

                assert.is_nil(waypoints.get_data(player).data[1].name, tostring(bad))
                assert.equal("Waypoint 1", hud_of_type("waypoint").name, tostring(bad))
            end
        end)

        it("drops a slot that is not a table and keeps the others", function()
            join_with { data = { [1] = "junk", [2] = { active = true, name = "Base" } } }

            local data = waypoints.get_data(player).data
            assert.is_nil(data[1])
            assert.equal("Base", data[2].name)
        end)

        it("starts empty when the saved data is not a table at all", function()
            for _, bad in ipairs { 5, "text", true } do
                join_with(bad)

                assert.same({}, waypoints.get_data(player).data, tostring(bad))
                assert.equal(0, hud_count(), tostring(bad))
            end
        end)

        it("starts empty when the saved data cannot be read", function()
            player:get_meta():set_string("ui_waypoints", "not json")
            player.huds = {}
            env.join(player)

            assert.same({}, waypoints.get_data(player).data)
        end)

        it("reports unreadable saved data once, not on every read", function()
            player:get_meta():set_string("ui_waypoints", "{not json[")
            env.logs = {}
            local function engine_errors()
                local n = 0
                for _, entry in ipairs(env.logs) do
                    if entry.level == "error" then n = n + 1 end
                end
                return n
            end

            for _ = 1, 3 do
                assert.same({}, waypoints.get_data(player).data)
            end

            assert.equal(0, engine_errors())
            local warnings = 0
            for _, entry in ipairs(env.logs) do
                if entry.level == "warning" and entry.text:find("waypoint", 1, true) then warnings = warnings + 1 end
            end
            assert.equal(1, warnings)
        end)

        it("reports again when the unreadable data changes", function()
            player:get_meta():set_string("ui_waypoints", "{not json[")
            waypoints.get_data(player)
            env.logs = {}

            player:get_meta():set_string("ui_waypoints", "[also bad")
            waypoints.get_data(player)

            assert.equal(1, #env.logs)
        end)

        it("starts empty when the slot list is not a table", function()
            join_with { data = 5, display_pos = true }

            local data = waypoints.get_data(player)
            assert.same({}, data.data)
            assert.is_true(data.display_pos)
        end)

        it("is repaired in memory only until the next change", function()
            player:get_meta():set_string("ui_waypoints", core.write_json { data = { [1] = { color = 99 } } })

            assert.is_nil(waypoints.get_data(player).data[1].color)
            assert.matches("99", player:get_meta():get("ui_waypoints"))

            waypoints.update_slot(player, 1, function(w)
                w.name = "Fixed"
            end)
            assert.is_nil(player:get_meta():get("ui_waypoints"):match("99"))
        end)
    end)

    describe("joining and leaving", function()
        it("recreates the HUD elements of every active slot on join", function()
            show(1)
            show(3)
            show(5)
            show(4, function(w)
                w.active = false
            end)
            player.huds = {} -- the engine starts a session with no elements

            env.join(player)

            assert.equal(6, hud_count())
            assert.is_true(table.indexof(hud_names(), "Waypoint 5") > 0)
        end)

        it("runs before every other join callback", function()
            local seen
            core.register_on_joinplayer(function()
                seen = hud_count()
            end)
            show(2)
            player.huds = {}

            env.join(player)

            assert.equal(2, seen)
            assert.equal(waypoints.setup_player, core.registered_on_joinplayers[1])
        end)

        it("forgets the HUD ids on leave", function()
            show(1)
            env.leave(player)
            -- A new session reuses ids from 1; stale ids would remove these unrelated elements
            player.huds = {}
            player.next_hud_id = 1
            player:hud_add({ name = "other 1" })
            player:hud_add({ name = "other 2" })

            show(1, function(w)
                w.name = "Renamed"
            end)

            local names = hud_names()
            assert.is_true(table.indexof(names, "other 1") > 0)
            assert.is_true(table.indexof(names, "other 2") > 0)
            assert.equal(4, hud_count())
        end)
    end)

    describe("page", function()
        local ctx

        local function build()
            local tree = sbz_ui.pages.waypoints.build(player, ctx, sbz_ui.get_style(player))
            return tree
        end

        local function image_buttons(tree, texture)
            return widgets.query(tree, { type = "ImageButton", texture_name = texture })
        end

        ---The nth button with a tooltip, in slot order.
        local function button(tree, tooltip, slot)
            return assert(widgets.query(tree, { type = "ImageButton", tooltip = tooltip })[slot])
        end

        before_each(function()
            ctx = sbz_ui.get_context(player)
        end)

        it("offers exactly one flag button per slot", function()
            local flags = widgets.query(build(), { type = "ImageButton", tooltip = "Set waypoint to current location" })

            assert.equal(waypoints.SLOT_COUNT, #flags)
        end)

        it("hides the inventory behind it", function()
            local _, opts = sbz_ui.pages.waypoints.build(player, ctx, sbz_ui.get_style(player))

            assert.is_false(opts.draw_inventory)
        end)

        it("labels unnamed slots 'Waypoint <slot>' and named slots by name", function()
            show(2, function(w)
                w.name = "Base"
            end)

            local tree = build()

            assert.is_true(widgets.has_label(tree, "Waypoint 1"))
            assert.is_false(widgets.has_label(tree, "Waypoint 2"))
            assert.is_true(widgets.has_label(tree, "Base"))
            assert.is_true(widgets.has_label(tree, "Waypoint 5"))
        end)

        it("shows each slot's coordinates", function()
            show(2)

            assert.is_true(widgets.has_label(build(), "( 1,  2,  3)"))
            assert.is_true(widgets.has_label(build(), "( 0,  0,  0)"))
        end)

        it("saves the rounded player position from the flag button and redraws", function()
            player:set_pos({ x = 1.4, y = 2.6, z = -3.2 })

            local redraw = widgets.click(button(build(), "Set waypoint to current location", 3), player, ctx)

            assert.is_true(redraw)
            assert.same({ x = 1, y = 3, z = -3 }, waypoints.get_data(player).data[3].world_pos)
            assert.equal(0, hud_count()) -- saved but still hidden
        end)

        it("plays the click sound for button presses", function()
            widgets.click(button(build(), "Set waypoint to current location", 1), player, ctx)

            assert.is_true(table.indexof(env.sounds, "foley_click_generic") > 0)
        end)

        it("animates the flag only for a shown waypoint with coordinates on", function()
            local function animated()
                return #widgets.query(build(), { type = "AnimatedImage" })
            end

            show(1)
            assert.equal(0, animated())

            waypoints.set_display_pos(player, true)
            assert.equal(1, animated())

            waypoints.update_slot(player, 1, function(w)
                w.active = false
            end)
            assert.equal(0, animated())
        end)

        describe("show/hide toggle", function()
            it("switches the slot and its HUD elements", function()
                local off = image_buttons(build(), "toggle_off.png")
                assert.equal(5, #off)

                assert.is_true(widgets.click(off[2], player, ctx))
                assert.is_true(waypoints.get_data(player).data[2].active)
                assert.equal(2, hud_count())
                assert.equal(1, #image_buttons(build(), "toggle_on.png"))

                widgets.click(image_buttons(build(), "toggle_on.png")[1], player, ctx)
                assert.equal(0, hud_count())
            end)
        end)

        describe("color button", function()
            it("cycles through the colors and wraps to white", function()
                -- The color button is the one whose tooltip is the slot's current color name
                local function color_button()
                    local data = waypoints.get_data(player).data[1] or {}
                    local name = waypoints.hud_colors[data.color or 1].name
                    return widgets.query(build(), { type = "ImageButton", tooltip = name })[1]
                end

                widgets.click(color_button(), player, ctx)
                assert.equal(2, waypoints.get_data(player).data[1].color)

                for _ = 1, 14 do
                    widgets.click(color_button(), player, ctx)
                end
                assert.equal(16, waypoints.get_data(player).data[1].color)

                widgets.click(color_button(), player, ctx)
                assert.equal(1, waypoints.get_data(player).data[1].color)
            end)

            it("tooltips the current color name", function()
                show(1, function(w)
                    w.color = 12
                end)

                assert.equal(1, #widgets.query(build(), { type = "ImageButton", tooltip = "Blue" }))
            end)
        end)

        describe("renaming", function()
            it("swaps the label for a field and the pencil for a checkmark while editing", function()
                local pencils = image_buttons(build(), "pencil.png")
                assert.equal(5, #pencils)

                assert.is_true(widgets.click(pencils[2], player, ctx))
                local tree = build()

                assert.equal(1, #widgets.query(tree, { type = "Field" }))
                assert.equal("rename_box_2", widgets.first(tree, { type = "Field" }).name)
                assert.equal("Waypoint 2", widgets.first(tree, { type = "Field" }).default)
                assert.equal(1, #image_buttons(tree, "sbz_checkmark.png"))
                assert.equal(4, #image_buttons(tree, "pencil.png"))
            end)

            it("starts from the stored name, not stale field text", function()
                ctx.form.rename_box_1 = "stale"

                widgets.click(image_buttons(build(), "pencil.png")[1], player, ctx)

                assert.is_nil(ctx.form.rename_box_1)
            end)

            it("saves the typed name from the checkmark", function()
                widgets.click(image_buttons(build(), "pencil.png")[3], player, ctx)
                ctx.form.rename_box_3 = "Home"

                assert.is_true(widgets.click(image_buttons(build(), "sbz_checkmark.png")[1], player, ctx))

                assert.equal("Home", waypoints.get_data(player).data[3].name)
                assert.equal(0, #widgets.query(build(), { type = "Field" }))
            end)

            it("saves the typed name on Enter too", function()
                widgets.click(image_buttons(build(), "pencil.png")[1], player, ctx)
                ctx.form.rename_box_1 = "Enter"

                local field = widgets.first(build(), { type = "Field" })
                assert.is_true(field.on_key_enter(player, ctx))

                assert.equal("Enter", waypoints.get_data(player).data[1].name)
                assert.equal(0, #widgets.query(build(), { type = "Field" }))
            end)
        end)

        describe("teleport button", function()
            it("is only offered with the teleport privilege", function()
                assert.equal(0, #image_buttons(build(), "ui_teleport.png"))

                env.privs.alice = { teleport = true }

                assert.equal(5, #image_buttons(build(), "ui_teleport.png"))
            end)

            it("moves the player to the saved position and plays a sound", function()
                env.privs.alice = { teleport = true }
                show(2)

                local result = widgets.click(image_buttons(build(), "ui_teleport.png")[2], player, ctx)

                assert.is_false(result) -- no redraw needed
                assert.same({ x = 1, y = 2, z = 3 }, player:get_pos())
                assert.is_true(table.indexof(env.sounds, "teleport") > 0)
            end)

            it("does nothing for a slot without a position", function()
                env.privs.alice = { teleport = true }

                local result = widgets.click(image_buttons(build(), "ui_teleport.png")[5], player, ctx)

                assert.is_false(result)
                assert.same({ x = 0, y = 0, z = 0 }, player:get_pos())
            end)
        end)

        describe("coordinates checkbox", function()
            it("reflects and changes display_pos", function()
                local box = widgets.first(build(), { type = "Checkbox", name = "show_coords" })
                assert.is_false(box.selected)

                ctx.form.show_coords = true
                assert.is_true(widgets.click(box, player, ctx))

                assert.is_true(waypoints.get_data(player).display_pos)
                assert.is_true(widgets.first(build(), { type = "Checkbox", name = "show_coords" }).selected)
            end)
        end)
    end)
end)
