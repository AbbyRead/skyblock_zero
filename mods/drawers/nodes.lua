local S = core.get_translator("drawers")

local function upgrade_desc(material, multiplier)
    return S("@1 Drawer Upgrade (@2x)", material, tostring(multiplier))
end

drawers.register_drawer("drawers:drawer", {
    description = S("Matter Drawer"),
    tiles1 = drawers.node_tiles_front_other("drawers_matter_front_1.png", "drawers_matter.png"),
    tiles2 = drawers.node_tiles_front_other("drawers_matter_front_2.png", "drawers_matter.png"),
    tiles4 = drawers.node_tiles_front_other("drawers_matter_front_4.png", "drawers_matter.png"),
    groups = { matter = 1 },
    sounds = {
        footstep = { name = "gen_wump_wood", gain = 0.3, pitch = 0.5 },
        dig = { name = "foley_wood_thud_shallow", gain = 0.6, pitch = 0.8 },
        dug = { name = "mix_pack_it_in", gain = 1.0, pitch = 0.75 },
        place = { name = "foley_wood_thud_thick", gain = 0.5, pitch = 1.0 },
    },
    drawer_stack_max_factor = 32, -- 4 * 8 normal chest size
    material = "sbz_resources:reinforced_matter",
    info_extra = S("If you aren't seeing drawer visuals, try using /drawers_fix"),
})

-- Register Drawer Connector ("Drawer Trim" from the original drawers mod)
-- Drawer Controllers can transfer through these blocks.
drawers.register_connector("drawers:drawer_connector", {
    description = S("Drawer Connector"),
    tiles = { "drawers_matter_connector.png" },
    groups = {
        matter = 1,
        oddly_breakable_by_hand = 2,
        drawer_connector = 1, -- Add this line
    },
    sounds = {
        footstep = { name = "gen_wump_wood", gain = 0.3, pitch = 0.8 },
        dig = { name = "foley_wood_thud_shallow", gain = 0.6, pitch = 1.2 },
        dug = { name = "mix_pack_it_in", gain = 0.3, pitch = 1.2 },
        place = { name = "foley_wood_thud_thick", gain = 0.3, pitch = 1.2 },
    },
    material = "sbz_resources:reinforced_matter",
    info_extra = S("For use with the Drawer Controller; transfers items through it to adjacent drawers."),
})

drawers.register_drawer_upgrade("drawers:bronze_upgrade", {
    description = upgrade_desc(S("Bronze"), 2),
    inventory_image = "drawers_upgrade_bronze.png",
    groups = { drawer_upgrade = 100 },
    recipe_item = "sbz_chem:bronze_ingot",
})

drawers.register_drawer_upgrade("drawers:stemfruit_upgrade", {
    description = upgrade_desc(S("Stemfruit"), 3),
    inventory_image = "drawers_upgrade_stemfruit.png",
    groups = { drawer_upgrade = 200 },
    recipe_item = "sbz_bio:stemfruit",
})

drawers.register_drawer_upgrade("drawers:upgrade_colorium", {
    description = upgrade_desc(S("Colorium"), 4),
    inventory_image = "drawers_upgrade_colorium.png",
    groups = { drawer_upgrade = 300 },
    recipe_item = "unifieddyes:colorium_blob",
    info_extra = S("Sorry, but it doesn't actually make the drawer color-able..."),
})

drawers.register_drawer_upgrade("drawers:warpshroom_upgrade", {
    description = upgrade_desc(S("Warpshroom"), 8),
    inventory_image = "drawers_upgrade_warpshroom.png",
    groups = { drawer_upgrade = 700 },
    recipe_item = "sbz_bio:warpshroom",
})

drawers.register_drawer_upgrade("drawers:neutronium_upgrade", { -- neutronium is super expensive so yea
    description = upgrade_desc(S("Neutronium"), 32),
    inventory_image = "drawers_upgrade_neutronium.png",
    groups = { drawer_upgrade = 3100 },
    recipe_item = "sbz_meteorites:neutronium",
})

drawers.register_drawer_upgrade("drawers:infinite_upgrade", {
    description = upgrade_desc(S("Creative"), 1000000),
    inventory_image = "drawers_upgrade_infinite.png",
    groups = { drawer_upgrade = 1000100, creative = 1, hidden_from_encyclopedia = 1 },
    no_craft = true,
})

core.register_craftitem("drawers:upgrade_template", {
    ui_category = "upgrades",
    description = S("Drawer Upgrade Template"),
    inventory_image = "drawers_upgrade_template.png",
})

do -- Drawer Upgrade Template recipe scope
    local Drawer_Upgrade_Template = "drawers:upgrade_template"
    local amount = 4
    local GI = "sbz_chem:gold_ingot"
    local NI = "sbz_chem:nickel_ingot"
    local St = "sbz_resources:storinator"
    core.register_craft({
        output = Drawer_Upgrade_Template .. " " .. tostring(amount),
        recipe = {
            { GI, NI, GI },
            { NI, St, NI },
            { GI, NI, GI },
        },
    })
end
