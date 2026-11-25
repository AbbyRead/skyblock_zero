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

    pending("TODO: initialize() called twice runs each phase only once")
    pending("TODO: a failing phase leaves is_ready() false")
end)
