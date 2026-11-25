-- Recipe index behind the crafting guide (API.md "Crafts" and "Sorting").

describe("recipe index", function()
    local env

    before_each(function()
        env = sbz_env.load()
        for _, name in ipairs { "log", "plank", "stick", "out", "a", "b", "c" } do
            core.register_craftitem("zz:" .. name, { description = "Zz " .. name })
        end
    end)

    it("imports engine crafts into recipe and usage lists", function()
        core.register_craft { output = "zz:plank 4", recipe = { { "zz:log" } } }
        env.initialize()

        local recipes = sbz_ui.get_recipe_list("zz:plank")
        assert.equal(1, #recipes)
        assert.equal("zz:plank", recipes[1].output[1]:get_name())
        assert.equal(4, recipes[1].output[1]:get_count())

        local usages = sbz_ui.get_usage_list("zz:log")
        assert.equal(1, #usages)
        assert.equal(recipes[1], usages[1])

        assert.is_nil(sbz_ui.get_recipe_list("zz:log")) -- nil, never an empty list
        assert.is_true(table.indexof(sbz_ui.get_registered_outputs(), "zz:plank") > 0)
    end)

    it("sorts canonical recipes first and strips the field before the engine sees it", function()
        core.register_craft { type = "shapeless", output = "zz:out", recipe = { "zz:a", "zz:b" } }
        core.register_craft { type = "shapeless", output = "zz:out", recipe = { "zz:c" }, canonical = true }
        env.initialize()

        local recipes = sbz_ui.get_recipe_list("zz:out")
        assert.equal(2, #recipes)
        assert.is_true(recipes[1].canonical)
        assert.same({ "zz:c" }, recipes[1].items)
        assert.is_nil(env.engine_crafts[2].canonical)
    end)

    pending("TODO: recipe priority beats ui_sort_recipe weight, which beats registration order")
    pending("TODO: usage list is sorted by priority, then output weight; canonical is ignored there")
    pending("TODO: group: ingredients appear in the usage list of every matching item")
    pending("TODO: recipes with unknown or not_in_craft_guide ingredients are dropped")
    pending("TODO: digging / digging_chance recipes come from node `drop` (guaranteed vs rarity)")
    pending("TODO: mapgen_ore / mapgen_deco recipes list where a feature can appear")
    pending("TODO: sbz_ui.register_craft and register_craft_type (custom display size, crafting tools)")
    pending("TODO: register_on_craft_registered runs per craft, before ingredient checks")
    pending("TODO: sbz_ui.tag_canonical_craft ignores ingredient arrangement")
    pending("TODO: registering a craft after startup logs 'registered too late'")
    pending("TODO: aliases of a listable item import that alias's engine recipes too")
end)
