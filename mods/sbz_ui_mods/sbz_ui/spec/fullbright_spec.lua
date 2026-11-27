-- Fullbright: universal lighting toggle (docs/SETTINGS.md, docs/FEATURES.md).

describe("fullbright", function()
    local env, plain, server

    local function fullbright()
        return sbz_ui.fullbright
    end

    ---Last chat line sent to a player.
    local function last_chat(player)
        local text
        for _, entry in ipairs(env.chat) do
            if entry.to == player:get_player_name() then text = entry.text end
        end
        return text
    end

    local function run_command(player, param)
        local command = core.registered_chatcommands.fullbright
        return command.func(player:get_player_name(), param)
    end

    local function button()
        for _, def in ipairs(sbz_ui.buttons) do
            if def.name == "fullbright" then return def end
        end
    end

    before_each(function()
        env = sbz_env.load()
        plain = env.add_player("plain")
        server = env.add_player("admin", { privs = { server = true } })
    end)

    it("is limited to creative mode or the server privilege by default", function()
        assert.is_false(fullbright().is_available(plain))
        assert.is_true(fullbright().is_available(server))

        local ok, reason = fullbright().set_enabled(plain, true)
        assert.is_false(ok)
        assert.is_string(reason)
        assert.is_nil(plain.lighting)
    end)

    it("applies the lighting preset and remembers the state", function()
        assert.is_false(fullbright().is_enabled(server))

        local ok = fullbright().set_enabled(server, true)

        assert.is_true(ok)
        assert.is_true(fullbright().is_enabled(server))
        assert.equal(255, server.lighting.static.light_curve[1])

        fullbright().set_enabled(server, false)

        assert.is_false(fullbright().is_enabled(server))
        assert.equal(0, #server.lighting.static.light_curve)
    end)

    it("maps all 16 light levels to full brightness with no ambient occlusion", function()
        fullbright().set_enabled(server, true)

        local static = server.lighting.static
        assert.equal(16, #static.light_curve)
        for level = 1, 16 do
            assert.equal(255, static.light_curve[level])
        end
        assert.equal(0, static.ao_gamma)
    end)

    it("restores the engine's default ao_gamma when switched off", function()
        fullbright().set_enabled(server, true)
        fullbright().set_enabled(server, false)

        assert.equal(1.8, server.lighting.static.ao_gamma)
    end)

    it("only treats the exact value true as on", function()
        local ok = fullbright().set_enabled(server, "yes")

        assert.is_true(ok)
        assert.is_false(fullbright().is_enabled(server))
    end)

    it("reads only a saved 1 as on", function()
        server:get_meta():set_int("skyblock_zero:fullbright_enabled", 2)

        assert.is_false(fullbright().is_enabled(server))
    end)

    it("saves the state only after the lighting was applied", function()
        function server:set_lighting()
            error("boom")
        end

        local ok, reason = fullbright().set_enabled(server, true)

        assert.is_false(ok)
        assert.is_string(reason)
        assert.is_false(fullbright().is_enabled(server))
        assert.is_truthy(env.log_matches("error", "set_lighting failed for admin"))
    end)

    it("reports a missing lighting API", function()
        server.set_lighting = nil

        local ok, reason = fullbright().set_enabled(server, true)

        assert.is_false(ok)
        assert.is_string(reason)
        assert.is_false(fullbright().is_enabled(server))
        assert.is_truthy(env.log_matches("error", "set_lighting unavailable"))
    end)

    describe("sbz_ui_fullbright_enabled = false", function()
        before_each(function()
            env = sbz_env.load { settings = { sbz_ui_fullbright_enabled = false } }
            plain = env.add_player("plain", { creative = true })
            server = env.add_player("admin", { privs = { server = true } })
        end)

        it("disables it for everyone, creative players and server admins included", function()
            assert.is_false(fullbright().is_available(plain))
            assert.is_false(fullbright().is_available(server))

            local ok = fullbright().set_enabled(server, true)

            assert.is_false(ok)
            assert.is_nil(server.lighting)
        end)

        it("still has /fullbright refuse", function()
            local ok, message = run_command(server, "on")

            assert.is_false(ok)
            assert.equal("Fullbright is not available to you.", message)
        end)
    end)

    describe("sbz_ui_fullbright_require_server_or_creative = false", function()
        it("allows everyone", function()
            env = sbz_env.load { settings = { sbz_ui_fullbright_require_server_or_creative = false } }
            plain = env.add_player("plain")

            assert.is_true(fullbright().is_available(plain))
            assert.is_true(fullbright().set_enabled(plain, true))
            assert.equal(255, plain.lighting.static.light_curve[1])
        end)

        it("does not override the master switch", function()
            env = sbz_env.load {
                settings = {
                    sbz_ui_fullbright_require_server_or_creative = false,
                    sbz_ui_fullbright_enabled = false,
                },
            }
            plain = env.add_player("plain")

            assert.is_false(fullbright().is_available(plain))
        end)
    end)

    describe("creative mode", function()
        it("allows the toggle through the creative mod", function()
            env = sbz_env.load {
                globals = {
                    creative = {
                        is_enabled_for = function(name)
                            return name == "builder"
                        end,
                    },
                },
            }
            local builder = env.add_player("builder")
            plain = env.add_player("plain")

            assert.is_true(fullbright().is_available(builder))
            assert.is_false(fullbright().is_available(plain))
        end)

        it("asks the creative mod instead of the creative_mode setting when it is loaded", function()
            env = sbz_env.load {
                settings = { creative_mode = true },
                globals = {
                    creative = {
                        is_enabled_for = function()
                            return false
                        end,
                    },
                },
            }
            plain = env.add_player("plain")

            assert.is_false(fullbright().is_available(plain))
        end)

        it("allows the toggle through the creative_mode setting without the creative mod", function()
            env = sbz_env.load { settings = { creative_mode = true } }
            plain = env.add_player("plain")

            assert.is_true(fullbright().is_available(plain))
        end)

        it("is off without the creative mod or setting", function()
            assert.is_false(fullbright().is_available(plain))
        end)
    end)

    describe("client support", function()
        it("refuses clients older than 5.18.0 with a reason", function()
            local old = env.add_player("old", { privs = { server = true }, protocol_version = 49 })

            local ok, reason = fullbright().set_enabled(old, true)

            assert.is_false(ok)
            assert.is_truthy(reason:find("5.18.0", 1, true))
            assert.is_nil(old.lighting)
            assert.is_false(fullbright().is_enabled(old))
            assert.is_truthy(env.log_matches("warning", "Cannot apply Fullbright to old"))
        end)

        it("accepts a client at exactly the 5.18.0 protocol", function()
            local exact = env.add_player("exact", { privs = { server = true }, protocol_version = 50 })

            assert.is_true(fullbright().set_enabled(exact, true))
        end)

        it("refuses when the server does not know the 5.18.0 protocol", function()
            core.protocol_versions = nil

            local ok, reason = fullbright().set_enabled(server, true)

            assert.is_false(ok)
            assert.is_truthy(reason:find("5.18.0", 1, true))
            assert.is_nil(server.lighting)
        end)

        it("refuses when client information is unavailable", function()
            core.get_player_information = nil

            local ok, reason = fullbright().set_enabled(server, true)

            assert.is_false(ok)
            assert.equal("Unable to check client graphics compatibility.", reason)
            assert.is_nil(server.lighting)
        end)

        it("refuses when the information lookup raises or has no protocol version", function()
            core.get_player_information = function()
                error("no connection")
            end
            local ok, reason = fullbright().set_enabled(server, true)
            assert.is_false(ok)
            assert.equal("Unable to determine client protocol version.", reason)

            core.get_player_information = function()
                return {}
            end
            ok, reason = fullbright().set_enabled(server, true)
            assert.is_false(ok)
            assert.equal("Unable to determine client protocol version.", reason)
            assert.is_nil(server.lighting)
        end)
    end)

    describe("joining", function()
        it("reapplies the saved state", function()
            fullbright().set_enabled(server, true)
            server.lighting = nil -- a new session starts with the default lighting

            env.join(server)

            assert.equal(255, server.lighting.static.light_curve[1])
        end)

        it("applies the off preset when the state was never saved", function()
            env.join(server)

            assert.equal(0, #server.lighting.static.light_curve)
            assert.is_nil(last_chat(server))
        end)

        it("resets lighting for a player who may not use it, even if a state was saved", function()
            plain:get_meta():set_int("skyblock_zero:fullbright_enabled", 1)

            env.join(plain)

            assert.equal(0, #plain.lighting.static.light_curve)
            assert.equal(1.8, plain.lighting.static.ao_gamma)
        end)

        it("tells a player whose client cannot use it, and does not apply it", function()
            local old = env.add_player("old", { privs = { server = true }, protocol_version = 49 })
            old:get_meta():set_int("skyblock_zero:fullbright_enabled", 1)

            env.join(old)

            assert.is_nil(old.lighting)
            assert.is_truthy(last_chat(old):find("Fullbright unavailable: ", 1, true))
        end)
    end)

    describe("/fullbright", function()
        it("is registered with an on/off parameter", function()
            local command = core.registered_chatcommands.fullbright

            assert.equal("[on|off]", command.params)
        end)

        it("turns on and off and reports the new state", function()
            local ok, message = run_command(server, "on")
            assert.is_true(ok)
            assert.equal("Fullbright: ON", message)
            assert.is_true(fullbright().is_enabled(server))

            ok, message = run_command(server, "off")
            assert.is_true(ok)
            assert.equal("Fullbright: OFF", message)
            assert.is_false(fullbright().is_enabled(server))
        end)

        it("stays on when asked to turn on twice", function()
            run_command(server, "on")
            run_command(server, "on")

            assert.is_true(fullbright().is_enabled(server))
        end)

        it("toggles without a parameter or with an unknown one", function()
            assert.equal("Fullbright: ON", select(2, run_command(server, "")))
            assert.equal("Fullbright: OFF", select(2, run_command(server, "")))
            assert.equal("Fullbright: ON", select(2, run_command(server, "maybe")))
        end)

        it("refuses a player who may not use it", function()
            local ok, message = run_command(plain, "on")

            assert.is_false(ok)
            assert.equal("Fullbright is not available to you.", message)
            assert.is_nil(plain.lighting)
        end)

        it("returns the reason when the client is too old", function()
            local old = env.add_player("old", { privs = { server = true }, protocol_version = 49 })

            local ok, message = run_command(old, "on")

            assert.is_false(ok)
            assert.is_truthy(message:find("5.18.0", 1, true))
        end)

        it("reports an unknown player", function()
            local ok, message = core.registered_chatcommands.fullbright.func("ghost", "on")

            assert.is_false(ok)
            assert.equal("Player not found.", message)
        end)
    end)

    describe("tab button", function()
        it("is registered at the fullbright position in the strip", function()
            assert.equal(sbz_ui.button_order.fullbright, button().order)
        end)

        it("shows sun_off when off and sun_on when on, with matching tooltips", function()
            assert.equal("sun_off.png", button().texture_name(server))
            assert.equal("Fullbright: OFF", button().tooltip(server))

            fullbright().set_enabled(server, true)

            assert.equal("sun_on.png", button().texture_name(server))
            assert.equal("Fullbright: ON", button().tooltip(server))
        end)

        it("is hidden from players who cannot use fullbright", function()
            assert.is_false(button().condition(plain))
            assert.is_true(button().condition(server))
        end)

        it("is hidden for everyone when the master switch is off", function()
            env = sbz_env.load { settings = { sbz_ui_fullbright_enabled = false } }
            server = env.add_player("admin", { privs = { server = true } })

            assert.is_false(button().condition(server))
        end)

        it("toggles, chats the new state and asks for a redraw", function()
            assert.is_true(button().on_event(server))
            assert.is_true(fullbright().is_enabled(server))
            assert.equal("Fullbright: ON", last_chat(server))

            assert.is_true(button().on_event(server))
            assert.is_false(fullbright().is_enabled(server))
            assert.equal("Fullbright: OFF", last_chat(server))
        end)

        it("chats the reason and still redraws when switching fails", function()
            local old = env.add_player("old", { privs = { server = true }, protocol_version = 49 })

            assert.is_true(button().on_event(old))

            assert.is_truthy(last_chat(old):find("Fullbright unavailable: ", 1, true))
            assert.is_false(fullbright().is_enabled(old))
        end)
    end)
end)
