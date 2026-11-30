-- The inventory window itself. The flow stub runs real page builders, so this is a smoke test.

describe("inventory window", function()
    local env, player

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice", { creative = true })
        core.register_node("zz:stone", { description = "Zz Stone" })
        env.initialize()
    end)

    it("builds every built-in page without errors", function()
        for _, page in ipairs { "craft", "recipe_page", "equipment", "waypoints" } do
            local ctx = sbz_ui.get_context(player)
            ctx.page = page
            assert.has_no.errors(function()
                sbz_ui.form:show(player, ctx)
            end, "page " .. page)
            assert.is_table(sbz_ui.form.shown.alice)
        end
    end)

    it("redraws through sbz_ui.refresh", function()
        sbz_ui.refresh(player)
        sbz_ui.refresh(player)

        assert.equal(2, env.inventory_redraws)
    end)

    it("builds every built-in page in lite layout too", function()
        sbz_ui.set_setting(player, "lite", true)

        for _, page in ipairs { "craft", "recipe_page", "equipment", "waypoints" } do
            local ctx = sbz_ui.get_context(player)
            ctx.page = page
            assert.has_no.errors(function()
                sbz_ui.form:show(player, ctx)
            end, "page " .. page)
        end
    end)

    it("shows the tab strip once, in whichever column the layout puts it", function()
        for _, lite in ipairs { false, true } do
            sbz_ui.set_setting(player, "lite", lite)
            local ctx = sbz_ui.get_context(player)
            sbz_ui.form:show(player, ctx)

            local tabs = sbz_env.widgets.query(sbz_ui.form.shown.alice, { type = "ImageButton", tooltip = "Crafting Grid" })
            assert.equal(1, #tabs, "lite=" .. tostring(lite))
        end
    end)

    it("falls back to the default page for an unknown page, and corrects the context", function()
        local ctx = sbz_ui.get_context(player)
        ctx.page = "no_such_page"

        assert.has_no.errors(function()
            sbz_ui.form:show(player, ctx)
        end)

        assert.equal(sbz_ui.default, ctx.page)
        assert.is_truthy(env.log_matches("warning", "Unknown page 'no_such_page'"))
    end)

    it("logs an error and draws nothing when the default page is missing too", function()
        local ctx = sbz_ui.get_context(player)
        ctx.page = "no_such_page"
        sbz_ui.pages[sbz_ui.default] = nil

        sbz_ui.form:show(player, ctx)

        assert.equal("Nil", sbz_ui.form.shown.alice.type)
        assert.is_truthy(env.log_matches("error", "Default page 'craft' is not registered"))
    end)

    describe("page changes", function()
        it("set_page switches the page and redraws", function()
            sbz_ui.set_page(player, "recipe_page")

            assert.equal("recipe_page", sbz_ui.get_context(player).page)
            assert.equal(1, env.inventory_redraws)
        end)

        it("change_page switches the page without redrawing", function()
            sbz_ui.change_page(player, sbz_ui.get_context(player), "recipe_page")

            assert.equal("recipe_page", sbz_ui.get_context(player).page)
            assert.is_nil(env.inventory_redraws)
        end)
    end)

    describe("error notice", function()
        local ctx

        before_each(function()
            ctx = sbz_ui.get_context(player)
        end)

        it("is stored, sounds an error and is drawn as a banner", function()
            sbz_ui.show_error(player, "Something broke")
            sbz_ui.form:show(player, ctx)

            assert.equal("Something broke", ctx.notice)
            assert.equal("ui_click", env.sounds[1])
            local banner = sbz_env.widgets.first(sbz_ui.form.shown.alice, { type = "Hypertext" })
            assert.is_truthy(banner.text:find("Something broke", 1, true))
        end)

        it("does not redraw by itself", function()
            sbz_ui.show_error(player, "Something broke")

            assert.is_nil(env.inventory_redraws)
        end)

        it("clears itself after 4 seconds and redraws", function()
            sbz_ui.show_error(player, "Something broke")

            assert.equal(4, env.after_queue[1].delay)
            env.run_after()

            assert.is_nil(ctx.notice)
            assert.equal(1, env.inventory_redraws)
        end)

        it("lets a newer notice outlive the timer of an older one", function()
            sbz_ui.show_error(player, "first")
            sbz_ui.show_error(player, "second")

            env.after_queue[1].fn() -- timer of "first"

            assert.equal("second", ctx.notice)
            assert.is_nil(env.inventory_redraws)

            env.after_queue[2].fn() -- timer of "second"
            assert.is_nil(ctx.notice)
        end)

        it("does not touch a notice that a page change already cleared", function()
            sbz_ui.show_error(player, "Something broke")
            sbz_ui.change_page(player, ctx, "recipe_page")

            env.run_after()

            assert.is_nil(env.inventory_redraws)
        end)

        it("survives the player leaving before the timer fires", function()
            sbz_ui.show_error(player, "Something broke")
            env.leave(player)

            assert.has_no.errors(function()
                env.run_after()
            end)
        end)
    end)
end)
