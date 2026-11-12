local S = core.get_translator("sbz_chem")

local SALT = "sbz_chem:lithium_thorium_tetrafluoride_fluid_source"
local SALT_FLOWING = "sbz_chem:lithium_thorium_tetrafluoride_fluid_flowing"

local salt_color = "#caa0ff"
local salt_animation = {
    type = "vertical_frames",
    aspect_w = 16,
    aspect_h = 16,
    length = 8,
}

core.register_node(SALT, {
    description = S("Lithium-Thorium Tetrafluoride (LiThF₄) Source"),
    drawtype = "liquid",
    tiles = {
        { name = "flowing_chemical_source.png^[multiply:" .. salt_color, backface_culling = false },
        { name = "flowing_chemical_source.png^[multiply:" .. salt_color, backface_culling = true },
    },
    inventory_image = "flowing_chemical_source.png^[multiply:" .. salt_color,
    groups = {
        no_chem_ui = 1,
        ui_fluid = 1,
        liquid = 3,
        transparent = 1,
        liquid_capturable = 1,
        water = 0,
        chem_fluid = 1,
        chem_fluid_source = 1,
        chem_element = 1,
        radioactive = 4,
        hot = 50,
        radiation_resistance = 16,
    },
    post_effect_color = salt_color .. "7F",
    post_effect_color_shaded = true,
    paramtype = "light",
    walkable = false,
    pointable = false,
    buildable_to = true,
    liquidtype = "source",
    liquid_alternative_source = SALT,
    liquid_alternative_flowing = SALT_FLOWING,
    drop = "",
    liquid_viscosity = 7,
    liquid_renewable = false,
    sbz_node_damage = {
        matter = 5,
    },
    light_source = 14,
    liquid_range = 2,
})

core.register_node(SALT_FLOWING, {
    description = S("Lithium-Thorium Tetrafluoride (LiThF₄) Flowing"),
    drawtype = "flowingliquid",
    tiles = {
        { name = "flowing_chemical_source.png^[multiply:" .. salt_color },
    },
    special_tiles = {
        {
            name = "flowing_chemical.png^[multiply:" .. salt_color,
            backface_culling = false,
            animation = salt_animation,
        },
        {
            name = "flowing_chemical.png^[multiply:" .. salt_color,
            backface_culling = true,
            animation = salt_animation,
        },
    },
    groups = {
        liquid = 3,
        no_chem_ui = 1,
        transparent = 1,
        not_in_creative_inventory = 1,
        water = 0,
        hot = 10,
        chem_fluid = 1,
        chem_fluid_source = 0,
        radiation_resistance = 4,
    },
    post_effect_color = salt_color .. "7F",
    post_effect_color_shaded = true,
    paramtype = "light",
    paramtype2 = "flowingliquid",
    walkable = false,
    pointable = false,
    buildable_to = true,
    liquidtype = "flowing",
    liquid_alternative_source = SALT,
    liquid_alternative_flowing = SALT_FLOWING,
    drop = "",
    liquid_viscosity = 7,
    sbz_node_damage = {
        matter = 3,
    },
    liquid_renewable = false,
    light_source = 14,
    liquid_range = 2,
})



-- fluoride/Flouride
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
