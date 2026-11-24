local S = core.get_translator("sbz_ui")

-- Order (which is also the button order), names and meanings follow the categorization rubric. Membership is decided by item tags
-- and rules (categories/rules.lua), except "most" and "all", which inventory/item_filter.lua builds.
-- `condition` decides per player whether the category button is shown at all.

local defs = {
    {
        name = "most",
        symbol = "sbz_resources:core_dust",
        label = S("Almost Everything"),
        description = S("Everything Except Hidden Items"),
    },
    {
        name = "reciped",
        symbol = "sbz_power:manual_crafter",
        label = S("Reciped"),
        description = S("Items Derived From Other Items"),
    },

    {
        name = "tools",
        symbol = "sbz_abyss:conf_wand",
        label = S("Tools"),
        description = S("Wieldable Non-Consumables"),
    },
    {
        name = "consumables",
        symbol = "sbz_bio:screen_inverter_potion",
        label = S("Consumables"),
        description = S("One-Time Use Items"),
    },
    {
        name = "wearables",
        symbol = "sbz_armor:matter_helmet",
        label = S("Wearables"),
        description = S("Armor and Other Worn Gear"),
    },
    {
        name = "nodes",
        symbol = "sbz_resources:stone",
        label = S("Nodes"),
        description = S("Placeable Items"),
    },
    {
        name = "machines",
        symbol = "sbz_chem:crusher_off",
        label = S("Machines"),
        description = S("Machines, Including Generators and Batteries"),
    },
    {
        name = "storage",
        symbol = "sbz_resources:storinator",
        label = S("Storage"),
        description = S("Storage-Only Nodes and Items"),
    },
    {
        name = "parts",
        symbol = "sbz_resources:simple_circuit",
        label = S("Parts"),
        description = S("Crafting Items"),
    },
    {
        name = "tubes",
        symbol = "pipeworks:tube_1",
        label = S("Tubes"),
        description = S("Tubes and Pipes That Carry Items or Fluids"),
    },
    {
        name = "cables",
        symbol = "sbz_power:power_pipe",
        label = S("Cables"),
        description = S("Cables That Carry Power"),
    },
    {
        name = "chemicals",
        symbol = "sbz_chem:water_fluid_cell",
        label = S("Chemicals"),
        description = S("Real-World Substances: Every Element, Compound and Molecule"),
    },
    {
        name = "elements",
        symbol = "sbz_chem:iron_ingot",
        label = S("Elements"),
        description = S("Single Elements (Fe, Ni, ...)"),
    },
    {
        name = "compounds",
        symbol = "sbz_chem:invar_ingot",
        label = S("Compounds"),
        description = S("Alloys and Compounds of Several Elements (FeNi, ...)"),
    },
    {
        name = "weird",
        symbol = "sbz_resources:strange_blob",
        label = S("Weird"),
        description = S("Strange and/or Mysterious Items"),
    },
    {
        name = "upgrades",
        symbol = "drawers:bronze_upgrade",
        label = S("Upgrades"),
        description = S("Upgrades for Drawers and Similar"),
    },
    {
        name = "flora",
        symbol = "sbz_bio:colorium_sapling",
        label = S("Flora"),
        description = S("Plants, Mushrooms and Moss"),
    },
    {
        name = "sub_blocks",
        symbol = "sbz_chem:iron_block_stair",
        label = S("Sub-Blocks"),
        description = S("Stair, Slab and Other Shaped Variants of Nodes"),
    },
    {
        name = "creative_only",
        symbol = "sbz_power:real_creative_battery",
        label = S("Creative Only"),
        description = S("Items Meant for Creative Mode or Admins"),
        condition = function(player)
            return core.is_creative_enabled(player:get_player_name())
        end,
    },
    {
        name = "all",
        symbol = "sbz_resources:the_core",
        label = S("All Items"),
        description = S("Every Registered Item, Including Hidden Ones"),
        condition = function(player)
            return core.is_creative_enabled(player:get_player_name())
        end,
    },
    {
        name = "uncategorized",
        symbol = "sbz_resources:matter_dust",
        label = S("Uncategorized"),
        description = S("Not in Any Category Yet. Anything Listed Here Needs a Tag or a Rule."),
        -- Only worth a button while something is in it
        condition = function()
            return next(sbz_ui.registered_category_items.uncategorized) ~= nil
        end,
    },
}

for i, def in ipairs(defs) do
    def.index = def.index or i
    sbz_ui.register_category(def.name, def)
end
