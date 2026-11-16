local S = core.get_translator("sbz_chem")

--fluid+item=item machine
---recipes
sbz_api.recipe.register_craft_type({
    type = "infusing",
    description = "Infusing",
    icon = "infuser_front_off.png",
    width = 2,
    height = 1,
    --single = true,
})

core.register_on_mods_loaded(function()
    pcall(function()
        for source, fluid_cell in pairs(sbz_api.sources2fluid_cells) do
            local def = core.registered_items[fluid_cell]
            local source_stack = ItemStack(def.liquid_form)
            source_stack:get_meta():set_string("count_meta", "1kL")

            sbz_api.recipe.register_craft({
                type = "infusing",
                output = fluid_cell,
                items = { source_stack, "sbz_chem:empty_fluid_cell" },
            })
        end
    end)
end)

--node
sbz_api.register_stateful_machine("sbz_chem:infuser", {
    description = "Infuser",
    info_extra = "Infuse's an item with a liquid",
    tiles = {
        "infuser_top.png",
        "infuser_top.png",
        "infuser_top.png",
        "infuser_top.png",
        "infuser_top.png",
        "infuser_front_off.png",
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
    input_inv = "src",
    on_construct = function(pos)
        local meta = core.get_meta(pos)
        local inv = meta:get_inventory()
        inv:set_size("dst", 1)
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
list[context;dst;6,2;1,1;]
list[context;src;2,3;1,1;]

label[2,1;Liquid input from pipe]
box[2,1.5;3,1;grey]
box[2,1.5;0,1;blue]
label[2,2.25;0kL]
listring[]
    ]]
        )
    end,
    after_place_node = pipeworks.after_place,
    autostate = true,
    action = function(pos, node, meta, supply, demand)
        local power_needed = 15
        local inv = meta:get_inventory()
        local lqinv = core.deserialize(meta:get_string("liquid_inv")) --[[@as sbz.LiquidInv]]
        local slot = lqinv[1]
        local fluid_name, amount
        if not slot.name or not slot.count then
            fluid_name = "Empty"
            amount = 0
        else
            fluid_name = (core.registered_items[slot.name] or { description = "Empty" }).description:split("\n")[1]
            amount = slot.count
        end
        meta:set_string(
            "formspec",
            string.format(
                [[

formspec_version[7]
size[8.2,9]
style_type[list;spacing=.2;size=.8]
list[current_player;main;0.2,5;8,4;]
list[context;dst;6,2;1,1;]
list[context;src;2,3;1,1;]

label[2,1.25;%s]
box[2,1.5;3,1;grey]
box[2,1.5;%s,1;blue]
label[2,2.25;%s]
listring[]
    ]],
                fluid_name,
                (amount / 10) * 3,
                tostring(amount) .. "kL"
            )
        )
        if demand + power_needed > supply then
            meta:set_string("infotext", "Not enough power")
            return power_needed, false
        else
            if slot.name == "any" or slot.count <= 0 then
                meta:set_string("infotext", "There is nothing to infuse")
                return 0
            end

            local out, count, decremented =
                sbz_api.recipe.resolve_craft({ ItemStack(slot.name), inv:get_stack("src", 1) }, "infusing", false)
            if out == nil or decremented == nil then
                meta:set_string("infotext", "Invalid/no recipe")
                return 0
            end

            if not inv:room_for_item("dst", out) then
                meta:set_string("infotext", "Full")
                return 0
            end

            --output
            inv:add_item("dst", out)

            --fluid
            slot.count = slot.count - 1

            meta:set_string("infotext", S("Infusing - Inside: @1 @2", slot.count, slot.name))
            if slot.count <= 0 then --reset
                slot.count = 0
                slot.name = "any"
            end

            --input
            inv:remove_item("src", decremented[2])

            meta:set_string("liquid_inv", core.serialize(lqinv)) -- EWWW: TODO: re-work the entire liquid inventory system to not use this stupid serialize crap

            core.sound_play({ name = "simple_alloy_furnace_running", gain = 0.6 }, { pos = pos })
            return power_needed
        end
    end,
}, {
    tiles = {
        "infuser_top.png",
        "infuser_top.png",
        "infuser_top.png",
        "infuser_top.png",
        "infuser_top.png",
        { name = "infuser_front_on.png", animation = { type = "vertical_frames", length = 1 } },
    },
    light_source = 14,
})

core.register_craft({
    output = "sbz_chem:infuser",
    recipe = {
        { "sbz_resources:matter_plate", "sbz_resources:phlogiston_circuit", "sbz_resources:matter_plate" },
        { "sbz_chem:melter_off", "pipeworks:autocrafter", "sbz_chem:cooler_off" },
        { "sbz_resources:matter_plate", "sbz_power:fluid_pipe", "sbz_resources:matter_plate" },
    },
})
