-- Equipment items: the three Portable Storinators and their recipes.
local S = core.get_translator("sbz_ui")
local eq = sbz_ui.equipment

sbz_ui.register_equipment("sbz_ui:portable_storinator_1row", {
    kind = "storage",
    capacity = eq.SLOTS_PER_ROW * 1,
    item = {
        ui_category = { "wearables", "storage" },
        description = S("Storinator Clutch"),
        inventory_image = "portable_storinator_small.png",
    },
})

sbz_ui.register_equipment("sbz_ui:portable_storinator_2row", {
    kind = "storage",
    capacity = eq.SLOTS_PER_ROW * 2,
    item = {
        ui_category = { "wearables", "storage" },
        description = S("Storinator Backpack"),
        inventory_image = "portable_storinator_medium.png",
    },
})

sbz_ui.register_equipment("sbz_ui:portable_storinator_3row", {
    kind = "storage",
    capacity = eq.SLOTS_PER_ROW * 3,
    item = {
        ui_category = { "wearables", "storage" },
        description = S("Storinator Rucksack"),
        inventory_image = "portable_storinator_large.png",
    },
})

do -- Portable Storinator recipes scope
    local Sr = "sbz_resources:storinator"
    local Rp = "sbz_bio:rope"

    local Storinator_Clutch = "sbz_ui:portable_storinator_1row"
    core.register_craft {
        output = Storinator_Clutch,
        recipe = {
            { Rp },
            { Sr },
        },
    }

    local Storinator_Backpack = "sbz_ui:portable_storinator_2row"
    core.register_craft {
        output = Storinator_Backpack,
        recipe = {
            { Rp, Rp },
            { Sr, Sr },
        },
    }

    local Storinator_Rucksack = "sbz_ui:portable_storinator_3row"
    core.register_craft {
        output = Storinator_Rucksack,
        recipe = {
            { Rp, Sr, Sr },
            { Rp, Sr, Sr },
            { "", Sr, Sr },
        },
    }
end
