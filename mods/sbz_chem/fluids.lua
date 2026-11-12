local S = core.get_translator("sbz_chem")

sbz_api.sources2fluid_cells = {}
sbz_api.fluid_cells2sources = {}
local empty_cell = "sbz_chem:empty_fluid_cell"

function sbz_api.register_fluid_cell(name, def, source_name, cell_color)
    sbz_api.sources2fluid_cells[source_name] = name
    sbz_api.fluid_cells2sources[name] = source_name
    def.liquids_pointable = true
    def.groups = def.groups or {}
    def.groups.chem_element = 1
    def.groups.no_chem_ui = 1
    if cell_color then def.inventory_image = "fluid_cell.png^[fill:2x5:7,5:" .. cell_color end
    def.on_place = sbz_api.on_place_precedence(function(itemstack, user, pointed)
        if pointed.type ~= "node" then return end
        local _, pos = core.item_place_node(ItemStack(source_name), user, pointed)
        if pos then
            itemstack:take_item()
            core.sound_play({ name = "mix_water_place", gain = 0.5 })
            if itemstack:is_empty() then return ItemStack(empty_cell) end
            local inv = user and user:get_inventory()
            if inv and inv:room_for_item("main", empty_cell) then
                inv:add_item("main", empty_cell)
            else
                core.add_item(user and user:get_pos() or pos, empty_cell)
            end
            return itemstack
        end
        core.item_place(ItemStack("sbz_resources:matter_dust"), user, pointed) -- this is to handle callbacks - idealist
    end)
    core.register_craftitem(name, def)
end

-- Empty
core.register_craftitem(empty_cell, {
    ui_category = "parts",
    description = S("Empty Fluid Cell (Empty)"),
    inventory_image = "fluid_cell.png",
    liquids_pointable = true,
    groups = { chem_element = 1 },
    on_place = function(itemstack, user, pointed)
        if pointed.type ~= "node" then return end
        local node = core.get_node(pointed.under)
        local fluid_cell = sbz_api.sources2fluid_cells[node.name]
        if fluid_cell then
            core.remove_node(pointed.under)
            itemstack:take_item()
            if itemstack:is_empty() then return ItemStack(fluid_cell) end
            local inv = assert(user:get_inventory())
            if inv:room_for_item("main", fluid_cell) then
                inv:add_item("main", fluid_cell)
            else
                core.add_item(user:get_pos(), fluid_cell)
            end
            return itemstack
        end
        core.item_place(ItemStack("sbz_resources:matter_dust"), user, pointed)
    end,
})

do -- Empty Fluid Cell recipe scope
    local Empty_Fluid_Cell = "sbz_chem:empty_fluid_cell"
    local Ro = "sbz_resources:rock"
    core.register_craft({
        output = Empty_Fluid_Cell,
        recipe = {
            { "", Ro, "" },
            { Ro, "", Ro },
            { "", Ro, "" },
        },
    })
end

sbz_api.register_fluid_cell("sbz_chem:water_fluid_cell", {
    ui_category = "compounds",
    description = S("Water Fluid Cell (H₂O)"),
    sound = {
        footstep = { name = "gen_water_step", gain = 0.5, pitch = 0.8 },
        place = { name = "mix_water_place" },
    },
    cooled_form = "sbz_planets:ice",
    liquid_form = "sbz_resources:water_source",
}, "sbz_resources:water_source", "#87CEEB")
