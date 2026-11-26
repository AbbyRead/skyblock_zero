-- Item names and listability read from definitions (shared/item_info.lua).

describe("item info", function()
    before_each(function()
        sbz_env.load()
    end)

    describe("has_description", function()
        it("is false without a definition", function()
            assert.is_false(sbz_ui.has_description(nil))
        end)

        it("uses the first line of the description", function()
            assert.is_true(sbz_ui.has_description { description = "Name\nExtra info" })
            assert.is_false(sbz_ui.has_description { description = "\nOnly info" })
        end)

        it("prefers the short description", function()
            assert.is_true(sbz_ui.has_description { description = "", short_description = "Short" })
            assert.is_false(sbz_ui.has_description { description = "Long name", short_description = "" })
        end)

        it("counts whitespace and escapes alone as empty", function()
            assert.is_false(sbz_ui.has_description { description = "   " })
            assert.is_false(sbz_ui.has_description { description = "\27(c@#ff0000)\27(c@#ffffff)" })
            assert.is_false(sbz_ui.has_description {})
        end)
    end)

    describe("get_item_description", function()
        it("returns the name of an unregistered item", function()
            assert.equal("zz:missing", sbz_ui.get_item_description("zz:missing"))
        end)

        it("returns the whole description of a named item", function()
            core.register_node("zz:named", { description = "Named\nInfo line" })

            assert.equal("Named\nInfo line", sbz_ui.get_item_description("zz:named"))
        end)

        it("shows the item id in place of an empty name, and keeps the info lines", function()
            core.register_node("zz:legacy", { description = "" })
            core.register_node("zz:info", { description = "\nPowered by magic" })

            assert.equal("zz:legacy", sbz_ui.get_item_description("zz:legacy"))
            assert.equal("zz:info\nPowered by magic", sbz_ui.get_item_description("zz:info"))
        end)

        it("drops info lines that are empty too", function()
            core.register_node("zz:blank", { description = "\n  " })

            assert.equal("zz:blank", sbz_ui.get_item_description("zz:blank"))
        end)
    end)

    describe("is_itemdef_listable", function()
        it("lists a described item", function()
            assert.is_true(sbz_ui.is_itemdef_listable { description = "A", groups = {} })
        end)

        it("hides not_in_creative_inventory items, unless the group is 0", function()
            assert.is_false(sbz_ui.is_itemdef_listable { description = "A", groups = { not_in_creative_inventory = 1 } })
            assert.is_true(sbz_ui.is_itemdef_listable { description = "A", groups = { not_in_creative_inventory = 0 } })
        end)

        it("hides items without a name", function()
            assert.is_false(sbz_ui.is_itemdef_listable { description = "", groups = {} })
        end)
    end)

    describe("has_group", function()
        it("is true for a non-zero rating only", function()
            assert.is_true(sbz_ui.has_group({ wood = 1 }, "wood"))
            assert.is_false(sbz_ui.has_group({ wood = 0 }, "wood"))
            assert.is_false(sbz_ui.has_group({}, "wood"))
            assert.is_false(sbz_ui.has_group(nil, "wood"))
        end)
    end)
end)
