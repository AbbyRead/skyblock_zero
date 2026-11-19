local S = core.get_translator("sbz_chem")

-- Melter and cooler
-- Melter: [Block] -> [Block's liquid form]
-- cooler: [Liquid] -> [Block]
--[[
    Conveying recipes:
    They will be unified inventory recipes with the count ending in `kL`, example: 500kL of water
    Yeah
]]

sbz_api.recipe.register_craft_type({
    type = "melting",
    description = S("Melting"),
    icon = "melter_front_off.png",
    single = true,
})

sbz_api.recipe.register_craft_type({
    type = "cooling",
    description = S("Cooling"),
    icon = "cooler_front_off.png",
    single = true,
})

core.register_on_mods_loaded(function()
    for source, fluid_cell in pairs(sbz_api.sources2fluid_cells) do
        local def = core.registered_items[fluid_cell]
        local item = ItemStack(def.cooled_form)

        local source_stack = ItemStack(def.liquid_form)
        source_stack:get_meta():set_string("count_meta", "1kL")

        sbz_api.recipe.register_craft({
            type = "melting",
            output = source_stack,
            items = { item },
        })

        sbz_api.recipe.register_craft({
            type = "cooling",
            output = item,
            items = { source_stack },
        })
    end
end)

sbz_api.register_stateful_machine("sbz_chem:melter", {
    description = S("Melter"),
    info_extra = S("Melts blocks into liquids"),
    tiles = {
        "melter_top.png",
        "melter_top.png",
        "melter_top.png",
        "melter_top.png",
        "melter_top.png",
        "melter_front_off.png",
    },
    groups = {
        matter = 1,
        fluid_pipe_connects = 1,
        fluid_pipe_stores = 1,
        ui_fluid = 1,
    },
    sounds = sbz_audio.machine(),
    paramtype2 = "4dir",

    input_inv = "src",
    on_construct = function(pos)
        local meta = core.get_meta(pos)
        local inv = meta:get_inventory()
        inv:set_size("src", 1)

        meta:set_string(
            "liquid_inv",
            core.serialize({
                max_count_in_each_stack = 10,
                [1] = {
                    name = "any",
                    count = 0,
                    can_change_name = true,
                },
            })
        )

        meta:set_string(
            "formspec",
            [[
formspec_version[7]
size[8.2,9]
style_type[list;spacing=.2;size=.8]
list[current_player;main;0.2,5;8,4;]
list[context;src;2.5,2;1,1;]
listring[]
    ]]
        )
    end,
    after_place_node = pipeworks.after_place,
    autostate = true,
    action = function(pos, node, meta, supply, demand)
        local power_needed = 15
        local inv = meta:get_inventory()

        if demand + power_needed > supply then
            meta:set_string("infotext", S("Not enough power"))
            return power_needed, false
        else
            local out, count, decremented = sbz_api.recipe.resolve_single_craft(inv:get_stack("src", 1), "melting", false)

            if out == nil then
                meta:set_string("infotext", "Invalid/no recipe")
                return 0
            end

            local liquid_inv = core.deserialize(meta:get_string("liquid_inv")) --[[@as sbz.LiquidInv]]
            local slot = liquid_inv[1]
            --reset type if empty so it can be used with multi fluids
            if slot.count <= 0 then
                slot.count = 0
                slot.name = "any"
            end

            if slot.name ~= out:get_name() and slot.name ~= "any" then
                meta:set_string(
                    "infotext",
                    S("Cannot melt, there is already @1 in the melter, have one melter for each metal.", slot.name)
                )
                return 0
            end

            if slot.count >= liquid_inv.max_count_in_each_stack then
                meta:set_string("infotext", "Full")
                return 0
            end

            local src = inv:get_stack("src", 1)
            src:set_count(src:get_count() - decremented)
            inv:set_stack("src", 1, src)

            slot.count = slot.count + out:get_count()
            slot.name = out:get_name()
            meta:set_string("liquid_inv", core.serialize(liquid_inv)) -- Eww: TODO: re-work the entire liquid inventory system to not use this stupid serialize crap
            meta:set_string("infotext", S("Melting - Inside: @1 @2", slot.count, slot.name))

            core.sound_play({ name = "simple_alloy_furnace_running", gain = 0.6 }, { pos = pos })
            return power_needed
        end
    end,
}, {
    tiles = {
        "melter_top.png",
        "melter_top.png",
        "melter_top.png",
        "melter_top.png",
        "melter_top.png",
        { name = "melter_front_on.png", animation = { type = "vertical_frames", length = 1 } },
    },
    light_source = 14,
})

core.register_craft({
    output = "sbz_chem:melter_off",
    recipe = {
        { "sbz_power:fluid_pipe", "sbz_power:fluid_tank", "sbz_power:fluid_pipe" },
        { "sbz_resources:heating_element", "sbz_resources:heating_element", "sbz_resources:heating_element" },
        { "sbz_resources:matter_blob", "sbz_resources:retaining_circuit", "sbz_resources:matter_blob" },
    },
})

sbz_api.register_stateful_machine("sbz_chem:cooler", {
    description = S("Cooler"),
    info_extra = S("Cools down liquids into blocks"),
    tiles = {
        "cooler_top.png",
        "cooler_top.png",
        "cooler_top.png",
        "cooler_top.png",
        "cooler_top.png",
        "cooler_front_off.png",
    },
    groups = {
        matter = 1,
        fluid_pipe_connects = 1,
        fluid_pipe_stores = 1,
        ui_fluid = 1,
    },
    sounds = sbz_audio.machine(),
    paramtype2 = "4dir",

    output_inv = "dst",
    on_construct = function(pos)
        local meta = core.get_meta(pos)
        local inv = meta:get_inventory()
        inv:set_size("dst", 1)

        meta:set_string(
            "liquid_inv",
            core.serialize({
                max_count_in_each_stack = 10,
                [1] = {
                    name = "any",
                    count = 0,
                    can_change_name = true,
                },
            })
        )

        meta:set_string(
            "formspec",
            [[
formspec_version[7]
size[8.2,9]
style_type[list;spacing=.2;size=.8]
list[current_player;main;0.2,5;8,4;]
list[context;dst;4.5,2;1,1;]
listring[]
    ]]
        )
    end,
    after_place_node = pipeworks.after_place,
    autostate = true,
    action = function(pos, node, meta, supply, demand)
        local power_needed = 15
        local inv = meta:get_inventory()

        if demand + power_needed > supply then
            meta:set_string("infotext", S("Not enough power"))
            return power_needed, false
        else
            local liquid_inv = core.deserialize(meta:get_string("liquid_inv")) --[[@as sbz.LiquidInv]]

            local slot = liquid_inv[1]

            if slot.name == "any" or slot.count <= 0 then
                meta:set_string("infotext", S("There is nothing to cool"))
                return 0
            end

            local out, count, decremented = sbz_api.recipe.resolve_single_craft(ItemStack(slot.name), "cooling", false)

            if out == nil then
                meta:set_string("infotext", "Invalid/no recipe")
                return 0
            end

            if not inv:room_for_item("dst", out) then
                meta:set_string("infotext", "Full")
                return 0
            end

            inv:add_item("dst", out)

            slot.count = slot.count - decremented

            --moved to before reset so the tooltip is right
            meta:set_string("infotext", S("Cooling - Inside: @1 @2", slot.count, slot.name))

            if slot.count <= 0 then
                slot.count = 0
                slot.name = "any"
            end

            meta:set_string("liquid_inv", core.serialize(liquid_inv)) -- EWww: TODO: re-work the entire liquid inventory system to not use this stupid serialize crap

            core.sound_play({ name = "simple_alloy_furnace_running", gain = 0.6 }, { pos = pos })
            return power_needed
        end
    end,
}, {
    tiles = {
        "cooler_top.png",
        "cooler_top.png",
        "cooler_top.png",
        "cooler_top.png",
        "cooler_top.png",
        { name = "cooler_front_on.png", animation = { type = "vertical_frames", length = 1 } },
    },
    light_source = 14,
})
core.register_craft({
    output = "sbz_chem:cooler_off",
    recipe = {
        { "sbz_power:fluid_pipe", "sbz_power:fluid_tank", "sbz_power:fluid_pipe" },
        { "sbz_resources:cooling_coils", "sbz_resources:cooling_coils", "sbz_resources:cooling_coils" },
        { "sbz_resources:matter_blob", "sbz_resources:retaining_circuit", "sbz_resources:matter_blob" },
    },
})
