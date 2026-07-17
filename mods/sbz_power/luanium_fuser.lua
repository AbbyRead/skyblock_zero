local S = core.get_translator("sbz_power")

sbz_api.recipe.register_craft_type({
    type = "luanium_fuser",
    description = S("Luanium Fuser"),
    icon = "luanium_fuser_off.png",
    width = 1,
    height = 1,
    single = true,
})

sbz_api.recipe.register_craft({
    type = "luanium_fuser",
    output = "sbz_resources:luanium",
    items = {
        "sbz_bio:shockshroom",
    },
    width = 1,
    height = 1,
})

local power_needed = 300

sbz_api.register_stateful_machine("sbz_power:luanium_fuser", {
    description = S("Luanium Fuser"),
    tiles = {
        "luanium_fuser_off.png",
    },
    on_construct = function(pos)
        local meta = core.get_meta(pos)
        local inv = meta:get_inventory()
        inv:set_size("input", 1)
        inv:set_size("output", 1)
        meta:set_string(
            "formspec",
            [[
formspec_version[7]
size[8.2,9]
style_type[list;spacing=.2;size=.8]
list[current_player;main;0.2,5;8,4;]
list[context;input;1.5,1.5;1,1;]
listring[]
list[context;output;5,1.5;1,1;]
listring[current_player;main]
listring[context;output]
]]
        )
    end,
    autostate = true,
    action = function(pos, node, meta, supply, demand)
        local inv = meta:get_inventory()

        local out, count, decremented = sbz_api.recipe.resolve_craft(inv:get_stack("input", 1), "luanium_fuser", false)
        if not out then
            meta:set_string("infotext", "Inactive")
            return 0
        end

        if demand + power_needed > supply then
            meta:set_string("infotext", S("Not enough power"))
            return power_needed, false
        end

        meta:set_string("infotext", ("Fusing (%s)"):format(sbz_api.format_power(power_needed)))

        if inv:room_for_item("output", out) then
            local input = inv:get_stack("input", 1)
            input:set_count(input:get_count() - decremented)
            inv:set_stack("input", 1, input)
            inv:add_item("output", out)
        else
            meta:set_string("infotext", S("Output inventory full"))
            return 0
        end
        return power_needed
    end,
    input_inv = "input",
    output_inv = "output",
    groups = {
        matter = 1,
    },
}, {
    light_source = 14,
    tiles = {
        {
            name = "luanium_fuser.png",
            animation = { type = "vertical_frames", aspect_w = 16, aspect_h = 16, length = 1 },
        },
    },
})

do
    core.register_craft({
        output = "sbz_power:luanium_fuser_off",
        recipe = {
            { "sbz_chem:silicon_block", "sbz_resources:emittrium_circuit", "sbz_chem:silicon_block" },
            { "sbz_chem:silicon_block", "sbz_resources:shock_crystal", "sbz_chem:silicon_block" },
            { "sbz_chem:silicon_block", "sbz_resources:emittrium_circuit", "sbz_chem:silicon_block" },
        },
    })
end
