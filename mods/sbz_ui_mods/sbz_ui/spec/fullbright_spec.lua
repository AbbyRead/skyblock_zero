-- Fullbright: universal lighting toggle (docs/SETTINGS.md, docs/FEATURES.md).

describe("fullbright", function()
    local env, plain, server

    local function fullbright()
        return sbz_ui.fullbright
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

    pending("TODO: sbz_ui_fullbright_enabled = false disables it for everyone")
    pending("TODO: sbz_ui_fullbright_require_server_or_creative = false allows everyone")
    pending("TODO: creative mode (via the creative mod or creative_mode setting) also allows it")
    pending("TODO: clients older than 5.18.0 are refused with a reason")
    pending("TODO: join reapplies the saved state, or resets lighting for players who may not use it")
    pending("TODO: /fullbright [on|off] toggles and reports")
    pending("TODO: tab button shows sun_on / sun_off and is hidden when unavailable")
end)
