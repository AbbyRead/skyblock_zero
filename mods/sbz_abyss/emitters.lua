local S = core.get_translator("sbz_abyss")

local function abyssal_core_interact(pos, node, puncher, itemstack, pointed_thing)
    if not pointed_thing then --this is on_punch instead, which doesn't use itemstack
        pointed_thing = itemstack
        itemstack = nil
    end

    itemstack = puncher:get_wielded_item()
    local tool_name = itemstack:get_name()

    local multi = core.get_item_group(tool_name, "core_drop_multi")
    local n = 1

    if not puncher then return end
    if not puncher:is_player() then return end
    if puncher:is_player() then unlock_achievement(puncher:get_player_name(), "qid_abyssal_core") end

    core.sound_play(
        { name = "mix_weird_hit", gain = 0.5, pitch = math.random(50, 100) / 100 },
        { pos = pos, max_hear_distance = 4 }
    )
    if multi and multi ~= 0 then n = multi end

    local drops = {}
    for _ = 1, n do
        local items = {
            "sbz_resources:core_dust",
            "sbz_resources:antimatter_dust",
            "sbz_resources:charged_particle",
            "sbz_abyss:muonium",
        }
        local item = items[math.random(#items)]
        --         no quests yet...
        --         unlock_achievement(puncher:get_player_name(), "qid_introduction")

        drops[item] = (drops[item] or 0) + 1
    end

    local inv = puncher:get_inventory()

    if inv then
        core.after(0, function() -- engine bug makes things weird... if you remove this, troubles may arise
            for item, count in pairs(drops) do
                local leftover = inv:add_item("main", ItemStack(item .. " " .. count))
                if not leftover:is_empty() then core.add_item(pos, leftover) end
            end
        end)
    end
end

local action = function(pos, _, puncher)
    local itemstack = puncher:get_wielded_item()
    local tool_name = itemstack:get_name()
    local can_extract_from_emitter = core.get_item_group(tool_name, "core_drop_multi") > 0
    if can_extract_from_emitter then
        core.sound_play({ name = "mix_rubber_hit_noisy_gassy" }, { pos = pos, max_hear_distance = 4 })
    else
        core.sound_play({ name = "foley_annoying_honk", gain = 0.8, pitch = 0.9 }, { pos = pos, max_hear_distance = 4 })
        if puncher.is_fake_player then return end
        sbz_api.displayDialogLine(puncher:get_player_name(), "Emitters can only be mined using tools or machines.")
        return
    end

    local count = 0
    for _ = 1, core.get_item_group(tool_name, "core_drop_multi") do
        if math.random(1, 3) == 1 then count = count + 1 end
    end

    if count > 0 then
        local leftover = puncher:get_inventory():add_item("main", ItemStack("sbz_abyss:muonium " .. count))
        if not leftover:is_empty() then core.add_item(pos, leftover) end
    end
end

core.register_node("sbz_abyss:the_abyssal_core", {
    description = S("The Abyssal Core"),
    sounds = sbz_audio.matter(),
    tiles = { "the_abyssal_core.png" },
    groups = { gravity = 25, unbreakable = 1, not_in_creative_inventory = 1 },
    drop = "",
    sunlight_propagates = true,
    paramtype = "light",
    light_source = 14,
    walkable = true,
    on_punch = abyssal_core_interact,
    on_rightclick = abyssal_core_interact,
    diggable = false,
})

mesecon.register_mvps_stopper("sbz_abyss:the_abyssal_core")

core.register_node("sbz_abyss:movable_muonium_emitter", {
    ui_category = { "nodes", "weird" },
    description = S("Movable Muonium Emitter"),
    tiles = { "movable_muonium_emitter.png" },
    groups = { transparent = 1, matter = 1, level = 2 },
    sounds = {
        footstep = { name = "mix_gassy_quack_hit", gain = 0.2, pitch = 0.5, fade = 0.0 },
        dug = { name = "gen_fried_noise_explode", gain = 1.0, pitch = 1.0, fade = 0.0 },
        place = { name = "mix_gassy_quack_hit", gain = 1.0, pitch = 1.0, fade = 0.0 },
    },
    sunlight_propagates = true,
    paramtype = "light",
    light_source = 14,
    walkable = true,
    on_punch = action,
    on_rightclick = action,
})
