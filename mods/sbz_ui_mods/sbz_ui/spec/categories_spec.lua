-- Category assignment (API.md "Categories"). Precedence: ui_category, tags, ordered rules.

describe("categories", function()
    local env

    before_each(function()
        env = sbz_env.load()
    end)

    local function categories_of(name)
        local found = sbz_ui.find_categories(name)
        table.sort(found)
        return found
    end

    it("lets ui_category on the item definition beat the automatic rules", function()
        core.register_node("zz:gizmo", {
            description = "Gizmo",
            ui_category = "machines",
            groups = { sub_block = 1 }, -- would be Sub-blocks by rule
        })
        env.initialize()

        assert.same({ "machines" }, categories_of("zz:gizmo"))
        assert.equal("ui_category field", sbz_ui.explain_categories("zz:gizmo")[1].source)
    end)

    it("falls back to rules for untagged items", function()
        core.register_tool("zz:pick", { description = "Pick", tool_capabilities = {} })
        core.register_node("zz:block", { description = "Block" })
        core.register_craftitem("zz:part", { description = "Part" })
        env.initialize()

        assert.is_true(table.indexof(categories_of("zz:pick"), "tools") > 0)
        assert.is_true(table.indexof(categories_of("zz:block"), "nodes") > 0)
        assert.is_true(table.indexof(categories_of("zz:part"), "parts") > 0)
        assert.matches("^rule:", sbz_ui.explain_categories("zz:pick")[1].source)
    end)

    local function reasons_of(name)
        local out = {}
        for _, reason in ipairs(sbz_ui.explain_categories(name)) do
            out[reason.category] = reason.source
        end
        return out
    end

    describe("tagging", function()
        it("accepts a string or a list, in any call shape", function()
            core.register_craftitem("zz:a", { description = "A" })
            core.register_craftitem("zz:b", { description = "B" })
            core.register_craftitem("zz:c", { description = "C" })
            sbz_ui.tag_item("zz:a", "machines")
            sbz_ui.tag_items { ["zz:b"] = { "machines", "storage" } }
            sbz_ui.tag_category("storage", { "zz:c" })
            env.initialize()

            assert.same({ "machines" }, categories_of("zz:a"))
            assert.same({ "machines", "storage" }, categories_of("zz:b"))
            assert.same({ "storage" }, categories_of("zz:c"))
            assert.equal("tag", sbz_ui.explain_categories("zz:a")[1].source)
        end)

        it("is safe before the item exists and warns about items that never do", function()
            sbz_ui.tag_item("zz:late", "machines")
            sbz_ui.tag_item("zz:never", "machines")
            core.register_craftitem("zz:late", { description = "Late" })
            env.initialize()

            assert.same({ "machines" }, categories_of("zz:late"))
            assert.is_truthy(env.log_matches("warning", "Unregistered item found in item_tags: zz:never"))
            assert.is_nil(env.log_matches("warning", "item_tags: zz:late"))
        end)

        it("accumulates tags from several calls", function()
            core.register_craftitem("zz:a", { description = "A" })
            sbz_ui.tag_item("zz:a", "machines")
            sbz_ui.tag_item("zz:a", "storage")
            env.initialize()

            assert.same({ "machines", "storage" }, categories_of("zz:a"))
        end)

        it("takes a ui_category list from the definition", function()
            core.register_craftitem("zz:a", { description = "A", ui_category = { "machines", "weird" } })
            env.initialize()

            assert.same({ "machines", "weird" }, categories_of("zz:a"))
        end)

        it("lets ui_category beat a tag", function()
            core.register_craftitem("zz:a", { description = "A", ui_category = "storage" })
            sbz_ui.tag_item("zz:a", "machines")
            env.initialize()

            assert.same({ "storage" }, categories_of("zz:a"))
        end)

        it("ignores an unknown category with a warning and keeps the others", function()
            core.register_craftitem("zz:a", { description = "A", ui_category = { "machines", "no_such_category" } })
            env.initialize()

            assert.same({ "machines" }, categories_of("zz:a"))
            assert.is_truthy(env.log_matches("warning", "unknown category \"no_such_category\""))
        end)

        it("treats an empty ui_category list as untagged", function()
            core.register_craftitem("zz:a", { description = "A", ui_category = {} })
            env.initialize()

            assert.is_true(table.indexof(categories_of("zz:a"), "parts") > 0)
        end)
    end)

    describe("derived categories", function()
        it("keeps reciped, creative_only and chemicals whatever the tag says", function()
            core.register_craftitem("zz:ing", { description = "Ing" })
            core.register_craftitem("zz:tagged", { description = "Tagged (Fe)", ui_category = "machines", groups = { creative = 1 } })
            core.register_craft { type = "shapeless", output = "zz:tagged", recipe = { "zz:ing" } }
            env.initialize()

            local cats = categories_of("zz:tagged")
            assert.is_true(table.indexof(cats, "machines") > 0)
            assert.is_true(table.indexof(cats, "reciped") > 0)
            assert.is_true(table.indexof(cats, "creative_only") > 0)
            assert.is_nil(reasons_of("zz:tagged").parts) -- the tag replaced the rules
        end)

        it("adds chemicals for an item tagged elements or compounds", function()
            core.register_craftitem("zz:fe", { description = "Iron", ui_category = "elements" })
            core.register_craftitem("zz:salt", { description = "Salt", ui_category = "compounds" })
            env.initialize()

            assert.is_true(table.indexof(categories_of("zz:fe"), "chemicals") > 0)
            assert.is_true(table.indexof(categories_of("zz:salt"), "chemicals") > 0)
        end)

        it("does not count world-sourced recipes as reciped", function()
            core.register_node("zz:rock", { description = "Rock", drop = "zz:drop" })
            core.register_craftitem("zz:drop", { description = "Drop" })
            env.initialize()

            assert.is_nil(reasons_of("zz:drop").reciped) -- only a digging recipe
            assert.is_not_nil(sbz_ui.get_recipe_list("zz:drop"))
        end)

        it("counts crafting-style recipes as reciped", function()
            core.register_craftitem("zz:ing", { description = "Ing" })
            core.register_craftitem("zz:out", { description = "Out" })
            core.register_craft { type = "shapeless", output = "zz:out", recipe = { "zz:ing" } }
            env.initialize()

            assert.is_truthy(reasons_of("zz:out").reciped)
            assert.is_nil(reasons_of("zz:ing").reciped)
        end)

        it("flags creative groups, admin armor and creative names as creative_only", function()
            core.register_craftitem("zz:grp", { description = "G", groups = { creative = 1 } })
            core.register_craftitem("sbz_armor:admin_helm", { description = "H" })
            core.register_craftitem("zz:creative_thing", { description = "T" })
            core.register_craftitem("zz:normal", { description = "N" })
            env.initialize()

            assert.is_truthy(reasons_of("zz:grp").creative_only)
            assert.is_truthy(reasons_of("sbz_armor:admin_helm").creative_only)
            assert.is_truthy(reasons_of("zz:creative_thing").creative_only)
            assert.is_nil(reasons_of("zz:normal").creative_only)
        end)

        it("does not count creative_only or reciped alone as a real category", function()
            core.register_craftitem("zz:ing", { description = "Ing" })
            core.register_craftitem("zz:out", { description = "Out", ui_category = "reciped" })
            env.initialize()

            assert.is_truthy(reasons_of("zz:out").uncategorized)
        end)
    end)

    describe("chemical formulas", function()
        local function chem(name, description, extra)
            local def = { description = description, groups = { chem_element = 1 } }
            for k, v in pairs(extra or {}) do
                def[k] = v
            end
            core.register_craftitem(name, def)
        end

        it("puts one element symbol in Elements and Chemicals", function()
            chem("zz:fe", "Iron Ingot (Fe)")
            env.initialize()

            local cats = categories_of("zz:fe")
            assert.is_true(table.indexof(cats, "elements") > 0)
            assert.is_true(table.indexof(cats, "chemicals") > 0)
            assert.is_nil(reasons_of("zz:fe").compounds)
            assert.equal("rule: chemical formula in description", reasons_of("zz:fe").elements)
        end)

        it("puts several distinct symbols in Compounds and Chemicals", function()
            chem("zz:salt", "Salt (NaCl)")
            env.initialize()

            local cats = categories_of("zz:salt")
            assert.is_true(table.indexof(cats, "compounds") > 0)
            assert.is_true(table.indexof(cats, "chemicals") > 0)
            assert.is_nil(reasons_of("zz:salt").elements)
        end)

        it("counts distinct symbols, not repeats, and ignores digits", function()
            chem("zz:o2", "Oxygen (O2)")
            chem("zz:ozone", "Ozone (O3)")
            chem("zz:water", "Water (H2O)")
            env.initialize()

            assert.is_truthy(reasons_of("zz:o2").elements)
            assert.is_truthy(reasons_of("zz:ozone").elements)
            assert.is_truthy(reasons_of("zz:water").compounds)
        end)

        it("reads only a trailing formula on the first description line, through escapes", function()
            chem("zz:colored", "\27(c@#ff0000)Iron (Fe)\27(c@#ffffff)")
            chem("zz:multi", "Sodium (Na)\nNote (HCl) here")
            chem("zz:notformula", "Thing (lowercase)")
            chem("zz:mid", "Mixed (Fe) powder")
            env.initialize()

            assert.is_truthy(reasons_of("zz:colored").elements)
            assert.is_truthy(reasons_of("zz:multi").elements) -- first line only
            assert.is_nil(reasons_of("zz:notformula").elements)
            assert.is_nil(reasons_of("zz:notformula").compounds)
            assert.is_nil(reasons_of("zz:mid").elements) -- formula must end the line
        end)

        it("ignores UTF-8 subscript digits in formulas", function()
            chem("zz:water", "Water (H\226\130\130O)")
            env.initialize()

            assert.is_truthy(reasons_of("zz:water").compounds)
        end)

        -- The group guards against descriptions that merely end in a parenthesized capital,
        -- such as "Thing (A)"; API.md documents the requirement.
        it("ignores a formula on items outside the chem_element group", function()
            core.register_craftitem("zz:fe", { description = "Iron Ingot (Fe)" })
            core.register_craftitem("zz:salt", { description = "Salt (NaCl)" })
            core.register_craftitem("zz:thing", { description = "Thing (A)" })
            env.initialize()

            for _, name in ipairs { "zz:fe", "zz:salt", "zz:thing" } do
                assert.is_nil(reasons_of(name).elements, name)
                assert.is_nil(reasons_of(name).compounds, name)
            end
        end)

        it("lets sub-blocks and drawer upgrades win over a formula", function()
            chem("zz:stair", "Iron Stair (Fe)", { groups = { chem_element = 1, sub_block = 1 } })
            env.initialize()

            assert.same("rule: sub_block group", reasons_of("zz:stair").sub_blocks)
            assert.is_nil(reasons_of("zz:stair").elements)
        end)
    end)

    describe("automatic rules", function()
        it("makes edible plants Consumables and Flora", function()
            core.register_node("zz:berry", { description = "Berry", groups = { eat = 1, plant = 1 } })
            core.register_node("zz:bread", { description = "Bread", groups = { eat = 1 } })
            env.initialize()

            assert.same({ "consumables", "flora" }, categories_of("zz:berry"))
            assert.same({ "consumables" }, categories_of("zz:bread"))
        end)

        it("makes craftitems with on_use and no tool_capabilities Consumables", function()
            core.register_craftitem("zz:potion", { description = "Potion", on_use = function() end })
            core.register_craftitem("zz:wand", {
                description = "Wand",
                on_use = function() end,
                tool_capabilities = {},
            })
            env.initialize()

            assert.is_true(table.indexof(categories_of("zz:potion"), "consumables") > 0)
            assert.is_nil(reasons_of("zz:potion").tools)
            assert.is_true(table.indexof(categories_of("zz:wand"), "tools") > 0)
            assert.is_nil(reasons_of("zz:wand").consumables)
        end)

        it("puts non-plant tools with tool_capabilities in Tools, even craftitems", function()
            core.register_craftitem("zz:rod", { description = "Rod", tool_capabilities = {} })
            env.initialize()

            assert.is_true(table.indexof(categories_of("zz:rod"), "tools") > 0)
        end)

        it("puts plain plants in Flora and storage groups or names in Storage", function()
            core.register_node("zz:fern", { description = "Fern", groups = { plant = 1 } })
            core.register_node("zz:drawer", { description = "Drawer", groups = { drawer = 1 } })
            core.register_node("zz:big_storinator_x", { description = "Big" })
            env.initialize()

            assert.same({ "flora" }, categories_of("zz:fern"))
            assert.same({ "storage" }, categories_of("zz:drawer"))
            assert.same({ "storage" }, categories_of("zz:big_storinator_x"))
        end)

        it("puts machine groups on nodes only", function()
            core.register_node("zz:gen", { description = "Gen", groups = { sbz_generator = 1 } })
            core.register_craftitem("zz:chip", { description = "Chip", groups = { sbz_generator = 1 } })
            env.initialize()

            assert.same({ "machines" }, categories_of("zz:gen"))
            assert.same({ "parts" }, categories_of("zz:chip"))
        end)

        it("puts drawer upgrades in Upgrades", function()
            core.register_craftitem("zz:up", { description = "Up", groups = { drawer_upgrade = 1 } })
            env.initialize()

            assert.same({ "upgrades" }, categories_of("zz:up"))
        end)

        it("puts armor and registered equipment in Wearables", function()
            core.register_tool("zz:helm", { description = "Helm", armor_type = "head" })
            core.register_tool("zz:bag", { description = "Bag" })
            sbz_ui.register_equipment("zz:bag", { kind = "storage", capacity = 4 })
            env.initialize()

            assert.same({ "wearables" }, categories_of("zz:helm"))
            assert.same({ "wearables" }, categories_of("zz:bag"))
        end)

        it("takes the first matching rule only", function()
            core.register_tool("zz:helm", { description = "Helm", armor_type = "head", groups = { plant = 1 } })
            env.initialize()

            assert.same({ "wearables" }, categories_of("zz:helm"))
        end)

        it("treats unlisted placeholder items as hidden", function()
            env.initialize()

            assert.same({}, sbz_ui.explain_categories("air"))
        end)
    end)

    describe("tubes and cables", function()
        it("puts unpowered tubes in Tubes only", function()
            core.register_node("zz:tube", { description = "Tube", groups = { tube = 1 } })
            env.initialize()

            assert.same({ "tubes" }, categories_of("zz:tube"))
        end)

        it("puts powered tubes and pipes in both Tubes and Cables", function()
            core.register_node("zz:ptube", { description = "PTube", groups = { instatube = 1, pipe_conducts = 1 } })
            core.register_node("zz:pipe", { description = "Pipe", groups = { sbz_fluid_conducts = 1, pipe_conducts = 1 } })
            env.initialize()

            assert.same({ "cables", "tubes" }, categories_of("zz:ptube"))
            assert.same({ "cables", "tubes" }, categories_of("zz:pipe"))
        end)

        it("puts bare cables in Cables, but not machines that conduct", function()
            core.register_node("zz:cable", { description = "Cable", groups = { pipe_conducts = 1 } })
            core.register_node("zz:machine", { description = "Machine", groups = { pipe_conducts = 1, sbz_machine = 1 } })
            core.register_node("zz:luacs", { description = "Luacs", groups = { pipe_conducts = 1, ui_luacs = 1 } })
            env.initialize()

            assert.same({ "cables" }, categories_of("zz:cable"))
            assert.same({ "machines" }, categories_of("zz:machine"))
            assert.same({ "machines" }, categories_of("zz:luacs"))
        end)

        it("only applies to nodes", function()
            core.register_craftitem("zz:tubepart", { description = "Part", groups = { tube = 1 } })
            env.initialize()

            assert.same({ "parts" }, categories_of("zz:tubepart"))
        end)
    end)

    describe("Weird", function()
        it("is never derived, even for items with a strange group", function()
            core.register_node("zz:odd", { description = "Odd", groups = { strange = 1 } })
            core.register_node("zz:norecipe", { description = "No recipe" })
            env.initialize()

            assert.is_nil(reasons_of("zz:odd").weird)
            assert.is_nil(reasons_of("zz:norecipe").weird)
            assert.is_nil(sbz_ui.registered_category_items.weird["zz:odd"])
            assert.is_nil(sbz_ui.registered_category_items.weird["zz:norecipe"])
        end)

        it("is applied from ui_category or tags", function()
            core.register_node("zz:a", { description = "A", ui_category = "weird" })
            core.register_node("zz:b", { description = "B" })
            sbz_ui.tag_item("zz:b", "weird")
            env.initialize()

            assert.same({ "weird" }, categories_of("zz:a"))
            assert.same({ "weird" }, categories_of("zz:b"))
        end)

        it("logs untagged candidates (strange group or no recipe) as an audit aid", function()
            core.register_node("zz:odd", { description = "Odd", groups = { strange = 1 } })
            core.register_node("zz:norecipe", { description = "No recipe" })
            core.register_node("zz:tagged", { description = "Tagged", ui_category = "weird" })
            env.initialize()

            local line = env.log_matches("action", "may be Weird")
            assert.is_truthy(line)
            assert.matches("zz:odd", line)
            assert.matches("zz:norecipe", line)
            assert.is_nil(line:find("zz:tagged", 1, true))
        end)

        it("does not flag items that have recipes, creative items or no-recipe-ok categories", function()
            core.register_node("zz:ing", { description = "Ing" })
            core.register_node("zz:made", { description = "Made" })
            core.register_craft { type = "shapeless", output = "zz:made", recipe = { "zz:ing" } }
            core.register_node("zz:fern", { description = "Fern", groups = { plant = 1 } })
            core.register_node("zz:cre", { description = "Cre", groups = { creative = 1 } })
            env.initialize()

            local line = env.log_matches("action", "may be Weird") or ""
            assert.is_nil(line:find("zz:made", 1, true))
            assert.is_nil(line:find("zz:fern", 1, true))
            assert.is_nil(line:find("zz:cre", 1, true))
        end)
    end)

    describe("Uncategorized", function()
        it("collects items nothing placed and logs a warning naming them", function()
            -- A tag naming an unknown category places nothing, so the item is a leftover
            core.register_node("zz:nothing", { description = "Nothing", ui_category = "no_such_category" })
            env.initialize()

            assert.is_truthy(reasons_of("zz:nothing").uncategorized)
            local line = env.log_matches("warning", "have no category")
            assert.is_truthy(line)
            assert.matches("zz:nothing", line)
        end)

        it("stays quiet when every item is placed", function()
            core.register_node("zz:fine", { description = "Fine" })
            env.initialize()

            assert.is_nil(env.log_matches("warning", "have no category"))
        end)

        it("shows its button only while it has items", function()
            local player = env.add_player("alice")
            core.register_node("zz:fine", { description = "Fine" })
            env.initialize()
            local function names()
                local out = {}
                for _, entry in ipairs(sbz_ui.get_visible_categories(player)) do
                    out[entry.name] = true
                end
                return out
            end
            assert.is_nil(names().uncategorized)

            sbz_ui.add_category_item("uncategorized", "zz:fine")
            assert.is_true(names().uncategorized)
        end)
    end)

    describe("category registry", function()
        it("sorts by index, then by name, with the default index 100", function()
            sbz_ui.register_category("zz_b", { index = 5 })
            sbz_ui.register_category("zz_a", { index = 5 })
            sbz_ui.register_category("zz_noindex2", {})
            sbz_ui.register_category("zz_noindex1", {})

            local order = {}
            for _, entry in ipairs(sbz_ui.category_list) do
                if entry.name:find("^zz_") then order[#order + 1] = entry.name end
            end
            assert.same({ "zz_a", "zz_b", "zz_noindex1", "zz_noindex2" }, order)
            assert.equal(100, sbz_ui.category_list[#sbz_ui.category_list].index)
        end)

        it("defaults label to the name and description to empty", function()
            sbz_ui.register_category("zz_plain", {})

            for _, entry in ipairs(sbz_ui.category_list) do
                if entry.name == "zz_plain" then
                    assert.equal("zz_plain", entry.label)
                    assert.equal("", entry.description)
                    return
                end
            end
            error("category missing from category_list")
        end)

        it("keeps the existing fields when re-registering with fewer", function()
            sbz_ui.register_category("zz_c", { label = "Old", symbol = "zz:sym" })
            sbz_ui.register_category("zz_c", { description = "New" })

            assert.equal("Old", sbz_ui.registered_categories.zz_c.label)
            assert.equal("zz:sym", sbz_ui.registered_categories.zz_c.symbol)
            assert.equal("New", sbz_ui.registered_categories.zz_c.description)
        end)

        it("supports the setters and keeps the list sorted", function()
            sbz_ui.register_category("zz_d", { index = 500 })
            sbz_ui.set_category_index("zz_d", -1)
            sbz_ui.set_category_label("zz_d", "Dee")
            sbz_ui.set_category_symbol("zz_d", "zz:dsym")
            sbz_ui.set_category_description("zz_d", "Dee desc")

            local first = sbz_ui.category_list[1]
            assert.equal("zz_d", first.name)
            assert.equal("Dee", first.label)
            assert.equal("zz:dsym", first.symbol)
            assert.equal("Dee desc", first.description)
        end)

        it("creates a category on first use of a setter", function()
            sbz_ui.set_category_label("zz_fresh", "Fresh")

            assert.equal("unknown_item.png", sbz_ui.registered_categories.zz_fresh.symbol)
        end)

        it("removes a category and its items", function()
            sbz_ui.register_category("zz_gone", { items = { "zz:a" } })
            sbz_ui.remove_category("zz_gone")

            assert.is_nil(sbz_ui.registered_categories.zz_gone)
            assert.is_nil(sbz_ui.registered_category_items.zz_gone)
            for _, entry in ipairs(sbz_ui.category_list) do
                assert.not_equal("zz_gone", entry.name)
            end
        end)

        it("treats a failing condition as hidden", function()
            local player = env.add_player("alice")
            sbz_ui.register_category("zz_boom", {
                condition = function()
                    error("boom")
                end,
            })
            sbz_ui.register_category("zz_never", {
                condition = function()
                    return false
                end,
            })
            sbz_ui.register_category("zz_always", { condition = function()
                return true
            end })

            assert.is_false(sbz_ui.is_category_visible("zz_boom", player))
            assert.is_false(sbz_ui.is_category_visible("zz_never", player))
            assert.is_true(sbz_ui.is_category_visible("zz_always", player))
            assert.is_false(sbz_ui.is_category_visible("zz_unregistered", player))
        end)
    end)

    describe("visibility per player", function()
        it("hides creative-only categories from survival players", function()
            local survival = env.add_player("sam")
            local creative = env.add_player("cora", { creative = true })

            local function visible(player, name)
                for _, entry in ipairs(sbz_ui.get_visible_categories(player)) do
                    if entry.name == name then return true end
                end
                return false
            end
            assert.is_false(visible(survival, "creative_only"))
            assert.is_false(visible(survival, "all"))
            assert.is_true(visible(creative, "creative_only"))
            assert.is_true(visible(creative, "all"))
            assert.is_true(visible(survival, "most"))
        end)

        it("filters get_visible_categories by a registered condition", function()
            local alice = env.add_player("alice")
            local bob = env.add_player("bob")
            sbz_ui.register_category("zz_vip", {
                condition = function(player)
                    return player:get_player_name() == "alice"
                end,
            })

            local function has(player)
                for _, entry in ipairs(sbz_ui.get_visible_categories(player)) do
                    if entry.name == "zz_vip" then return true end
                end
                return false
            end
            assert.is_true(has(alice))
            assert.is_false(has(bob))
        end)
    end)

    describe("add_category_item", function()
        it("acts as a tag before categorization", function()
            core.register_craftitem("zz:a", { description = "A" })
            sbz_ui.add_category_item("machines", "zz:a")
            assert.same({}, sbz_ui.find_categories("zz:a")) -- not placed yet
            env.initialize()

            assert.same({ "machines" }, categories_of("zz:a"))
            assert.equal("tag", sbz_ui.explain_categories("zz:a")[1].source)
        end)

        it("adds directly after categorization and keeps the sorted list current", function()
            core.register_craftitem("zz:a", { description = "A" })
            core.register_craftitem("zz:b", { description = "B" })
            env.initialize()
            sbz_ui.add_category_items("zz_late", { "zz:b", "zz:a" })

            assert.is_true(table.indexof(sbz_ui.find_categories("zz:a"), "zz_late") > 0)
            assert.same({ "zz:a", "zz:b" }, sbz_ui.category_items_sorted.zz_late)
        end)

        it("warns about and skips non-string items", function()
            sbz_ui.add_category_items("machines", { 42, {} })

            assert.is_truthy(env.log_matches("warning", "Cannot register category item"))
        end)

        it("removes items again", function()
            core.register_craftitem("zz:a", { description = "A" })
            env.initialize()
            sbz_ui.add_category_item("zz_late", "zz:a")
            sbz_ui.remove_category_item("zz_late", "zz:a")

            assert.equal(-1, table.indexof(sbz_ui.find_categories("zz:a"), "zz_late"))
            assert.same({}, sbz_ui.category_items_sorted.zz_late)
            assert.has_no.errors(function()
                sbz_ui.remove_category_item("zz_nonexistent", "zz:a")
            end)
        end)

        it("registers items passed to register_category", function()
            core.register_craftitem("zz:a", { description = "A" })
            sbz_ui.register_category("zz_pre", { items = { "zz:a" } })
            env.initialize()

            assert.is_true(table.indexof(categories_of("zz:a"), "zz_pre") > 0)
        end)

        it("find_category returns one of the categories or nil", function()
            core.register_craftitem("zz:a", { description = "A" })
            env.initialize()

            assert.is_string(sbz_ui.find_category("zz:a"))
            assert.is_nil(sbz_ui.find_category("zz:unknown"))
        end)
    end)

    describe("/uicat", function()
        local function run(name, param)
            return core.registered_chatcommands.uicat.func(name, param)
        end

        it("lists each category and why", function()
            core.register_craftitem("zz:a", { description = "A", ui_category = "machines" })
            env.initialize()
            local ok, text = run("alice", "zz:a")

            assert.is_true(ok)
            assert.matches("zz:a:", text)
            assert.matches("machines <%- ui_category field", text)
        end)

        it("defaults to the wielded item", function()
            core.register_craftitem("zz:a", { description = "A", ui_category = "machines" })
            local player = env.add_player("alice")
            player:set_wielded_item("zz:a")
            env.initialize()
            local ok, text = run("alice", "")

            assert.is_true(ok)
            assert.matches("zz:a:", text)
        end)

        it("rejects unknown items and an empty hand", function()
            env.initialize()
            env.add_player("alice")

            local ok1, text1 = run("alice", "zz:missing")
            assert.is_false(ok1)
            assert.matches("zz:missing", text1)
            local ok2 = run("alice", "")
            assert.is_false(ok2)
        end)

        it("says so for hidden items that are registered but uncategorized", function()
            core.register_node("zz:hidden", { description = "Hidden", groups = { not_in_creative_inventory = 1 } })
            env.initialize()
            local ok, text = run("alice", "zz:hidden")

            assert.is_true(ok)
            assert.matches("not categorized", text)
        end)
    end)
end)
