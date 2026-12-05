local S = core.get_translator("sbz_bio")
local emitter = sbz_api.emitter

local COLORIUM_ITEMS = { "sbz_bio:colorium_sapling", "sbz_bio:colorium_tree", "sbz_bio:colorium_leaves" }

core.register_node(
    "sbz_bio:colorium_emitter",
    unifieddyes.def(emitter.node_def({
        ui_category = "machines",
        description = S("Colorium Emitter"),
        tiles = { "colorium_emitter.png" },
        groups = { unbreakable = 1, transparent = 1, matter = 1, level = 2 },
        sounds = {
            footstep = { name = "mix_choppy_rubber_step", gain = 0.5, pitch = 1.0, fade = 0.0 },
            dig = { name = "mix_choppy_rubber_hit", gain = 1.0, pitch = 0.5, fade = 0.0 },
            dug = { name = "mix_rubber_noise_hit_short", gain = 1.0, pitch = 0.8, fade = 0.0 },
            place = { name = "mix_choppy_rubber_place", gain = 1.0, pitch = 1.0, fade = 0.0 },
        },
    }, {
        tool_required = true,
        denied_sound = { name = "gen_colorium_emitter_denied" },
        denied_hear_distance = 32, -- engine default; this sound never had a custom range
        denied_message = S("Colorium Emitters can only be mined using tools or machines."),
        roll = function(ctx)
            ctx.give(COLORIUM_ITEMS[math.random(#COLORIUM_ITEMS)])
        end,
        rare_drops = {
            {
                item = "sbz_runes:halo_rune",
                chance = 10000000, -- 1/10m
                announce = function(player_name)
                    core.chat_send_all("⌠ " .. S("Crazy Rare Drop: @1 just dropped a Halo Rune!", player_name) .. " ⌡")
                end,
            },
        },
        after = function(ctx)
            if ctx.puncher:is_player() then unlock_achievement(ctx.puncher:get_player_name(), "qid_colorium_emitters") end
        end,
    }))
)

emitter.register_duplication_recipe("sbz_bio:colorium_emitter")
