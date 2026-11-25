-- Page and tab button API (API.md "Pages and buttons").

describe("pages and buttons", function()
    local env, player

    before_each(function()
        env = sbz_env.load()
        player = env.add_player("alice")
    end)

    it("runs on_leave then on_enter when changing pages, and nothing for the same page", function()
        local calls = {}
        sbz_ui.register_page("pg_a", {
            build = function() end,
            on_enter = function(_, _, from)
                calls[#calls + 1] = "enter_a<-" .. from
            end,
            on_leave = function(_, ctx, to)
                calls[#calls + 1] = "leave_a->" .. to .. " (still on " .. ctx.page .. ")"
            end,
        })
        local ctx = sbz_ui.get_context(player)

        sbz_ui.change_page(player, ctx, "pg_a")
        sbz_ui.change_page(player, ctx, "pg_a")
        sbz_ui.change_page(player, ctx, "craft")

        assert.same({ "enter_a<-craft", "leave_a->craft (still on pg_a)" }, calls)
        assert.equal("craft", ctx.page)
    end)

    it("orders tab buttons by `order`, keeping registration order for ties", function()
        local function def(order)
            return { texture_name = "blank.png", tooltip = "t", order = order }
        end
        sbz_ui.register_button("btn_late", def(sbz_ui.button_order.default))
        sbz_ui.register_button("btn_first", def(1))
        sbz_ui.register_button("btn_tie_1", def(55))
        sbz_ui.register_button("btn_tie_2", def(55))

        local names = {}
        for _, button in ipairs(sbz_ui.buttons) do
            names[#names + 1] = button.name
        end

        assert.equal("btn_first", names[1])
        assert.equal("to_core", names[#names]) -- always last
        assert.is_true(table.indexof(names, "btn_tie_1") < table.indexof(names, "btn_tie_2"))
        assert.is_true(table.indexof(names, "btn_tie_2") < table.indexof(names, "btn_late"))
    end)

    pending("TODO: register_page rejects duplicates, non-function build, and unknown override targets")
    pending("TODO: register_button raises on the old `image` / `action` field names")
    pending("TODO: override_button with `order` moves the button")
    pending("TODO: changing to an unknown page falls back to the default with a warning")
    pending("TODO: condition = false hides a button, or greys it out when hide_disabled_buttons is off")
end)
