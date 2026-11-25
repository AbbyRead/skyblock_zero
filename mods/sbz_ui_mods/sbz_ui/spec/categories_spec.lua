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

    pending("TODO: sbz_ui.tag_item / tag_items / tag_category, including before the item exists")
    pending("TODO: a tag replaces the rules, but reciped / creative_only / chemicals stay derived")
    pending("TODO: formula in description: one element symbol = Elements, several = Compounds (and Chemicals)")
    pending("TODO: edible plants are Consumables and Flora; craftitems with on_use and no tool_capabilities are Consumables")
    pending("TODO: powered tubes land in both Tubes and Cables")
    pending("TODO: Weird is never derived, only tagged")
    pending("TODO: items no tag or rule places go to Uncategorized and log a warning")
    pending("TODO: register_category condition hides the button per player (get_visible_categories)")
    pending("TODO: add_category_item before categorization acts as a tag, after it adds directly")
    pending("TODO: /uicat lists each category and why")
end)
