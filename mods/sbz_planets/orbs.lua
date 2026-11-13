local S = core.get_translator("sbz_planets")

--[[
    Orb maker: needs all orbs to be crafted, makes orbs

    Dwarf orb: used to make the planet finder
]]

core.register_craftitem("sbz_planets:dwarf_orb", {
    description = S("Dwarf Orb"),
    inventory_image = "dwarf_orb.png",
    info_extra = S("Used as a crafting replacement for matter annihilators, found naturally in dwarf planets"),
    groups = { annihilator_ingredient = 1 },
})

do -- Dwarf Orb multiply recipe scope
    local Dwarf_Orb = "sbz_planets:dwarf_orb"
    local amount = 16
    local Ne = "sbz_meteorites:neutronium"
    local Ro = "sbz_resources:rock"
    local Dw = Dwarf_Orb
    core.register_craft({
        type = "shapeless",
        output = Dwarf_Orb .. " " .. tostring(amount),
        recipe = { Ne, Ro, Dw },
    })
end

core.register_node("sbz_planets:dwarf_orb_ore", {
    description = S("Dwarf Orb Ore"),
    sounds = sbz_audio.matter(),
    groups = {
        matter = 1,
        antimatter = 1,
        ore = 1,
        level = 2,
    },
    drop = "sbz_planets:dwarf_orb",
    tiles = { "stone.png^dwarf_orb.png" },
})

core.register_node("sbz_planets:dwarf_stone", {
    description = S("Stone"),
    sounds = sbz_audio.matter(),
    tiles = { "stone.png" },
    groups = { matter = 1, charged = 1, moss_growable = 1, not_in_creative_inventory = 1, explody = 10 },
    drop = "sbz_resources:stone",
    _on_paint = function(pos)
        core.swap_node(pos, { name = "sbz_resources:stone", param2 = 240 })
    end,
})

core.register_ore({
    ore_type = "scatter",
    ore = "sbz_planets:dwarf_orb_ore",
    wherein = "sbz_planets:dwarf_stone",
    y_min = 2000,
    clust_scarcity = 16 ^ 3,
    clust_num_ores = 8,
    clust_size = 1,
})
