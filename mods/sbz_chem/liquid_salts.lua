local S = core.get_translator("sbz_chem")


sbz_api.register_chem_fluid("sbz_chem:lithium_thorium_tetrafluoride", {
    color = "#caa0ff",
    source_description = S("Lithium-Thorium Tetrafluoride (LiThF₄) Source"),
    flowing_description = S("Lithium-Thorium Tetrafluoride (LiThF₄) Flowing"),
    cell = false,
    radioactive = 1, -- source: radioactive 4
    radiation_resistance = 1, -- source: 16
    flowing_radiation_resistance = 4,
})

-- fluoride/Fluoride
core.register_craftitem("sbz_chem:small_pile_of_fluoride", {
    description = S("Small pile of fluoride") .. " (CaF₂)",
    inventory_image = "small_pile_of_fluoride.png",
})
core.register_craftitem("sbz_chem:fluoride_salt_crystal", {
    description = S("Fluoride salt crystal") .. " (CaF₂)",
    inventory_image = "fluoride_salt_crystal.png",
})

sbz_api.recipe.register_craft({
    output = "sbz_chem:small_pile_of_fluoride",
    chance = 5,
    type = "centrifuging",
    items = {
        "sbz_resources:stone",
    },
})

sbz_api.recipe.register_craft({
    output = "sbz_chem:fluoride_salt_crystal",
    type = "crystal_growing",
    items = {
        "sbz_chem:small_pile_of_fluoride 100",
    },
})
