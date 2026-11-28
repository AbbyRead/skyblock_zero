-- Privileges and the tab buttons registered in src/misc/tabs.lua (docs/FEATURES.md).

describe("tabs", function()
    local env, player

    local function button(name)
        for _, def in ipairs(sbz_ui.buttons) do
            if def.name == name then return def end
        end
    end

    local function last_chat()
        local entry = env.chat[#env.chat]
        return entry and entry.text, entry and entry.to
    end

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice")
    end)

    describe("privileges", function()
        it("registers creative and ui_full, never given to a singleplayer by default", function()
            for _, name in ipairs { "creative", "ui_full" } do
                local def = core.registered_privileges[name]
                assert.is_table(def, name)
                assert.is_truthy(def.description:find("%S"), name)
                assert.is_false(def.give_to_singleplayer, name)
            end
        end)

        describe("creative", function()
            local def

            before_each(function()
                def = core.registered_privileges.creative
            end)

            it("tells the player who granted it", function()
                def.on_grant("alice", "bob")

                local text, to = last_chat()
                assert.equal("Creative privilege granted by bob.", text)
                assert.equal("alice", to)
            end)

            it("tells the player who revoked it", function()
                def.on_revoke("alice", "bob")

                local text, to = last_chat()
                assert.equal("Creative privilege revoked by bob.", text)
                assert.equal("alice", to)
            end)

            it("copes with no granter or revoker, such as a chat command run by the server", function()
                def.on_grant("alice")
                assert.equal("Creative privilege granted by .", last_chat())

                def.on_revoke("alice")
                assert.equal("Creative privilege revoked by .", last_chat())
            end)
        end)

        describe("ui_full", function()
            local def

            before_each(function()
                def = core.registered_privileges.ui_full
            end)

            it("tells the player who forced full mode", function()
                def.on_grant("alice", "bob")

                local text, to = last_chat()
                assert.equal("Your UI is forced to full mode by bob.", text)
                assert.equal("alice", to)
            end)

            it("tells the player who revoked it", function()
                def.on_revoke("alice", "bob")

                local text, to = last_chat()
                assert.equal("bob revoked ui_full your privilege", text)
                assert.equal("alice", to)
            end)

            it("copes with no granter or revoker", function()
                def.on_grant("alice")
                assert.equal("Your UI is forced to full mode by .", last_chat())

                def.on_revoke("alice")
                assert.equal(" revoked ui_full your privilege", last_chat())
            end)
        end)
    end)

    describe("fullbright button without the fullbright module", function()
        before_each(function()
            sbz_ui.fullbright = nil
        end)

        it("is hidden and shows the off icon", function()
            local def = button("fullbright")

            assert.is_false(def.condition(player))
            assert.equal("sun_off.png", def.texture_name(player))
            assert.equal("Fullbright: OFF", def.tooltip(player))
        end)

        it("says it is unavailable and asks for no redraw", function()
            assert.is_false(button("fullbright").on_event(player))

            local text, to = last_chat()
            assert.equal("Fullbright is unavailable.", text)
            assert.equal("alice", to)
        end)
    end)

    describe("settings button", function()
        it("sits after fullbright and shows the settings icon", function()
            local def = button("settings")

            assert.equal(sbz_ui.button_order.player_settings, def.order)
            assert.equal("icon_settings.png", def.texture_name)
            assert.equal("Player Settings", def.tooltip)
        end)

        it("is always shown", function()
            assert.is_nil(button("settings").condition)
        end)

        it("opens the settings window for the player", function()
            local other = env.add_player("bob")

            button("settings").on_event(player)

            assert.is_table(sbz_ui.settings_form.shown.alice)
            assert.is_nil(sbz_ui.settings_form.shown[other:get_player_name()])
        end)
    end)

    describe("clear inventory button", function()
        it("uses the trash icon and its own position", function()
            local def = button("clear_inventory")

            assert.equal(sbz_ui.button_order.clear_inventory, def.order)
            assert.equal(sbz_ui.icons.trash, def.texture_name)
            assert.equal("Clear Inventory", def.tooltip)
        end)

        it("clears the player's inventory from the strip", function()
            core.register_craftitem("zz:junk", {})
            player:get_inventory():set_stack("main", 2, "zz:junk 5")

            button("clear_inventory").on_event(player)

            assert.is_true(player:get_inventory():is_empty("main"))
        end)
    end)

    describe("equipment and waypoints buttons", function()
        it("sit at their strip positions with their icons and tooltips", function()
            local equipment, waypoints = button("equipment"), button("waypoints")

            assert.equal(sbz_ui.button_order.equipment, equipment.order)
            assert.equal("equipment_icon.png", equipment.texture_name)
            assert.equal("Equipment", equipment.tooltip)
            assert.equal(sbz_ui.button_order.waypoints, waypoints.order)
            assert.equal("waypoint_icon.png", waypoints.texture_name)
            assert.equal("Waypoints", waypoints.tooltip)
        end)

        it("open the page of the same name, so they define no action", function()
            for _, name in ipairs { "equipment", "waypoints" } do
                assert.is_nil(button(name).on_event, name)
                assert.is_nil(button(name).condition, name)
                assert.is_table(sbz_ui.pages[name], name)
            end
        end)
    end)

    describe("to_core button", function()
        local def

        before_each(function()
            def = button("to_core")
        end)

        it("is always the last button, with an invisible image and a tooltip", function()
            local last = sbz_ui.buttons[#sbz_ui.buttons]

            assert.equal(def, last)
            assert.equal("blank.png", def.texture_name)
            assert.equal("Teleport to Core", def.tooltip)
            assert.is_false(def.drawborder)
        end)

        it("is always shown", function()
            assert.is_nil(def.condition)
        end)

        it("sends the player to the core", function()
            def.on_event(player)

            assert.equal(player, env.sent_to_core)
        end)

        it("ignores a missing player", function()
            local calls = 0
            sbz_api.send_to_core = function()
                calls = calls + 1
            end

            def.on_event(nil)

            assert.equal(0, calls)
        end)

        describe("style", function()
            local function image_for(selector)
                for _, rule in ipairs(def.style) do
                    if rule.sel == selector then return rule.bgimg end
                end
            end

            it("draws the core icon without moving the content when pressed", function()
                assert.equal("core_icon.png", def.style.bgimg)
                assert.equal(0, def.style.content_offset)
            end)

            it("swaps the image on hover and press", function()
                assert.equal("core_icon_hover.png", image_for("$hovered"))
                assert.equal("core_icon_press.png", image_for("$pressed"))
            end)

            it("gives every focus combination an image so the theme's focus style cannot replace it", function()
                assert.equal("core_icon.png", image_for("$focused"))
                assert.equal("core_icon_hover.png", image_for("$focused+hovered"))
                assert.equal("core_icon_press.png", image_for("$focused+pressed"))
            end)

            it("has exactly those five selector rules", function()
                assert.equal(5, #def.style)
            end)
        end)
    end)
end)
