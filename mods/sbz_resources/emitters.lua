local S = core.get_translator("sbz_resources")

local last_hit_time = {}

local function play_varied_hit(pos, player, sound_name, base_gain, max_hear_distance)
    local key = (player and player:is_player() and player:get_player_name() or "world")
        .. ":" .. core.pos_to_string(pos)
    local now = core.get_us_time() / 1e6
    if last_hit_time[key] and (now - last_hit_time[key]) < 0.12 then
        return
    end
    last_hit_time[key] = now

    sbz_audio.sound_play_natural(
        sound_name,
        { pos = pos, max_hear_distance = max_hear_distance or 4 },
        {
            gain = base_gain or 0.5,
            gain_min = 75,
            gain_max = 125,
            pitch_min = 60,
            pitch_max = 100,
            fade = 0.0,
        }
    )
end

-- Emitter Node

local action = function(pos, _, puncher)
    local itemstack = puncher:get_wielded_item()
    local tool_name = itemstack:get_name()
    local can_extract_from_emitter = core.get_item_group(tool_name, "core_drop_multi") > 0
    if can_extract_from_emitter then
        play_varied_hit(pos, puncher, "mix_rubber_hit_noisy_gassy", 0.3, 4)
    else
        core.sound_play({ name = "foley_annoying_honk", gain = 0.8, pitch = 0.9 }, { pos = pos, max_hear_distance = 4 })
        if puncher.is_fake_player then return end
        sbz_api.displayDialogLine(puncher:get_player_name(), S("Emitters can only be mined using tools or machines."))
        return
    end

    local drops = {}
    for _ = 1, core.get_item_group(tool_name, "core_drop_multi") do
        local item
        if math.random(1, 10) == 1 then
            item = "sbz_resources:raw_emittrium"
            if not puncher.is_fake_player then
                core.add_particlespawner({
                    amount = 50,
                    time = 1,
                    minpos = { x = pos.x - 0.5, y = pos.y - 0.5, z = pos.z - 0.5 },
                    maxpos = { x = pos.x + 0.5, y = pos.y + 0.5, z = pos.z + 0.5 },
                    minvel = { x = -1, y = -1, z = -1 },
                    maxvel = { x = 1, y = 1, z = 1 },
                    minacc = { x = 0, y = 0, z = 0 },
                    maxacc = { x = 0, y = 0, z = 0 },
                    minexptime = 3,
                    maxexptime = 5,
                    minsize = 0.5,
                    maxsize = 1.0,
                    collisiondetection = false,
                    vertical = false,
                    texture = "raw_emittrium.png",
                    glow = 10,
                })
                unlock_achievement(puncher:get_player_name(), "qid_obtain_emittrium")
            end
        else
            local items = { "sbz_resources:core_dust", "sbz_resources:matter_dust", "sbz_resources:charged_particle" }
            item = items[math.random(#items)]
            if not puncher.is_fake_player then unlock_achievement(puncher:get_player_name(), "qid_introduction") end
        end
        drops[item] = (drops[item] or 0) + 1
    end

    local inv = puncher:get_inventory()
    if inv then
        for item, count in pairs(drops) do
            local leftover = inv:add_item("main", ItemStack(item .. " " .. count))
            if not leftover:is_empty() then core.add_item(pos, leftover) end
        end
    end
end

core.register_node("sbz_resources:emitter", {
    description = S("Emitter"),
    tiles = { "emitter.png" },
    groups = { gravity = 25, unbreakable = 1, transparent = 1, not_in_creative_inventory = 1 },
    sounds = {
        footstep = { name = "mix_gassy_quack_hit", gain = 0.2, pitch = 0.5, fade = 0.0 },
        dug = { name = "gen_fried_noise_explode", gain = 1.0, pitch = 1.0, fade = 0.0 },
        place = { name = "mix_gassy_quack_hit", gain = 1.0, pitch = 1.0, fade = 0.0 },
    },
    drop = "",
    sunlight_propagates = true,
    paramtype = "light",
    light_source = 14,
    walkable = true,
    on_punch = action,
    on_rightclick = action,
    diggable = false,
})

core.register_node("sbz_resources:movable_emitter", {
    description = S("Movable Emitter"),
    tiles = { "movable_emitter.png" },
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

do -- Movable Emitter duplication recipe scope
    local ME = "sbz_resources:movable_emitter"
    local amount = 2
    local Ph = "sbz_resources:phlogiston"
    core.register_craft({
        output = ME .. " " .. tostring(amount),
        recipe = {
            { Ph, Ph, Ph },
            { Ph, ME, Ph },
            { Ph, Ph, Ph },
        },
    })
end

core.register_abm({
    label = "Emitter Particles",
    nodenames = { "sbz_resources:emitter" },
    interval = 1,
    chance = 1,
    action = function(pos, node, active_object_count, active_object_count_wider)
        core.add_particlespawner({
            amount = 5,
            time = 1,
            minpos = { x = pos.x - 0.5, y = pos.y - 0.5, z = pos.z - 0.5 },
            maxpos = { x = pos.x + 0.5, y = pos.y + 0.5, z = pos.z + 0.5 },
            minvel = { x = -5, y = -5, z = -5 },
            maxvel = { x = 5, y = 5, z = 5 },
            minacc = { x = 0, y = 0, z = 0 },
            maxacc = { x = 0, y = 0, z = 0 },
            minexptime = 30,
            maxexptime = 50,
            minsize = 0.5,
            maxsize = 1.0,
            collisiondetection = false,
            vertical = false,
            texture = "star.png",
            glow = 10,
        })
    end,
})

-- Emitter Resources
core.register_craftitem("sbz_resources:raw_emittrium", {
    description = S("Raw Emittrium"),
    inventory_image = "raw_emittrium.png",
    stack_max = 256,
})

sbz_ui.register_craft({
    output = "sbz_resources:raw_emittrium",
    type = "punching",
    items = {
        "sbz_resources:emitter",
    },
})

-- THE CORE!!! interaction...
local function core_interact(pos, node, puncher, itemstack, pointed_thing)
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

    core.sound_play(
        { name = "mix_weird_hit", gain = 0.5, pitch = math.random(50, 100) / 100 },
        { pos = pos, max_hear_distance = 4 }
    )
    if multi and multi ~= 0 then n = multi end

    local drops = {}
    local rune_count = 0

    for _ = 1, n do
        local items = { "sbz_resources:core_dust", "sbz_resources:matter_dust", "sbz_resources:charged_particle" }
        local item = items[math.random(#items)]
        drops[item] = (drops[item] or 0) + 1

        if math.random(1, 10000000) == 1 then -- 1/10m
            rune_count = rune_count + 1
        end
    end

    unlock_achievement(puncher:get_player_name(), "qid_introduction")

    local inv = puncher:get_inventory()

    if inv then
        core.after(0, function() -- engine bug makes things weird... if you remove this, troubles may arise
            for item, count in pairs(drops) do
                local leftover = inv:add_item("main", ItemStack(item .. " " .. count))
                if not leftover:is_empty() then core.add_item(pos, leftover) end
            end

            if rune_count > 0 then
                local rune_leftover = inv:add_item("main", ItemStack("sbz_runes:core_rune " .. rune_count))

                if not rune_leftover:is_empty() then core.add_item(pos, rune_leftover) end

                core.chat_send_all(
                    "⌠ Crazy Rare Drop: " .. puncher:get_player_name() .. " just dropped a Core Rune! ⌡"
                )
            end
        end)
    end
end

-- THE CORE!!!
core.register_node("sbz_resources:the_core", {
    description = S("The Core"),
    sounds = sbz_audio.matter(),
    tiles = { "the_core.png" },
    groups = { gravity = 25, unbreakable = 1, not_in_creative_inventory = 1 },
    drop = "",
    sunlight_propagates = true,
    paramtype = "light",
    light_source = 14,
    walkable = true,
    on_punch = core_interact,
    on_rightclick = core_interact,
    diggable = false,
})

-- Core Particles
core.register_abm({
    label = "Core Particles",
    nodenames = { "sbz_resources:the_core" },
    interval = 1,
    chance = 1,
    action = function(pos, node, active_object_count, active_object_count_wider)
        core.add_particlespawner({
            amount = 1,
            time = 1,
            minpos = { x = pos.x - 0.5, y = pos.y - 0.5, z = pos.z - 0.5 },
            maxpos = { x = pos.x + 0.5, y = pos.y + 0.5, z = pos.z + 0.5 },
            minvel = { x = -0.5, y = -0.5, z = -0.5 },
            maxvel = { x = 0.5, y = 0.5, z = 0.5 },
            minacc = { x = 0, y = 0, z = 0 },
            maxacc = { x = 0, y = 0, z = 0 },
            minexptime = 10,
            maxexptime = 20,
            minsize = 0.5,
            maxsize = 1.0,
            collisiondetection = false,
            vertical = false,
            texture = "core_particle.png",
            glow = 10,
        })
    end,
})

mesecon.register_mvps_stopper("sbz_resources:the_core")
-- mesecon.register_mvps_stopper("sbz_resources:emitter") -- :3
