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

    describe("retrying after a failure", function()
        local function register_simple_craft()
            core.register_craftitem("zz:a", { description = "A" })
            core.register_craftitem("zz:out", { description = "Out" })
            core.register_craft { output = "zz:out", recipe = { { "zz:a" } } }
        end

        it("keeps raising while the failure persists, then succeeds once it is gone", function()
            register_simple_craft()
            local fail = true
            sbz_ui.register_on_craft_registered(function()
                if fail then error("boom") end
            end)

            assert.has_error(sbz_ui.initialize)
            assert.has_error(sbz_ui.initialize)
            assert.is_false(sbz_ui.is_ready())
            fail = false
            sbz_ui.initialize()

            assert.is_true(sbz_ui.is_ready())
            assert.is_true(sbz_ui.categories_initialized)
        end)

        it("does not duplicate recipes registered by the failed attempt", function()
            register_simple_craft()
            local fail = true
            sbz_ui.register_on_craft_registered(function()
                if fail then error("boom") end
            end)
            pcall(sbz_ui.initialize)
            fail = false

            sbz_ui.initialize()

            assert.equal(1, #sbz_ui.get_recipe_list("zz:out"))
            assert.equal(1, #sbz_ui.get_usage_list("zz:a"))
        end)

        it("keeps recipes other mods registered before initialization", function()
            register_simple_craft()
            local early = sbz_ui.register_craft {
                type = "custom",
                output = "zz:out",
                items = { "zz:a" },
            }
            local fail = true
            sbz_ui.register_on_craft_registered(function(_, recipe)
                if fail and recipe ~= early then error("boom") end
            end)
            pcall(sbz_ui.initialize)
            assert.is_false(sbz_ui._crafting.initialized)
            fail = false

            sbz_ui.initialize()

            local count = 0
            for _, recipe in ipairs(sbz_ui.get_recipe_list("zz:out")) do
                if recipe == early then count = count + 1 end
            end
            assert.equal(1, count)
            assert.equal(2, #sbz_ui.get_recipe_list("zz:out"))
        end)

        it("rolls back the usage index when building it fails midway", function()
            core.register_craftitem("zz:a", { description = "A" })
            core.register_craftitem("zz:b", { description = "B" })
            core.register_craftitem("zz:out1", { description = "Out 1" })
            core.register_craftitem("zz:out2", { description = "Out 2" })
            core.register_craft { output = "zz:out1", recipe = { { "zz:a" } } }
            core.register_craft { output = "zz:out2", recipe = { { "zz:b" } } }
            local real = sbz_ui.get_matching_items
            local fail = true
            -- Fail on the second recipe the index builder looks at, once the first has been indexed
            sbz_ui.get_matching_items = function(...)
                if fail and next(sbz_ui.crafts_for.usage) ~= nil then error("boom") end
                return real(...)
            end

            assert.has_error(sbz_ui.initialize)
            assert.is_nil(next(sbz_ui.crafts_for.usage))
            fail = false
            sbz_ui.initialize()

            assert.equal(1, #sbz_ui.get_usage_list("zz:a"))
            assert.equal(1, #sbz_ui.get_usage_list("zz:b"))
        end)

        it("marks recipes as not imported when a late step of the import fails", function()
            register_simple_craft()
            local real = sbz_ui._crafting.sort_all_craft_arrays
            local fail = true
            sbz_ui._crafting.sort_all_craft_arrays = function(...)
                if fail then error("boom") end
                return real(...)
            end

            assert.has_error(sbz_ui.initialize)
            assert.is_false(sbz_ui._crafting.initialized)
            fail = false
            sbz_ui.initialize()

            assert.is_true(sbz_ui._crafting.initialized)
            assert.equal(1, #sbz_ui.get_recipe_list("zz:out"))
        end)

        it("resumes at the failing initialized callback without rerunning earlier ones", function()
            local runs = { 0, 0, 0 }
            local fail = true
            sbz_ui.register_on_initialized(function()
                runs[1] = runs[1] + 1
            end)
            sbz_ui.register_on_initialized(function()
                runs[2] = runs[2] + 1
                if fail then error("boom") end
            end)
            sbz_ui.register_on_initialized(function()
                runs[3] = runs[3] + 1
            end)

            assert.has_error(sbz_ui.initialize)
            assert.same({ 1, 1, 0 }, runs)
            assert.is_false(sbz_ui.is_ready())
            fail = false
            sbz_ui.initialize()

            assert.same({ 1, 2, 1 }, runs)
            assert.is_true(sbz_ui.is_ready())
        end)

        it("does not rerun phases that completed", function()
            register_simple_craft()
            local imported = 0
            sbz_ui.register_on_craft_registered(function()
                imported = imported + 1
            end)
            local fail = true
            sbz_ui.register_on_initialized(function()
                if fail then error("boom") end
            end)
            pcall(sbz_ui.initialize)
            local imported_first = imported
            fail = false

            sbz_ui.initialize()

            assert.equal(imported_first, imported)
        end)

        it("passes the original error message through", function()
            sbz_ui.register_on_initialized(function()
                error("specific failure", 0)
            end)

            local ok, err = pcall(sbz_ui.initialize)

            assert.is_false(ok)
            assert.equal("specific failure", err)
        end)
    end)
end)
