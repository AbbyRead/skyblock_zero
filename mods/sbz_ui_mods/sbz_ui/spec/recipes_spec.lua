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
        local seen = 0
        for _, def in ipairs(env.craft_defs) do
            if def.output == "zz:out" then
                seen = seen + 1
                assert.is_nil(def.canonical)
            end
        end
        assert.equal(2, seen)
    end)

    -- Registers a shapeless craft through sbz_ui directly: the engine mock drops extra fields
    -- such as `priority`, and so does the real engine.
    local function ui_craft(output, items, extra)
        local def = { type = "shapeless", output = output, items = items }
        for k, v in pairs(extra or {}) do
            def[k] = v
        end
        return sbz_ui.register_craft(def)
    end

    local function first_inputs(recipes)
        local out = {}
        for i, recipe in ipairs(recipes) do
            out[i] = recipe.items[1]
        end
        return out
    end

    describe("sorting", function()
        before_each(function()
            for name, weight in pairs { heavy = 9, mid = 5, light = 1 } do
                core.register_craftitem("zz:" .. name, { description = name, ui_sort_recipe = weight })
            end
            core.register_craftitem("zz:plain1", { description = "p1" })
            core.register_craftitem("zz:plain2", { description = "p2" })
        end)

        it("orders by priority, then ui_sort_recipe weight, then registration order", function()
            ui_craft("zz:out", { "zz:heavy" })
            ui_craft("zz:out", { "zz:light" })
            ui_craft("zz:out", { "zz:mid" }, { priority = 1 })
            ui_craft("zz:out", { "zz:plain2" })
            ui_craft("zz:out", { "zz:plain1" })
            env.initialize()

            -- priority first; then weights 0 (plain, in registration order), 1, 9
            assert.same(
                { "zz:mid", "zz:plain2", "zz:plain1", "zz:light", "zz:heavy" },
                first_inputs(sbz_ui.get_recipe_list("zz:out"))
            )
        end)

        it("lets canonical and priority beat any item weight", function()
            ui_craft("zz:out", { "zz:light" }, { priority = 5 })
            ui_craft("zz:out", { "zz:heavy" }, { canonical = true })
            ui_craft("zz:out", { "zz:plain1" }, { priority = 6 })
            env.initialize()

            assert.same({ "zz:heavy", "zz:plain1", "zz:light" }, first_inputs(sbz_ui.get_recipe_list("zz:out")))
        end)

        it("falls back to ui_sort_order when ui_sort_recipe is unset", function()
            core.register_craftitem("zz:ordered", { description = "o", ui_sort_order = -3 })
            ui_craft("zz:out", { "zz:plain1" })
            ui_craft("zz:out", { "zz:ordered" })
            env.initialize()

            assert.same({ "zz:ordered", "zz:plain1" }, first_inputs(sbz_ui.get_recipe_list("zz:out")))
        end)

        it("sorts the usage list by priority, then output weight, ignoring canonical", function()
            core.register_craftitem("zz:o_heavy", { description = "oh", ui_sort_recipe = 8 })
            core.register_craftitem("zz:o_light", { description = "ol", ui_sort_recipe = 2 })
            core.register_craftitem("zz:o_prio", { description = "op", ui_sort_recipe = 9 })
            ui_craft("zz:o_heavy", { "zz:a" })
            ui_craft("zz:o_light", { "zz:a" }, { canonical = true })
            ui_craft("zz:o_prio", { "zz:a" }, { priority = 1 })
            ui_craft("zz:out", { "zz:a" }) -- weight 0 output
            env.initialize()

            local outputs = {}
            for i, recipe in ipairs(sbz_ui.get_usage_list("zz:a")) do
                outputs[i] = recipe.output[1]:get_name()
            end
            assert.same({ "zz:o_prio", "zz:out", "zz:o_light", "zz:o_heavy" }, outputs)
        end)

        it("counts group ingredients as weight 0", function()
            core.register_craftitem("zz:grouped", { description = "g", groups = { zzgroup = 1 }, ui_sort_recipe = 4 })
            ui_craft("zz:out", { "zz:heavy" })
            ui_craft("zz:out", { "group:zzgroup" })
            env.initialize()

            assert.same({ "group:zzgroup", "zz:heavy" }, first_inputs(sbz_ui.get_recipe_list("zz:out")))
        end)
    end)

    describe("group ingredients", function()
        it("appear in the usage list of every matching item", function()
            core.register_craftitem("zz:g1", { description = "g1", groups = { zzg = 1, zzh = 1 } })
            core.register_craftitem("zz:g2", { description = "g2", groups = { zzg = 2 } })
            core.register_craftitem("zz:g3", { description = "g3", groups = { zzh = 1 } })
            core.register_craft { type = "shapeless", output = "zz:out", recipe = { "group:zzg,zzh" } }
            env.initialize()

            local recipe = sbz_ui.get_recipe_list("zz:out")[1]
            assert.equal(recipe, sbz_ui.get_usage_list("zz:g1")[1]) -- both groups
            assert.is_nil(sbz_ui.get_usage_list("zz:g2")) -- only one of two
            assert.is_nil(sbz_ui.get_usage_list("zz:g3"))
        end)

        it("lists a recipe once per item even when several ingredients match it", function()
            core.register_craftitem("zz:g1", { description = "g1", groups = { zzg = 1 } })
            core.register_craft { type = "shapeless", output = "zz:out", recipe = { "group:zzg", "zz:g1" } }
            env.initialize()

            assert.equal(1, #sbz_ui.get_usage_list("zz:g1"))
        end)

        it("drops recipes whose group matches no item", function()
            core.register_craft { type = "shapeless", output = "zz:out", recipe = { "group:nothing_has_this" } }
            env.initialize()

            assert.is_nil(sbz_ui.get_recipe_list("zz:out"))
        end)
    end)

    describe("unlistable ingredients", function()
        it("drops engine recipes with unknown or not_in_craft_guide ingredients", function()
            core.register_craftitem("zz:hidden", { description = "h", groups = { not_in_craft_guide = 1 } })
            core.register_craft { type = "shapeless", output = "zz:out", recipe = { "zz:a", "zz:unregistered" } }
            core.register_craft { type = "shapeless", output = "zz:b", recipe = { "zz:hidden" } }
            core.register_craft { type = "shapeless", output = "zz:c", recipe = { "zz:a" } }
            env.initialize()

            assert.is_nil(sbz_ui.get_recipe_list("zz:out"))
            assert.is_nil(sbz_ui.get_recipe_list("zz:b"))
            assert.is_nil(sbz_ui.get_usage_list("zz:hidden"))
            assert.is_not_nil(sbz_ui.get_recipe_list("zz:c"))
        end)

        it("keeps a hidden-ingredient recipe that was registered through sbz_ui", function()
            -- Only the engine import filters; sbz_ui.register_craft trusts the caller
            core.register_craftitem("zz:hidden", { description = "h", groups = { not_in_craft_guide = 1 } })
            ui_craft("zz:out", { "zz:hidden" })
            env.initialize()

            assert.equal(1, #sbz_ui.get_recipe_list("zz:out"))
        end)
    end)

    describe("digging recipes", function()
        local function types_for(output)
            local found = {}
            for _, recipe in ipairs(sbz_ui.get_recipe_list(output) or {}) do
                found[#found + 1] = recipe.type
            end
            return found
        end

        it("turns a string drop into a digging recipe", function()
            core.register_node("zz:rock", { description = "Rock", drop = "zz:a 2" })
            env.initialize()

            local recipe = sbz_ui.get_recipe_list("zz:a")[1]
            assert.equal("digging", recipe.type)
            assert.same({ "zz:rock" }, recipe.items)
            assert.equal(2, recipe.output[1]:get_count())
        end)

        it("ignores drops of the node itself and nodes with default drops", function()
            core.register_node("zz:self", { description = "Self", drop = "zz:self" })
            core.register_node("zz:plain", { description = "Plain" })
            env.initialize()

            assert.is_nil(sbz_ui.get_recipe_list("zz:self"))
            assert.is_nil(sbz_ui.get_usage_list("zz:plain"))
        end)

        it("separates guaranteed drops from rarity-based ones", function()
            core.register_node("zz:rock", {
                description = "Rock",
                drop = {
                    items = {
                        { items = { "zz:a" } }, -- no rarity field: only rarity == 1 counts as guaranteed
                        { items = { "zz:b" }, rarity = 1 },
                        { items = { "zz:b" }, rarity = 1 }, -- counts add up
                        { items = { "zz:c" }, rarity = 5 },
                        { items = { "zz:d", "zz:d" }, rarity = 1 }, -- multi-item entries are chance
                    },
                },
            })
            env.initialize()

            assert.same({ "digging_chance" }, types_for("zz:a"))
            assert.same({ "digging" }, types_for("zz:b"))
            assert.equal(2, sbz_ui.get_recipe_list("zz:b")[1].output[1]:get_count())
            assert.same({ "digging_chance" }, types_for("zz:c"))
            assert.same({ "digging_chance" }, types_for("zz:d"))
            assert.equal(2, sbz_ui.get_recipe_list("zz:d")[1].output[1]:get_count())
        end)

        it("stops at max_items and treats later entries as chance drops", function()
            core.register_node("zz:rock", {
                description = "Rock",
                drop = {
                    max_items = 1,
                    items = {
                        { items = { "zz:b" }, rarity = 1 },
                        { items = { "zz:c" }, rarity = 1 }, -- max_items exhausted
                    },
                },
            })
            env.initialize()

            assert.same({ "digging" }, types_for("zz:b"))
            assert.is_nil(sbz_ui.get_recipe_list("zz:c"))
        end)

        it("makes later entries chance drops once a rarity entry starts the list", function()
            core.register_node("zz:rock", {
                description = "Rock",
                drop = {
                    max_items = 2,
                    items = {
                        { items = { "zz:b" }, rarity = 3 },
                        { items = { "zz:c" }, rarity = 1 },
                    },
                },
            })
            env.initialize()

            assert.same({ "digging_chance" }, types_for("zz:b"))
            assert.same({ "digging_chance" }, types_for("zz:c"))
        end)

        it("indexes the digging recipe under the node's usage list", function()
            core.register_node("zz:rock", { description = "Rock", drop = "zz:a" })
            env.initialize()

            assert.equal("digging", sbz_ui.get_usage_list("zz:rock")[1].type)
        end)
    end)

    describe("mapgen recipes", function()
        it("lists where an ore can appear, one sorted recipe per ore", function()
            core.register_node("zz:stone", { description = "Stone" })
            core.register_node("zz:dirt", { description = "Dirt" })
            core.register_node("zz:ore", { description = "Ore" })
            core.registered_ores[1] = { ore = "zz:ore", wherein = "zz:stone" }
            core.registered_ores[2] = { ore = "zz:ore", wherein = { "zz:dirt", "zz:stone" } }
            env.initialize()

            local recipes = sbz_ui.get_recipe_list("zz:ore")
            assert.equal(1, #recipes)
            assert.equal("mapgen_ore", recipes[1].type)
            assert.same({ "zz:dirt", "zz:stone" }, recipes[1].items)
        end)

        it("lists simple decorations only, with their place_on nodes", function()
            core.register_node("zz:grass", { description = "Grass" })
            core.register_node("zz:flower", { description = "Flower" })
            core.register_node("zz:schem_node", { description = "Schem" })
            core.registered_decorations[1] = { deco_type = "simple", decoration = "zz:flower", place_on = "zz:grass" }
            core.registered_decorations[2] = { deco_type = "schematic", decoration = "zz:schem_node", place_on = "zz:grass" }
            env.initialize()

            local recipe = sbz_ui.get_recipe_list("zz:flower")[1]
            assert.equal("mapgen_deco", recipe.type)
            assert.same({ "zz:grass" }, recipe.items)
            assert.is_nil(sbz_ui.get_recipe_list("zz:schem_node"))
        end)

        it("accepts a list of decorations", function()
            core.register_node("zz:grass", { description = "Grass" })
            core.register_node("zz:f1", { description = "F1" })
            core.register_node("zz:f2", { description = "F2" })
            core.registered_decorations[1] = { deco_type = "simple", decoration = { "zz:f1", "zz:f2" }, place_on = { "zz:grass" } }
            env.initialize()

            assert.is_not_nil(sbz_ui.get_recipe_list("zz:f1"))
            assert.is_not_nil(sbz_ui.get_recipe_list("zz:f2"))
        end)
    end)

    describe("sbz_ui.register_craft", function()
        it("returns nil without an output", function()
            assert.is_nil(sbz_ui.register_craft { items = { "zz:a" } })
        end)

        it("normalizes outputs to ItemStacks and drops empty ones", function()
            local recipe = assert(sbz_ui.register_craft {
                type = "shapeless",
                items = { "zz:a" },
                output = { "zz:out 2", "", "zz:b" },
            })
            assert.equal(2, #recipe.output)
            assert.equal("zz:out", recipe.output[1]:get_name())
            assert.equal(2, recipe.output[1]:get_count())
        end)

        it("accepts a single ItemStack as output", function()
            local recipe = assert(sbz_ui.register_craft {
                type = "shapeless",
                items = { "zz:a" },
                output = ItemStack("zz:out 3"),
            })
            assert.equal(3, recipe.output[1]:get_count())
        end)

        it("rejects a malformed output or missing items", function()
            assert.has_error(function()
                sbz_ui.register_craft { type = "shapeless", items = { "zz:a" }, output = 42 }
            end)
            assert.has_error(function()
                sbz_ui.register_craft { type = "shapeless", output = "zz:out" }
            end)
        end)

        it("converts the engine's width-0 'normal' recipes to shapeless", function()
            local recipe = assert(sbz_ui.register_craft {
                type = "normal",
                width = 0,
                items = { "zz:a" },
                output = "zz:out",
            })
            assert.equal("shapeless", recipe.type)
            assert.equal(0, recipe.width)
        end)

        it("clears the engine-only method field", function()
            local recipe = assert(sbz_ui.register_craft {
                type = "shapeless",
                method = "normal",
                items = { "zz:a" },
                output = "zz:out",
            })
            assert.is_nil(recipe.method)
        end)

        it("files a multi-output recipe under every output", function()
            local recipe = assert(sbz_ui.register_craft {
                type = "shapeless",
                items = { "zz:a" },
                output = { "zz:out", "zz:b" },
            })
            assert.equal(recipe, sbz_ui.crafts_for.recipe["zz:out"][1])
            assert.equal(recipe, sbz_ui.crafts_for.recipe["zz:b"][1])
        end)

        it("files a recipe without outputs under the empty name", function()
            local recipe = assert(sbz_ui.register_craft { type = "fuel", items = { "zz:a" }, output = {} })
            assert.equal(recipe, sbz_ui.crafts_for.recipe[""][1])
        end)
    end)

    describe("craft types", function()
        it("fills in defaults and keeps extra fields", function()
            local def = sbz_ui.register_craft_type("zz_kiln", { description = "Kiln", custom = 7 })

            assert.equal(def, sbz_ui.registered_craft_types.zz_kiln)
            assert.equal(3, def.width)
            assert.equal(3, def.height)
            assert.equal("ui_craftguide_icon.png", def.icon)
            assert.is_false(def.uses_crafting_grid)
            assert.equal(7, def.custom)
        end)

        it("uses the name as description when none is given", function()
            assert.equal("zz_press", sbz_ui.register_craft_type("zz_press", {}).description)
        end)

        it("supports a custom display size and validates dynamic_display_size", function()
            local def = sbz_ui.register_craft_type("zz_big", { width = 5, height = 2 })
            assert.equal(5, def.width)
            assert.equal(2, def.height)
            assert.has_error(function()
                sbz_ui.register_craft_type("zz_bad", { dynamic_display_size = "nope" })
            end)
            assert.has_error(function()
                sbz_ui.register_craft_type("zz_bad2", { width = "wide" })
            end)
        end)

        it("registers crafting tools per type, before or after the type exists", function()
            sbz_ui.register_crafting_tool("zz_kiln", "zz:a")
            sbz_ui.register_craft_type("zz_kiln", {})
            sbz_ui.register_crafting_tool("zz_kiln", "zz:b")

            assert.same({ ["zz:a"] = true, ["zz:b"] = true }, sbz_ui.registered_crafting_tools.zz_kiln)
        end)

        it("rejects non-string tool arguments", function()
            assert.has_error(function()
                sbz_ui.register_crafting_tool("zz_kiln", 5)
            end)
            assert.has_error(function()
                sbz_ui.register_crafting_tool(nil, "zz:a")
            end)
        end)

        it("indexes items by the craft types that make them", function()
            ui_craft("zz:out", { "zz:a" }, { type = "zz_kiln" })
            env.initialize()

            assert.is_true(sbz_ui.items_by_craft_type.zz_kiln["zz:out"])
        end)
    end)

    describe("register_on_craft_registered", function()
        it("runs for every registered craft, once per output", function()
            local seen = {}
            sbz_ui.register_on_craft_registered(function(name, craft)
                seen[#seen + 1] = { name = name, craft = craft }
            end)
            local recipe = sbz_ui.register_craft { type = "shapeless", items = { "zz:a" }, output = { "zz:out", "zz:b" } }

            assert.equal(2, #seen)
            assert.equal("zz:out", seen[1].name)
            assert.equal("zz:b", seen[2].name)
            assert.equal(recipe, seen[1].craft)
        end)

        it("also fires for recipes the usage index purges later", function()
            local seen = 0
            sbz_ui.register_on_craft_registered(function()
                seen = seen + 1
            end)
            ui_craft("zz:out", { "group:nothing_has_this" })
            assert.equal(1, seen)

            env.initialize()
            assert.is_nil(sbz_ui.get_recipe_list("zz:out"))
            assert.equal(1, seen)
        end)

        it("does not see engine recipes that the import skips for an unlisted ingredient", function()
            local seen = {}
            sbz_ui.register_on_craft_registered(function(name)
                seen[name] = true
            end)
            core.register_craft { type = "shapeless", output = "zz:out", recipe = { "zz:a", "zz:unregistered" } }
            core.register_craft { type = "shapeless", output = "zz:c", recipe = { "zz:a" } }
            env.initialize()

            assert.is_nil(seen["zz:out"])
            assert.is_true(seen["zz:c"])
        end)

        it("rejects a non-function", function()
            assert.has_error(function()
                sbz_ui.register_on_craft_registered("nope")
            end)
        end)
    end)

    describe("sbz_ui.tag_canonical_craft", function()
        it("matches ingredient names regardless of arrangement", function()
            sbz_ui.tag_canonical_craft { output = "zz:out", recipe = { "zz:b", "zz:a" } }
            local recipe = sbz_ui.register_craft { type = "shapeless", items = { "zz:a", "zz:b" }, output = "zz:out" }

            assert.is_true(recipe.canonical)
        end)

        it("accepts a nested shaped layout and flattens it", function()
            sbz_ui.tag_canonical_craft { output = "zz:out", recipe = { { "zz:a", "" }, { "", "zz:b" } } }
            local recipe = sbz_ui.register_craft { type = "shapeless", items = { "zz:b", "zz:a" }, output = "zz:out" }

            assert.is_true(recipe.canonical)
        end)

        it("accepts items = instead of recipe =", function()
            sbz_ui.tag_canonical_craft { output = "zz:out", items = { "zz:a" } }

            assert.is_true(sbz_ui.register_craft({ type = "shapeless", items = { "zz:a" }, output = "zz:out" }).canonical)
        end)

        it("does not tag a different output, ingredient set or count", function()
            sbz_ui.tag_canonical_craft { output = "zz:out", recipe = { "zz:a" } }

            local other_output = sbz_ui.register_craft { type = "shapeless", items = { "zz:a" }, output = "zz:b" }
            local other_items = sbz_ui.register_craft { type = "shapeless", items = { "zz:c" }, output = "zz:out" }
            local other_count = sbz_ui.register_craft { type = "shapeless", items = { "zz:a" }, output = "zz:out 2" }
            assert.is_falsy(other_output.canonical)
            assert.is_falsy(other_items.canonical)
            assert.is_falsy(other_count.canonical)
        end)

        it("matches multi-output recipes whatever the order of the outputs", function()
            sbz_ui.tag_canonical_craft { output = { "zz:b", "zz:out" }, recipe = { "zz:a" } }
            local recipe = sbz_ui.register_craft { type = "shapeless", items = { "zz:a" }, output = { "zz:out", "zz:b" } }

            assert.is_true(recipe.canonical)
        end)

        it("ignores trailing counts on ingredient names", function()
            sbz_ui.tag_canonical_craft { output = "zz:out", recipe = { "zz:a 2" } }

            assert.is_true(sbz_ui.register_craft({ type = "shapeless", items = { "zz:a" }, output = "zz:out" }).canonical)
        end)

        it("is picked up by core.register_craft(canonical = true) without reaching the engine", function()
            core.register_craft { type = "shapeless", output = "zz:out", recipe = { "zz:a" }, canonical = true }
            env.initialize()

            assert.is_true(sbz_ui.get_recipe_list("zz:out")[1].canonical)
        end)
    end)

    describe("late registration", function()
        it("logs a warning once startup has built the index", function()
            env.initialize()
            sbz_ui.register_craft { type = "shapeless", items = { "zz:a" }, output = "zz:late" }

            assert.is_truthy(env.log_matches("warning", "registered too late"))
            assert.is_truthy(env.log_matches("warning", "zz:late"))
        end)

        it("stays quiet before startup", function()
            sbz_ui.register_craft { type = "shapeless", items = { "zz:a" }, output = "zz:early" }

            assert.is_nil(env.log_matches("warning", "registered too late"))
        end)
    end)

    describe("aliases", function()
        it("indexes a recipe registered under an alias by the real names", function()
            core.registered_aliases["zz:old_plank"] = "zz:plank"
            core.registered_aliases["zz:old_log"] = "zz:log"
            core.register_craft { type = "shapeless", output = "zz:old_plank", recipe = { "zz:old_log" } }
            env.initialize()

            assert.equal(1, #sbz_ui.get_recipe_list("zz:plank"))
            assert.equal(1, #sbz_ui.get_usage_list("zz:log"))
            assert.is_nil(sbz_ui.get_recipe_list("zz:old_plank"))
        end)

        it("does not duplicate a recipe for an item that has aliases", function()
            core.registered_aliases["zz:old_plank"] = "zz:plank"
            core.register_craft { type = "shapeless", output = "zz:plank", recipe = { "zz:log" } }
            env.initialize()

            assert.equal(1, #sbz_ui.get_recipe_list("zz:plank"))
        end)

        it("ignores aliases of items that are not listable", function()
            core.register_node("zz:secret", { description = "Secret", groups = { not_in_creative_inventory = 1 } })
            core.registered_aliases["zz:old_secret"] = "zz:secret"
            core.register_craft { type = "shapeless", output = "zz:old_secret", recipe = { "zz:log" } }
            env.initialize()

            assert.is_nil(sbz_ui.get_recipe_list("zz:old_secret"))
        end)
    end)
end)
