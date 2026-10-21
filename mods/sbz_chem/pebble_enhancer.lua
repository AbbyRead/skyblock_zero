local S = core.get_translator("sbz_chem")

sbz_api.recipe.register_craft_type({
    type = "pebble_enhancing",
    description = S("Enhancing"),
    icon = "pebble_enhancer_top.png",
    single = true,
})

sbz_api.recipe.register_craft({
    output = "sbz_chem:enhanced_pebbles",
    type = "pebble_enhancing",
    items = {
        "sbz_resources:pebbles",
    },
})

sbz_api.recipe.register_craft({
    output = "sbz_chem:enhanced_rock",
    type = "pebble_enhancing",
    items = {
        "sbz_resources:rock",
    },
})

core.register_node("sbz_chem:enhanced_gravel", {
    description = S("Enhanced Gravel"),
    tiles = { "gravel.png^[colorize:#7f0099:20" },
    groups = { matter = 1, charged = 1, sand = 1, falling_node = 1, explody = 40 },
    walkable = true,
    sounds = sbz_audio.sand(),
    light_source = 8,
    recycle_into = "sbz_chem:enhanced_pebbles 8",
})

do -- Enhanced Gravel recipe scope
    local Enhanced_Gravel = "sbz_chem:enhanced_gravel"
    local EP = "sbz_chem:enhanced_pebbles" -- old, singular "pebble" is now "rock"
    core.register_craft({
        output = Enhanced_Gravel,
        type = "shapeless",
        recipe = {
            EP, EP, EP, EP,
            EP, EP, EP, EP,
        },
    })
    sbz_api.register_recycle_recipe(Enhanced_Gravel)
end

-- Radioactive Stone
-- Not for stairs or painting.  Basically just compact storage.
core.register_node("sbz_chem:enhanced_stone", {
        description = S("Enhanced Stone"),
        tiles = { "stone.png^[colorize:#7f0099:30" },
        groups = { matter = 1, moss_growable = 1, charged = 1 },
        walkable = true,
        sounds = sbz_audio.matter(),
    recycle_into = "sbz_chem:enhanced_gravel 2",
    recycle_type = "crushing",
    }
)

do -- Enhanced Gravel recipe scope
    local Enhanced_Stone = "sbz_chem:enhanced_stone"
    sbz_api.recipe.register_craft({
        type = "compressing",
        output = Enhanced_Stone,
        items = { "sbz_chem:enhanced_gravel 2" }
    })
    sbz_api.register_recycle_recipe(Enhanced_Stone)
end

sbz_api.register_stateful_machine("sbz_chem:pebble_enhancer", {
    description = S("Pebble Enhancer"),
    info_extra = S("Makes shiny, potentially radioactive rocks and pebbles."),
    tiles = {
        "pebble_enhancer_top.png",
        "pebble_enhancer_side.png",
    },
    groups = { matter = 1, weak_radioactive = 80 },
    sounds = {
        footstep = { name = "mix_thunk_slightly_metallic", gain = 0.2, pitch = 0.5, fade = 0.0 },
        dig = { name = "mix_thunk_slightly_metallic", gain = 0.8, pitch = 1.0, fade = 0.0 },
        dug = { name = "mix_machine_dug", gain = 1.0, pitch = 0.8, fade = 0.0 },
        place = { name = "mix_metal_cabinet_hit", gain = 1.0, pitch = 1.0, fade = 0.0 },
    },

    on_construct = function(pos)
        local meta = core.get_meta(pos)
        local inv = meta:get_inventory()
        inv:set_size("input", 1)
        inv:set_size("output", 16)

        meta:set_string(
            "formspec",
            [[
formspec_version[7]
size[8.2,9]
style_type[list;spacing=.2;size=.8]
list[context;output;3.5,0.5;4,4;]
list[context;input;1,2;1,1;]
list[current_player;main;0.2,5;8,4;]
listring[current_player;main]listring[context;input]listring[current_player;main]listring[context;output]listring[current_player;main]
]]
        )
    end,
    after_place_node = pipeworks.after_place,
    after_dig_node = pipeworks.after_dig,
    info_power_consume = 128,
    autostate = true,
    action = function(pos, node, meta, supply, demand)
        local inv = meta:get_inventory()

        -- measure environmental radioactivity within 2-node radius, cached for 5s
        local cache_time = meta:get_float("rad_cache_time")
        local rad
        if cache_time > 0 and os.time() - cache_time < 5 then
            rad = meta:get_float("rad_cache_value")
        else
            local rad_nodes = core.find_nodes_in_area(
                vector.subtract(pos, 2),
                vector.add(pos, 2),
                { "group:radioactive" },
                true
            )
            rad = 0
            for nodename, poslist in pairs(rad_nodes) do
                local val = core.get_item_group(nodename, "radioactive")
                for _, radpos in ipairs(poslist) do
                    local dist = vector.distance(pos, radpos)
                    rad = rad + ((val ^ 2) / math.max(0.75, dist ^ 2))
                end
            end
            meta:set_float("rad_cache_time", os.time())
            meta:set_float("rad_cache_value", rad)
        end

        local efficiency = math.max(1, math.floor(math.sqrt(rad)))
        local power_needed = 128 * efficiency

        if demand + power_needed > supply then
            meta:set_string("infotext", S("Not enough power"))
            return power_needed, false
        end

        local worked = false

        for _ = 1, efficiency do
            local src = inv:get_list("input")
            local crafts, success = sbz_api.recipe.resolve_craft_raw_single(src, "pebble_enhancing", true)
            if not success then break end

            local decremented_input = ItemStack(src[1])
            local outputs = {}

            for _, v in pairs(crafts) do
                if not v.chance or math.random() <= v.chance / 100 then
                    outputs[#outputs + 1] = ItemStack(v.output)
                end
            end

            for k, v in ipairs(outputs) do
                if not inv:room_for_item("output", v) then
                    meta:set_string("infotext", S("Full"))
                    for kk, vv in ipairs(outputs) do
                        if kk >= k then break end
                        inv:remove_item("output", vv)
                    end
                    return 0
                else
                    inv:add_item("output", v)
                end
            end

            decremented_input:take_item(1)
            inv:set_stack("input", 1, decremented_input)
            worked = true
        end

        if worked then
            local infotext = S("Enhancing...")
            if efficiency > 1 then
                infotext = S("Enhancing... (x@1)", efficiency)
            end
            meta:set_string("infotext", infotext)
            core.sound_play(
                { name = "gen_strong_cycling_hum", gain = 0.8 },
                { pos = pos, gain = 0.5, max_hear_distance = 6 }
            )
            return power_needed
        else
            meta:set_string("infotext", S("No pebbles to enhance"))
            return 0
        end
    end,
    input_inv = "input",
    output_inv = "output",
}, {
    tiles = {
        { name = "pebble_enhancer_top_on.png", animation = { type = "vertical_frames", length = 0.5 } },
        "pebble_enhancer_side.png",
    },
    light_source = 14,
})

do -- Pebble Enhancer recipe scope
    local Pebble_Enhancer = "sbz_chem:pebble_enhancer_off"
    local UC = "sbz_chem:uranium_crystal"
    local MB = "sbz_resources:matter_blob"
    local PC = "sbz_resources:phlogiston_circuit"
    local TC = "sbz_chem:thorium_crystal"
    core.register_craft({
        output = Pebble_Enhancer,
        recipe = {
            { UC, UC, UC },
            { MB, PC, MB },
            { TC, TC, TC },
        },
    })
end
