-- sbz_api.sounds is gone.  Replace with sbz_audio wherever used.
sbz_audio = {}

---@param sound_name string Name of the registered sound to play.
---@param play_params? table Extra parameters passed to core.sound_play (e.g. object, pos, max_hear_distance).
---@param spec_params? table Extra sound spec fields (gain, gain_min, gain_max, fade, pitch_min, pitch_max).
function sbz_audio.sound_play_natural(sound_name, play_params, spec_params)
    if not sound_name or sound_name == "" then return end

    play_params = play_params or {}
    spec_params = spec_params or {}

    local pitch_min = spec_params.pitch_min or 90
    local pitch_max = spec_params.pitch_max or 110
    local sound_pitch = math.random(pitch_min, pitch_max) / 100

    local base_gain = spec_params.gain or 0.5
    local gain_min = spec_params.gain_min or 80 -- percent of base_gain
    local gain_max = spec_params.gain_max or 120 -- percent of base_gain
    local sound_gain = base_gain * (math.random(gain_min, gain_max) / 100)

    local spec = {
        name = sound_name,
        gain = sound_gain,
        pitch = sound_pitch,
        fade = spec_params.fade or 3.0,
    }

    local params = {
        object = play_params.object,
        pos = play_params.pos,
        max_hear_distance = play_params.max_hear_distance or 8,
    }

    return core.sound_play(spec, params)
end

---@type table<sbz_audio.QueueKey, sbz_audio.StaggerQueue>
local stagger_queues = {}

---@type table
local all_listeners = {}

-- Active sounds tracked per queue key.
local active_staggered_sounds = {}

-- Audio overlap settings.
local SOUND_FADE_STEP = 4
local DEFAULT_SOUND_DURATION = 1

-- Recalculate the gain of active sounds for a queue.
local function update_staggered_sound_gains(queue_key, now)
    local voices = active_staggered_sounds[queue_key] or {}

    -- Remove sounds that should have finished.
    for i = #voices, 1, -1 do
        if voices[i].ends_at <= now then
            table.remove(voices, i)
        end
    end

    local count = #voices

    -- Adjust the volume of every remaining sound.
    for _, voice in ipairs(voices) do
        local target = voice.base_gain / math.sqrt(count)

        if math.abs(target - voice.current_gain) > 0.001 then
            local step = target > voice.current_gain
                and SOUND_FADE_STEP
                or -SOUND_FADE_STEP

            pcall(core.sound_fade, voice.handle, step, target)
            voice.current_gain = target
        end
    end

    active_staggered_sounds[queue_key] = count > 0 and voices or nil

    return voices
end

---Schedule a sound with staggered playback.
---<br>
---Sounds sharing a queue key are played sequentially,
---with the specified interval between their start times.
---Overlapping sounds sharing a queue key have their gains
---scaled according to the square root of the overlap count.
---
---@param sound string
---@param params table|nil
---@param interval number|nil
---@param queue_key sbz_audio.QueueKey|nil
---@param ephemeral boolean|nil
---@param sound_duration number|nil Expected sound duration in seconds; defaults to 1.
function sbz_audio.sound_stagger(sound, params, interval, queue_key, ephemeral, sound_duration)
    params = params or {}
    interval = interval or 0.1
    sound_duration = sound_duration or DEFAULT_SOUND_DURATION

    assert(type(interval) == "number" and interval >= 0, "interval must be a non-negative number")
    assert(type(sound_duration) == "number" and sound_duration > 0, "sound_duration must be a positive number")

    -- Default to a separate queue for each player.
    -- Sounds without a to_player share one global queue.
    if queue_key == nil then queue_key = params.to_player or all_listeners end

    local now = core.get_us_time()
    local queue = stagger_queues[queue_key]

    if not queue then
        queue = {
            next_at = now,
            generation = 0,
        }
        stagger_queues[queue_key] = queue
    end

    -- Reserve the next available playback slot.
    local play_at = math.max(now, queue.next_at)
    queue.next_at = play_at + interval * 1000000

    queue.generation = queue.generation + 1
    local generation = queue.generation

    local delay = (play_at - now) / 1000000

    core.after(delay, function()
        local now = core.get_us_time()

        -- Update existing sounds before starting the new one.
        local voices = update_staggered_sound_gains(queue_key, now)

        local base_gain = params.gain or 1
        local overlap_count = #voices + 1

        -- Copy the parameters so the caller's table remains unchanged.
        local sound_params = {}
        for k, v in pairs(params) do
            sound_params[k] = v
        end

        -- Scale the new sound's gain according to the overlap count.
        sound_params.gain = base_gain / math.sqrt(overlap_count)

        local ok, handle = pcall(core.sound_play, sound, sound_params, ephemeral)

        if not ok then
            core.log("error", "[sbz_audio] sound_stagger: " .. tostring(handle))
        elseif handle then
            local pitch = params.pitch or 1
            local duration = sound_duration / pitch

            table.insert(voices, {
                handle = handle,
                base_gain = base_gain,
                current_gain = sound_params.gain,
                ends_at = now + duration * 1000000,
            })

            active_staggered_sounds[queue_key] = voices

            -- Update the volume of all overlapping sounds.
            update_staggered_sound_gains(queue_key, now)

            -- Restore remaining sounds when this one should finish.
            core.after(duration, function()
                update_staggered_sound_gains(queue_key, core.get_us_time())
            end)
        end

        -- Remove the queue once its last scheduled sound has played.
        if stagger_queues[queue_key] == queue and queue.generation == generation then
            stagger_queues[queue_key] = nil
        end
    end)

    return delay
end

-- Use as a template (include fade if needed on any)
function sbz_audio.blank()
    local sounds = {
        footstep = { name = "", gain = 0.2, pitch = 1.0 },
        dig = { name = "", gain = 0.8, pitch = 1.0 },
        dug = { name = "", gain = 1.0, pitch = 1.0 },
        place = { name = "", gain = 0.8, pitch = 1.0 },
    }
    return sounds
end

function sbz_audio.machine()
    local sounds = {
        footstep = { name = "mix_thunk_slightly_metallic", gain = 0.2, pitch = 0.5 },
        dig = { name = "mix_metal_cabinet_hit", gain = 0.8, pitch = 1.0 },
        dug = { name = "mix_machine_dug", gain = 1.0, pitch = 0.8 },
        place = { name = "mix_metal_cabinet_place", gain = 1.0, pitch = 1.0 },
    }
    return sounds
end

function sbz_audio.matter()
    local sounds = {
        footstep = { name = "mix_choppy_rubber_step", gain = 0.1, pitch = 0.5 },
        dig = { name = "foley_matter_hit_thunky", gain = 0.8, pitch = 0.8 },
        dug = { name = "mix_matter_dug", gain = 1.0, pitch = 1.0 },
        place = { name = "mix_matter_hit_weird", gain = 0.8, pitch = 1.0 },
    }
    return sounds
end

function sbz_audio.dirt()
    local sounds = {
        footstep = { name = "mix_dirt_step", gain = 0.2, pitch = 0.8 },
        dig = { name = "mix_dirt_dig", gain = 0.6, pitch = 1.1 },
        dug = { name = "mix_dirt_dug", gain = 1.0, pitch = 0.9 },
        place = { name = "mix_dirt_dig", gain = 0.6, pitch = 0.8 },
    }
    return sounds
end

function sbz_audio.antimatter()
    local sounds = {
        footstep = { name = "foley_antimatter_hum", gain = 0.2, pitch = 0.8 },
        dig = { name = "foley_antimatter_hit", gain = 0.8, pitch = 1.0 },
        dug = { name = "foley_antimatter_dug", gain = 1.0, pitch = 1.0 },
        place = { name = "foley_antimatter_step", gain = 0.6, pitch = 1.0 },
    }
    return sounds
end

function sbz_audio.wood_planks()
    local sounds = {
        footstep = { name = "gen_wump_wood", gain = 0.3, pitch = 0.9 },
        dig = { name = "foley_wood_thud_shallow", gain = 0.6, pitch = 0.8 },
        dug = { name = "mix_wood_chop", gain = 1.0, pitch = 0.75 },
        place = { name = "foley_wood_thud_thick", gain = 0.5, pitch = 1.0 },
    }
    return sounds
end

function sbz_audio.wood_solid()
    local sounds = {
        footstep = { name = "mix_choppy_rubber_step", gain = 0.2, pitch = 0.8 },
        dig = { name = "mix_matter_hit_weird", gain = 0.8, pitch = 1.2 },
        dug = { name = "mix_wood_chop", gain = 0.8, pitch = 0.9 },
        place = { name = "foley_wood_thud_thick", gain = 1.0, pitch = 0.6 },
    }
    return sounds
end

function sbz_audio.leaves()
    local sounds = {
        footstep = { name = "foley_leaf_step", gain = 0.1, pitch = 0.8 },
        dig = { name = "foley_leaf_step", gain = 0.2, pitch = 0.5 },
        dug = { name = "foley_leaf_step", gain = 0.3, pitch = 0.9 },
        place = { name = "foley_leaf_step", gain = 0.4, pitch = 0.8 },
    }
    return sounds
end

function sbz_audio.glass()
    local sounds = {
        footstep = { name = "foley_matter_hit_light", gain = 0.1, pitch = 1.1 },
        dig = { name = "gen_soft_glass_bump", gain = 0.8, pitch = 1.2 },
        dug = { name = "mix_ambiguous_hard_hit", gain = 1.0, pitch = 0.8 },
        place = { name = "mix_ambiguous_hard_hit", gain = 0.8, pitch = 1.2 },
    }
    return sounds
end

function sbz_audio.snow()
    local sounds = {
        footstep = { name = "gen_snow_crunch_abrupt", gain = 0.2, pitch = 1.0 },
        dig = { name = "foley_snow_hit", gain = 0.5, pitch = 1.0 },
        dug = { name = "mix_soft_harsh_explosion", gain = 1.0, pitch = 0.6 },
        place = { name = "gen_snow_crunch_slow", gain = 0.8, pitch = 0.5 },
    }
    return sounds
end

function sbz_audio.ice()
    local sounds = {
        footstep = { name = "foley_solid_step_soft", gain = 0.2, pitch = 1.0 },
        dig = { name = "gen_ice_chip", gain = 0.8, pitch = 1.0 },
        dug = { name = "gen_ice_break", gain = 1.0, pitch = 1.0 },
        place = { name = "foley_ambiguous_solid_hit", gain = 0.7, pitch = 1.0 },
    }
    return sounds
end

function sbz_audio.sand()
    local sounds = {
        footstep = { name = "gen_sand_generic", gain = 0.1, pitch = 0.8 },
        dig = { name = "gen_sand_generic_hit", gain = 0.2, pitch = 0.6 },
        dug = { name = "gen_sand_smoothed", gain = 0.5, pitch = 0.8 },
        place = { name = "gen_sand_generic_hit", gain = 0.2, pitch = 0.8 },
    }
    return sounds
end

-- Global default node sounds
core.register_on_mods_loaded(function()
    local fallback_place_failed = { name = "gen_error_fart", gain = 0.7, pitch = 1.0 }
    local fallback_fall = { name = "gen_pew_slow_fall", gain = 0.3, pitch = 1.1 }
    for name, def in pairs(core.registered_nodes) do
        local s = def.sounds or {}
        if not s.place_failed or not s.fall then
            core.override_item(name, {
                sounds = table.override(table.copy(s), {
                    place_failed = s.place_failed or fallback_place_failed,
                    fall = s.fall or fallback_fall,
                }),
            })
        end
    end
end)
--[[ (not currently working as intended, so leaving it out for now)
-- Sounds triggered by chat
core.register_on_chat_message(
    function(name, message)
        -- Yo, you write a lot, cuz.
        if #message >= 450 then -- 500 characters is the server-specified default maximum
            core.sound_play("paperflip2", { gain = 0.7, to_player = name })
            return
        end

        if message:find("[!]+") then
            core.sound_play("gen_chat_exclamation", { gain = 0.7, to_player = name })
        elseif message:find("[?]+") then
            core.sound_play("gen_chat_question", { gain = 0.7, to_player = name })
        elseif message:find("DM from ") then
            core.sound_play("gen_chat_pm_send", { gain = 0.7, to_player = name })
        else
            core.sound_play("gen_chat_generic", { gain = 0.7, to_player = name })
        end
    end
)
 ]]
