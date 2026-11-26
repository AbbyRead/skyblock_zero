-- Startup: ordered phases, then initialized callbacks (docs: API.md "Crafts" callbacks).

describe("startup lifecycle", function()
    local env

    before_each(function()
        env = sbz_env.load()
    end)

    it("runs the recipe and category phases, then callbacks, once the delayed init fires", function()
        local seen
        sbz_ui.register_on_initialized(function()
            seen = {
                recipes = sbz_ui._crafting.initialized,
                categories = sbz_ui.categories_initialized,
            }
        end)

        assert.is_false(sbz_ui.is_ready())
        env.run_after()

        assert.is_true(sbz_ui.is_ready())
        assert.same({ recipes = true, categories = true }, seen)
    end)

    it("warns and skips callbacks registered after startup finished", function()
        env.initialize()
        local ran = false
        sbz_ui.register_on_initialized(function()
            ran = true
        end)
        env.initialize() -- idempotent

        assert.is_false(ran)
        assert.is_truthy(env.log_matches("warning", "after initialization"))
    end)

    it("runs each phase only once when initialize is called twice", function()
        local imported = 0
        sbz_ui.register_on_craft_registered(function()
            imported = imported + 1
        end)
        core.register_craftitem("zz:a", { description = "A" })
        core.register_craftitem("zz:out", { description = "Out" })
        core.register_craft { output = "zz:out", recipe = { { "zz:a" } } }
        local calls = 0
        sbz_ui.register_on_initialized(function()
            calls = calls + 1
        end)

        sbz_ui.initialize()
        sbz_ui.initialize()
        env.run_after() -- the scheduled call is a third attempt

        assert.equal(1, imported)
        assert.equal(1, calls)
        local sizes = 0
        for _, entry in ipairs(env.logs) do
            if entry.text:find("Category sizes", 1, true) then sizes = sizes + 1 end
        end
        assert.equal(1, sizes)
    end)

    it("runs initialized callbacks in registration order", function()
        local order = {}
        for i = 1, 3 do
            sbz_ui.register_on_initialized(function()
                order[#order + 1] = i
            end)
        end

        env.initialize()

        assert.same({ 1, 2, 3 }, order)
    end)

    it("only accepts functions as initialized callbacks", function()
        assert.has_error(function()
            sbz_ui.register_on_initialized("not a function")
        end)
    end)

    it("warns about a callback registered by another initialized callback", function()
        local ran = false
        sbz_ui.register_on_initialized(function()
            sbz_ui.register_on_initialized(function()
                ran = true
            end)
        end)

        env.initialize()

        assert.is_false(ran)
        assert.is_truthy(env.log_matches("warning", "after initialization"))
    end)

    it("leaves is_ready false when a phase fails", function()
        core.register_craftitem("zz:a", { description = "A" })
        core.register_craftitem("zz:out", { description = "Out" })
        core.register_craft { output = "zz:out", recipe = { { "zz:a" } } }
        sbz_ui.register_on_craft_registered(function()
            error("boom")
        end)
        local ran = false
        sbz_ui.register_on_initialized(function()
            ran = true
        end)

        assert.has_error(sbz_ui.initialize)

        assert.is_false(sbz_ui.is_ready())
        assert.is_false(ran)
        assert.is_false(sbz_ui.categories_initialized)
    end)

    -- Suspected defect: `running` is never reset when a phase throws.
    it("can be retried after a phase failed", function()
        core.register_craftitem("zz:a", { description = "A" })
        core.register_craftitem("zz:out", { description = "Out" })
        core.register_craft { output = "zz:out", recipe = { { "zz:a" } } }
        local fail = true
        sbz_ui.register_on_craft_registered(function()
            if fail then error("boom") end
        end)
        pcall(sbz_ui.initialize)
        fail = false

        sbz_ui.initialize()

        assert.is_true(sbz_ui.is_ready())
    end)
end)
