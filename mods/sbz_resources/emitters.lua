local S = core.get_translator("sbz_resources")
local emitter = sbz_api.emitter

-- Emitter Node

local CORE_ITEMS = { "sbz_resources:core_dust", "sbz_resources:matter_dust", "sbz_resources:charged_particle" }

---@type sbz_api.EmitterBehavior
local emitter_behavior = {
    tool_required = true,
    hit = { sound = "mix_rubber_hit_noisy_gassy", gain = 0.3, pitch_min = 60, pitch_max = 100 },
    denied_message = S("Emitters can only be mined using tools or machines."),
    roll = function(ctx)
        if math.random(1, 10) == 1 then
            ctx.give("sbz_resources:raw_emittrium")
            if not ctx.is_fake then
                emitter.spawn_particles(ctx.pos, {
                    amount = 50,
                    texture = "raw_emittrium.png",
                })
                unlock_achievement(ctx.puncher:get_player_name(), "qid_obtain_emittrium")
            end
        else
            ctx.give(CORE_ITEMS[math.random(#CORE_ITEMS)])
            if not ctx.is_fake then unlock_achievement(ctx.puncher:get_player_name(), "qid_introduction") end
        end
    end,
}

emitter.register_node("sbz_resources:emitter", {
    description = S("Emitter"),
    tiles = { "emitter.png" },
    groups = { gravity = 25, unbreakable = 1, transparent = 1, not_in_creative_inventory = 1 },
    sounds = emitter.gassy_sounds(),
    drop = "",
    diggable = false,
}, emitter_behavior)

emitter.register_node("sbz_resources:movable_emitter", {
    description = S("Movable Emitter"),
    tiles = { "movable_emitter.png" },
    groups = { transparent = 1, matter = 1, level = 2 },
    sounds = emitter.gassy_sounds(),
}, emitter_behavior)

emitter.register_duplication_recipe("sbz_resources:movable_emitter")

emitter.register_particle_abm("Emitter Particles", "sbz_resources:emitter", {
    amount = 5,
    minvel = { x = -5, y = -5, z = -5 },
    maxvel = { x = 5, y = 5, z = 5 },
    minexptime = 30,
    maxexptime = 50,
    texture = "star.png",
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

-- THE CORE!!!
emitter.register_node("sbz_resources:the_core", {
    description = S("The Core"),
    sounds = sbz_audio.matter(),
    tiles = { "the_core.png" },
    groups = { gravity = 25, unbreakable = 1, not_in_creative_inventory = 1 },
    drop = "",
    diggable = false,
}, {
    tool_required = false,
    defer_delivery = true,
    on_hit = function(pos)
        core.sound_play(
            { name = "mix_weird_hit", gain = 0.5, pitch = math.random(50, 100) / 100 },
            { pos = pos, max_hear_distance = 4 }
        )
    end,
    roll = function(ctx)
        ctx.give(CORE_ITEMS[math.random(#CORE_ITEMS)])
    end,
    rare_drops = {
        {
            item = "sbz_runes:core_rune",
            chance = 10000000, -- 1/10m
            announce = function(player_name)
                core.chat_send_all("⌠ Crazy Rare Drop: " .. player_name .. " just dropped a Core Rune! ⌡")
            end,
        },
    },
    after = function(ctx)
        unlock_achievement(ctx.puncher:get_player_name(), "qid_introduction")
    end,
})

-- Core Particles
emitter.register_particle_abm("Core Particles", "sbz_resources:the_core", {
    amount = 1,
    minvel = { x = -0.5, y = -0.5, z = -0.5 },
    maxvel = { x = 0.5, y = 0.5, z = 0.5 },
    minexptime = 10,
    maxexptime = 20,
    texture = "core_particle.png",
})

mesecon.register_mvps_stopper("sbz_resources:the_core")
-- mesecon.register_mvps_stopper("sbz_resources:emitter") -- :3
