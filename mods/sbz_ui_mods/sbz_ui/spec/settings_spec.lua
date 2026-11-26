-- Per-player settings behind sbz_ui.get_setting / set_setting (inventory/settings.lua).

describe("player settings", function()
    local env, player

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice")
    end)

    describe("get_setting", function()
        it("returns the server default until the player stores a value", function()
            assert.is_true(sbz_ui.get_setting(player, "hide_disabled_buttons"))
            assert.is_false(sbz_ui.get_setting(player, "hide_uncraftable_items"))
            assert.is_true(sbz_ui.get_setting(player, "only_names"))
            assert.equal("sub_block", sbz_ui.get_setting(player, "hide_groups_ifempty"))
        end)

        it("converts stored text back to the type of the default", function()
            player:get_meta():set_string("sbz_ui:hide_uncraftable_items", "true")
            player:get_meta():set_string("sbz_ui:hide_disabled_buttons", "false")
            player:get_meta():set_string("sbz_ui:hide_groups_ifempty", "a, b")

            assert.is_true(sbz_ui.get_setting(player, "hide_uncraftable_items"))
            assert.is_false(sbz_ui.get_setting(player, "hide_disabled_buttons"))
            assert.equal("a, b", sbz_ui.get_setting(player, "hide_groups_ifempty"))
        end)

        it("accepts a player name as well as a player", function()
            sbz_ui.set_setting(player, "only_names", false)

            assert.is_false(sbz_ui.get_setting("alice", "only_names"))
        end)

        it("falls back to the server value for a name that is not connected", function()
            assert.is_true(sbz_ui.get_setting("nobody", "only_names"))
        end)

        it("rejects a key that is not a string", function()
            assert.has_error(function()
                sbz_ui.get_setting(player, nil)
            end)
        end)

        -- Suspected defect: the definition is nil for an unknown key, and is indexed anyway.
        it("returns nil and logs a warning for an unknown key", function()
            local value
            assert.has_no.errors(function()
                value = sbz_ui.get_setting(player, "no_such_setting")
            end)

            assert.is_nil(value)
            assert.is_truthy(env.log_matches("warning", "not found"))
        end)
    end)

    describe("set_setting", function()
        it("stores the value in player meta and reports whether it changed", function()
            assert.is_true(sbz_ui.set_setting(player, "only_names", false))
            assert.equal("false", player:get_meta():get_string("sbz_ui:only_names"))

            assert.is_false(sbz_ui.set_setting(player, "only_names", false))
        end)

        it("keeps each player's values apart", function()
            local bob = env.add_player("bob")

            sbz_ui.set_setting(player, "only_names", false)

            assert.is_true(sbz_ui.get_setting(bob, "only_names"))
        end)

        it("raises for an unknown setting", function()
            assert.has_error(function()
                sbz_ui.set_setting(player, "no_such_setting", true)
            end)
        end)

        it("stores a string setting as given", function()
            sbz_ui.set_setting(player, "hide_groups_ifempty", "sub_block,plant")

            assert.equal("sub_block,plant", sbz_ui.get_setting(player, "hide_groups_ifempty"))
        end)
    end)

    describe("a changed setting refilters the item browser", function()
        ---This spec's own items, in browser order.
        local function mine(items)
            local out = {}
            for _, name in ipairs(items) do
                if name:find("^zz:") then out[#out + 1] = name end
            end
            return out
        end

        it("applies the search text to the new setting value", function()
            core.register_node("zz:block", { description = "Block" })
            core.register_node("zz:slab", { description = "Slab", groups = { sub_block = 1 } })
            env.initialize()
            local ctx = sbz_ui.get_context(player)
            sbz_ui.apply_filter(player, "")
            assert.same({ "zz:block" }, mine(ctx.items))

            sbz_ui.set_setting(player, "hide_groups_ifempty", "none")

            assert.same({ "zz:block", "zz:slab" }, mine(ctx.items))
        end)

        it("keeps the text typed in the search box", function()
            core.register_node("zz:block", { description = "Block" })
            core.register_node("zz:stone", { description = "Stone" })
            env.initialize()
            local ctx = sbz_ui.get_context(player)
            ctx.form.searchbox = "stone"

            sbz_ui.set_setting(player, "only_names", false)

            assert.equal("stone", ctx.filter)
            assert.same({ "zz:stone" }, mine(ctx.items))
        end)
    end)

    describe("playersettings integration", function()
        ---@type table<string, table>
        local registered

        before_each(function()
            registered = {}
            env = sbz_env.load {
                mods = { playersettings = "/tmp" },
                globals = {
                    playersettings = {
                        register = function(name, def)
                            registered[name] = def
                        end,
                    },
                },
            }
            player = env.add_player("alice")
        end)

        it("registers every setting once all mods are loaded", function()
            assert.is_nil(next(registered))

            env.fire_mods_loaded()

            for _, key in ipairs { "lite", "hide_disabled_buttons", "hide_uncraftable_items", "hide_groups_ifempty", "only_names" } do
                assert.is_table(registered["sbz_ui:" .. key], key)
            end
            assert.equal("boolean", registered["sbz_ui:lite"].type)
            assert.equal("string", registered["sbz_ui:hide_groups_ifempty"].type)
            assert.is_false(registered["sbz_ui:lite"].default)
        end)

        it("notifies listeners when the playersettings mod changes a value", function()
            env.fire_mods_loaded()
            local seen = {}
            sbz_ui.register_on_setting_changed(function(_, key, old, new)
                seen[#seen + 1] = { key, old, new }
            end)

            registered["sbz_ui:lite"].afterchange("alice", false, true)
            registered["sbz_ui:lite"].afterchange("alice", true, true)

            assert.same({ { "lite", false, true } }, seen)
        end)

        it("is skipped without the playersettings mod", function()
            local plain = sbz_env.load {
                globals = {
                    playersettings = {
                        register = function(name)
                            error("registered " .. name)
                        end,
                    },
                },
            }

            assert.has_no.errors(plain.fire_mods_loaded)
        end)
    end)
end)
