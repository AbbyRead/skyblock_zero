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
        for _, page in ipairs { "craft", "craftguide", "equipment", "waypoints" } do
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

    pending("TODO: lite layout builds every page too")
    pending("TODO: set_page redraws, change_page does not")
    pending("TODO: notice banner clears itself after its timer")
end)
