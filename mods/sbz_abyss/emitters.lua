local S = core.get_translator("sbz_abyss")
local emitter = sbz_api.emitter

local ABYSS_HIT_PITCH = { pitch_min = 85, pitch_max = 115 }

local ABYSSAL_CORE_ITEMS = {
    "sbz_resources:core_dust",
    "sbz_resources:antimatter_dust",
    "sbz_resources:charged_particle",
    "sbz_abyss:muonium",
}

emitter.register_node("sbz_abyss:the_abyssal_core", {
    description = S("The Abyssal Core"),
    sounds = sbz_audio.matter(),
    tiles = { "the_abyssal_core.png" },
    groups = { gravity = 25, unbreakable = 1, not_in_creative_inventory = 1 },
    drop = "",
    diggable = false,
}, {
    tool_required = false,
    defer_delivery = true,
    hit = {
        sound = "mix_weird_hit",
        gain = 0.5,
        max_hear_distance = 4,
        pitch_min = ABYSS_HIT_PITCH.pitch_min,
        pitch_max = ABYSS_HIT_PITCH.pitch_max,
    },
    roll = function(ctx)
        -- no quests yet...
        ctx.give(ABYSSAL_CORE_ITEMS[math.random(#ABYSSAL_CORE_ITEMS)])
    end,
    after = function(ctx)
        unlock_achievement(ctx.puncher:get_player_name(), "qid_abyssal_core")
    end,
})

mesecon.register_mvps_stopper("sbz_abyss:the_abyssal_core")

emitter.register_node("sbz_abyss:movable_muonium_emitter", {
    ui_category = { "nodes", "weird" },
    description = S("Movable Muonium Emitter"),
    tiles = { "movable_muonium_emitter.png" },
    groups = { transparent = 1, matter = 1, level = 2 },
    sounds = emitter.gassy_sounds(),
}, {
    tool_required = true,
    hit = {
        sound = "mix_rubber_hit_noisy_gassy",
        gain = 0.5,
        max_hear_distance = 4,
        pitch_min = ABYSS_HIT_PITCH.pitch_min,
        pitch_max = ABYSS_HIT_PITCH.pitch_max,
    },
    denied_message = "Emitters can only be mined using tools or machines.",
    -- one in three chance per drill level to get a muonium
    roll = function(ctx)
        if math.random(1, 3) == 1 then ctx.give("sbz_abyss:muonium") end
    end,
})
