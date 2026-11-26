-- Self-checks for the engine mock: the other specs trust these behaviors.

describe("engine mock", function()
    before_each(function()
        sbz_env.load()
    end)

    describe("ItemStack", function()
        it("round-trips metadata through to_string", function()
            local stack = ItemStack("zz:a 3")
            stack:get_meta():set_string("note", 'say "hi"')
            stack:set_wear(7)

            local copy = ItemStack(stack:to_string())

            assert.equal("zz:a", copy:get_name())
            assert.equal(3, copy:get_count())
            assert.equal(7, copy:get_wear())
            assert.equal('say "hi"', copy:get_meta():get_string("note"))
        end)

        it("reads descriptions from meta, then the definition", function()
            core.register_craftitem("zz:a", { description = "Line one\nLine two" })
            local stack = ItemStack("zz:a")

            assert.equal("Line one\nLine two", stack:get_description())
            assert.equal("Line one", stack:get_short_description())

            stack:get_meta():set_string("description", "Custom")
            assert.equal("Custom", stack:get_description())
        end)
    end)

    describe("get_craft_result", function()
        before_each(function()
            for _, name in ipairs { "a", "b", "out" } do
                core.register_craftitem("zz:" .. name, { description = name, groups = { stuff = 1 } })
            end
        end)

        ---@param items string[] 3x3, "" for empty
        local function result(items)
            local stacks = {}
            for i = 1, 9 do
                stacks[i] = ItemStack(items[i] or "")
            end
            return core.get_craft_result { method = "normal", width = 3, items = stacks }
        end

        it("matches a shaped recipe wherever it sits in the grid", function()
            core.register_craft { output = "zz:out 2", recipe = { { "zz:a", "zz:b" } } }

            assert.equal("zz:out 2", (result { "zz:a", "zz:b" }).item:to_string())
            assert.equal("zz:out 2", (result { [5] = "zz:a", [6] = "zz:b" }).item:to_string())
            assert.is_true((result { "zz:b", "zz:a" }).item:is_empty())
        end)

        it("matches shapeless recipes and group ingredients", function()
            core.register_craft { type = "shapeless", output = "zz:out", recipe = { "group:stuff", "zz:b" } }

            assert.equal("zz:out", (result { [9] = "zz:b", [2] = "zz:a" }).item:to_string())
            assert.is_true((result { "zz:a" }).item:is_empty())
        end)

        it("returns the input with one of each item used up", function()
            core.register_craft { output = "zz:out", recipe = { { "zz:a" } } }
            local stacks = { ItemStack("zz:a 5") }
            for i = 2, 9 do
                stacks[i] = ItemStack("")
            end

            local _, rest = core.get_craft_result { method = "normal", width = 3, items = stacks }

            assert.equal("zz:a 4", rest.items[1]:to_string())
        end)
    end)

    describe("widget helper", function()
        local widgets = sbz_env.widgets

        it("finds widgets inside grids and past holes", function()
            local tree = flow.widgets.VBox {
                flow.widgets.Label { label = "Top" },
                nil,
                flow_extras.Grid {
                    w = 2,
                    h = 1,
                    children_by_index = function(i)
                        return flow.widgets.Button { label = "cell" .. i }
                    end,
                },
            }

            assert.equal("Button", widgets.first(tree, { label = "cell2" }).type)
            assert.is_true(widgets.has_label(tree, "Top"))
        end)
    end)
end)
