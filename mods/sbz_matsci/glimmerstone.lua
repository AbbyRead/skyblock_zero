local S = core.get_translator("sbz_matsci")

core.register_node("sbz_matsci:glimmerstone_bricks", {
    description = S("Glimmerstone Bricks"),
    tiles = { "glimmerstone_bricks.png" },
    groups = { matter = 1, cracky = 3, explody = 3 },
    sunlight_propagates = true,
    walkable = true,
    sounds = sbz_audio.matter(),
})

core.register_node("sbz_matsci:rough_glimmerstone", {
    description = S("Rough Glimmerstone"),
    tiles = { "rough_glimmerstone.png" },
    groups = { matter = 1, cracky = 3, explody = 3 },
    sunlight_propagates = true,
    walkable = true,
    sounds = sbz_audio.matter(),
})

core.register_node("sbz_matsci:superheated_neutronium", {
    description = S("Superheated Neutronium"),
    tiles = { "superheated_neutronium.png" },
    groups = { matter = 1, cracky = 3, explody = 3 },
    sunlight_propagates = true,
    walkable = true,
    sounds = sbz_audio.matter(),
})

core.register_craft({
    type = "cooking",
    output = "sbz_matsci:superheated_neutronium",
    recipe = "sbz_meteorites:neutronium",
})

core.register_node("sbz_matsci:compressed_dust", {
    description = S("Compressed Dust"),
    tiles = { "compressed_dust.png" },
    groups = { matter = 1, cracky = 3, explody = 3 },
    sunlight_propagates = true,
    walkable = true,
    sounds = sbz_audio.matter(),
})

do 
    local DB = "sbz_resources:dust"
    core.register_craft({
        output = "sbz_matsci:compressed_dust",
        recipe = {
            { DB, DB, DB },
            { DB, DB, DB },
            { DB, DB, DB },
        },
    })
end

core.register_node("sbz_matsci:double_compressed_dust", {
    description = S("Double Compressed Dust"),
    tiles = { "double_compressed_dust.png" },
    groups = { matter = 1, cracky = 3, explody = 3 },
    sunlight_propagates = true,
    walkable = true,
    sounds = sbz_audio.matter(),
})

do 
    local DB = "sbz_matsci:compressed_dust"
    core.register_craft({
        output = "sbz_matsci:double_compressed_dust",
        recipe = {
            { DB, DB, DB },
            { DB, DB, DB },
            { DB, DB, DB },
        },
    })
end

core.register_node("sbz_matsci:triple_compressed_dust", {
    description = S("Triple Compressed Dust"),
    tiles = { "triple_compressed_dust.png" },
    groups = { matter = 1, cracky = 3, explody = 3 },
    sunlight_propagates = true,
    walkable = true,
    sounds = sbz_audio.matter(),
})

do 
    local DB = "sbz_matsci:double_compressed_dust"
    core.register_craft({
        output = "sbz_matsci:triple_compressed_dust",
        recipe = {
            { DB, DB, DB },
            { DB, DB, DB },
            { DB, DB, DB },
        },
    })
end

do 
    local DB = "sbz_matsci:triple_compressed_dust"
    core.register_craft({
        output = "sbz_matsci:rough_glimmerstone",
        recipe = {
            { DB, DB, DB },
            { DB, "sbz_matsci:superheated_neutronium", DB },
            { DB, DB, DB },
        },
    })
end

core.register_tool("sbz_matsci:iron_chisel", {
    description = "Primitive Iron Chisel",
    inventory_image = "chisel.png",
    
    on_use = function(itemstack, user, pointed_thing)
        if pointed_thing.type ~= "node" then
            return itemstack
        end

        local pos = pointed_thing.under
        local node = core.get_node(pos)

        if node.name == "sbz_matsci:rough_glimmerstone" then
            core.set_node(pos, { name = "sbz_matsci:glimmerstone_bricks" })
            core.sound_play("default_place_node", { pos = pos, gain = 1.0 }, true)
            itemstack:add_wear(65535 / 1000)
        end

        return itemstack
    end,
})

core.register_craftitem("sbz_matsci:iron_rod", {
    description = S("Iron Rod (Fe)"),
    inventory_image = "iron_rod.png",
})

core.register_craft({
    output = "sbz_matsci:iron_rod",
    type = "shapeless",
    recipe = { "sbz_chem:iron_ingot" }
})

core.register_craft({
    output = "sbz_matsci:iron_chisel",
    recipe = {
        { "", "", "" },
        { "", "sbz_matsci:iron_rod", "" },
        { "sbz_bio:colorium_tree", "", "" },
    },
})