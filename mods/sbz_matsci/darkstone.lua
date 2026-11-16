local S = core.get_translator("sbz_matsci")

-- Darkstone

core.register_node("sbz_matsci:quartz_sand", {
    description = S("Quartz Sand"),
    tiles = { "quartz_sand.png" },
    groups = { matter = 1, cracky = 3, explody = 3 },
    sunlight_propagates = true,
    walkable = true,
    sounds = sbz_audio.matter(),
})
core.register_node("sbz_matsci:darkstone_bricks", {
    description = S("Darkstone Bricks"),
    tiles = { "darkstone_bricks.png" },
    groups = { matter = 1, cracky = 3, explody = 3 },
    sunlight_propagates = true,
    walkable = true,
    sounds = sbz_audio.matter(),
})

core.register_craftitem("sbz_matsci:darkstone_brick", {
    description = S("Darkstone Brick"),
    inventory_image = "darkstone_brick.png",
})
core.register_craftitem("sbz_matsci:silicon_dioxide_dust", {
    description = S("Silicon Dioxide Dust (SiO₂)"),
    inventory_image = "silicon_dioxide_dust.png",
})

do -- Quartz Sand recipe scope
    local QS = "sbz_matsci:quartz_sand"
    local SN = "sbz_resources:sand"
    local SD = "sbz_chem:silicon_powder"
    core.register_craft({
        output = QS,
        type = "shapeless",
        recipe = { SN, SD },
    })
end

sbz_api.recipe.register_craft({
    type = "centrifuging",
    output = "sbz_matsci:silicon_dioxide_dust",
    items = { "sbz_matsci:quartz_sand" },
})

core.register_craft({
    type = "cooking",
    output = "sbz_matsci:darkstone_brick",
    recipe = "sbz_matsci:silicon_dioxide_dust",
})

do
    local DB = "sbz_matsci:darkstone_brick"
    core.register_craft({
        output = "sbz_matsci:darkstone_bricks",
        recipe = {
            { DB, DB, DB },
            { DB, DB, DB },
            { DB, DB, DB },
        },
    })
end
