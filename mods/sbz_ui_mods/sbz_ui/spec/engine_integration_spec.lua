-- Engine adapters installed by init.lua: craft hook, creative compat, join order (src/engine).

describe("engine integration", function()
    describe("craft hook", function()
        local env

        before_each(function()
            env = sbz_env.load()
            core.register_craftitem("zz:a", { description = "A" })
            core.register_craftitem("zz:out", { description = "Out" })
        end)

        ---Definitions with output `zz:out`, as the engine received them.
        local function received()
            local list = {}
            for _, def in ipairs(env.craft_defs) do
                if def.output == "zz:out" then list[#list + 1] = def end
            end
            return list
        end

        it("hands plain crafts to the engine untouched", function()
            local def = { output = "zz:out", recipe = { { "zz:a" } } }

            core.register_craft(def)

            assert.equal(def, received()[1])
        end)

        it("strips `canonical` before the engine sees the craft", function()
            core.register_craft { output = "zz:out", recipe = { { "zz:a" } }, canonical = true }

            local def = received()[1]
            assert.is_nil(def.canonical)
            assert.equal("zz:out", def.output)
            assert.same({ { "zz:a" } }, def.recipe)
        end)

        it("does not change the table the caller passed in", function()
            local def = { output = "zz:out", recipe = { { "zz:a" } }, canonical = true }

            core.register_craft(def)

            assert.is_true(def.canonical)
            assert.is_not.equal(def, received()[1])
        end)

        it("still registers the craft with the engine", function()
            core.register_craft { output = "zz:out", recipe = { { "zz:a" } }, canonical = true }

            assert.equal(1, #core.get_all_craft_recipes("zz:out"))
        end)

        it("treats `canonical = false` as plain", function()
            local def = { output = "zz:out", recipe = { { "zz:a" } }, canonical = false }

            core.register_craft(def)

            assert.equal(def, received()[1])
        end)

        it("records the craft as canonical for the recipe store", function()
            core.register_craft { output = "zz:out", recipe = { { "zz:a" } }, canonical = true }
            env.initialize()

            assert.is_true(sbz_ui.get_recipe_list("zz:out")[1].canonical)
        end)
    end)

    describe("creative compat", function()
        it("silences the creative mod's own inventory formspec", function()
            local drawn = 0
            local env = sbz_env.load {
                globals = {
                    creative = {
                        set_creative_formspec = function()
                            drawn = drawn + 1
                        end,
                    },
                },
            }
            local player = env.add_player("alice")

            creative.set_creative_formspec(player, 0, 1)

            assert.equal(0, drawn)
        end)

        it("also handles the older creative_inventory global", function()
            local drawn = 0
            local env = sbz_env.load {
                globals = {
                    creative_inventory = {
                        set_creative_formspec = function()
                            drawn = drawn + 1
                        end,
                    },
                },
            }
            local player = env.add_player("alice")

            creative_inventory.set_creative_formspec(player, 0, 1) -- luacheck: ignore 113

            assert.equal(0, drawn)
        end)

        it("does nothing when the creative mod is absent", function()
            assert.has_no.errors(function()
                sbz_env.load()
            end)
            assert.is_nil(rawget(_G, "creative"))
        end)
    end)

    describe("join order", function()
        it("runs the waypoint HUD setup before every other join callback", function()
            local env = sbz_env.load()
            local player = env.add_player("alice")
            sbz_ui.waypoints.update_slot(player, 1, function(w)
                w.active = true
                w.world_pos = { x = 1, y = 2, z = 3 }
            end)
            player.huds = {} -- as after a relog
            local huds_at_join
            core.register_on_joinplayer(function(p)
                huds_at_join = 0
                for _ in pairs(p.huds) do
                    huds_at_join = huds_at_join + 1
                end
            end)

            env.join(player)

            assert.equal(2, huds_at_join)
        end)

        it("is the first registered join callback", function()
            sbz_env.load()

            assert.equal(sbz_ui.waypoints.setup_player, core.registered_on_joinplayers[1])
        end)
    end)
end)
