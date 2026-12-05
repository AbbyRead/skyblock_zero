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

--[[
    Chemical fluid API

    sbz_api.register_chem_fluid("sbz_chem:iron", {...}) registers
        <prefix>_fluid_source, <prefix>_fluid_flowing and (unless cell = false) <prefix>_fluid_cell.

    opts:
      color                    "#rrggbb", tints the textures
      source_description       description of the source node
      flowing_description      description of the flowing node
      cell_description         description of the fluid cell (required unless cell = false)
      cell                     false to skip the fluid cell (default true)
      radioactive              radioactivity of the element, default 0 (source gets x4)
      radiation_resistance     default 0 (source gets x16, flowing x1)
      flowing_radiation_resistance  override for the flowing node
      disabled                 true for disabled elements (hidden from creative, chem_disabled)
      block_form               node name of the solid form (cooled_form of the cell)
      source_damage            default 5 (hp/second)
      flowing_damage           default 3 (hp/second)
]]
local flowing_animation = {
    type = "vertical_frames",
    aspect_w = 16,
    aspect_h = 16,
    length = 8,
}

---@param prefix string
---@param opts table
function sbz_api.register_chem_fluid(prefix, opts)
    local color = opts.color
    local disabled_group = opts.disabled and 1 or nil
    local radioactive = opts.radioactive or 0
    local rad_resistance = opts.radiation_resistance or 0
    local source_name = prefix .. "_fluid_source"
    local flowing_name = prefix .. "_fluid_flowing"
    local texture = "flowing_chemical_source.png^[multiply:" .. color
    local flowing_texture = "flowing_chemical.png^[multiply:" .. color

    core.register_node(source_name, {
        description = opts.source_description,
        drawtype = "liquid",
        tiles = {
            { name = texture, backface_culling = false },
            { name = texture, backface_culling = true },
        },
        inventory_image = texture,
        groups = {
            no_chem_ui = 1,
            ui_fluid = 1,
            liquid = 3,
            transparent = 1,
            liquid_capturable = 1,
            water = 0,
            not_in_creative_inventory = disabled_group,
            chem_disabled = disabled_group,
            chem_fluid = 1,
            chem_fluid_source = 1,
            chem_element = 1,
            radioactive = radioactive * 4,
            hot = 50,
            radiation_resistance = rad_resistance * 16,
        },
        post_effect_color = color .. "7F",
        post_effect_color_shaded = true,
        paramtype = "light",
        walkable = false,
        pointable = false,
        buildable_to = true,
        liquidtype = "source",
        liquid_alternative_source = source_name,
        liquid_alternative_flowing = flowing_name,
        drop = "",
        liquid_viscosity = 7,
        liquid_renewable = false,
        sbz_node_damage = {
            matter = opts.source_damage or 5, -- hp/second
        },
        light_source = 14,
        liquid_range = 2,
        chem_block_form = opts.block_form,
    })

    core.register_node(flowing_name, {
        description = opts.flowing_description,
        drawtype = "flowingliquid",
        tiles = { { name = texture } },
        special_tiles = {
            { name = flowing_texture, backface_culling = false, animation = flowing_animation },
            { name = flowing_texture, backface_culling = true, animation = flowing_animation },
        },
        groups = {
            liquid = 3,
            no_chem_ui = 1,
            transparent = 1,
            not_in_creative_inventory = 1,
            water = 0,
            hot = 10,
            chem_disabled = disabled_group,
            chem_fluid = 1,
            chem_fluid_source = 0,
            --radioactive = radioactive, -- UPDATE: BAD IDEA xD
            radiation_resistance = opts.flowing_radiation_resistance or rad_resistance,
        },
        post_effect_color = color .. "7F",
        post_effect_color_shaded = true,
        paramtype = "light",
        paramtype2 = "flowingliquid",
        walkable = false,
        pointable = false,
        buildable_to = true,
        liquidtype = "flowing",
        liquid_alternative_source = source_name,
        liquid_alternative_flowing = flowing_name,
        drop = "",
        liquid_viscosity = 7,
        sbz_node_damage = {
            matter = opts.flowing_damage or 3, -- hp/second
        },
        liquid_renewable = false,
        light_source = 14,
        liquid_range = 2,
        chem_block_form = opts.block_form,
    })

    if opts.cell ~= false then
        sbz_api.register_fluid_cell(prefix .. "_fluid_cell", {
            description = opts.cell_description,
            groups = {
                chem_disabled = disabled_group,
                ui_fluid = 2,
                chem_fluid_cell = 1,
                chem_fluid_source = 0,
                not_in_creative_inventory = disabled_group,
            },
            stack_max = 4,
            cooled_form = opts.block_form,
            liquid_form = source_name,
        }, source_name, color)
    end
end
