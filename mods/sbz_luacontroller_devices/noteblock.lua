-- This time i wrote it myself, did not look at digistuff imlementation
-- I assume the only thing that was in digistuff was the on_logic_send, so that part i re-implemented

-- Position is intentionally not allowed to be set, to encourage building multiple note blocks

local S = core.get_translator("sbz_luacontroller_devices")

local max_max_hear_distance = 16
local max_sound_action_limit = 128

core.register_node("sbz_luacontroller_devices:noteblock", {
    description = S("Note Block"),
    info_extra = S("Plays sounds, fully capable of blowing your ears off :>"),
    tiles = {
        "luac_noteblock_top.png",
        "luac_noteblock_top.png",
        "luac_noteblock_side.png",
        "luac_noteblock_side.png",
        "luac_noteblock_side.png",
        "luac_noteblock_front.png",
    },
    paramtype2 = "4dir",
    groups = { matter = 1, ui_luacs = 1 },
    _luacomm_receive = function(pos, msg, _)
        if type(msg) ~= "table" then return end

        local meta = core.get_meta(pos)
        local sound_actions = meta:get_int("sound_actions")

        local t = meta:get_int("sound_action_time")
        if t ~= os.time() then -- reset sound_actions every second
            meta:set_int("sound_actions", 0)
            sound_actions = 0

            meta:set_int("sound_action_time", os.time())
        end

        meta:set_string("infotext", (S("Sound actions: ") .. "%s/%s"):format(sound_actions, max_sound_action_limit))

        for _, cmd in ipairs(msg) do
            if sound_actions > max_sound_action_limit then return end
            if type(cmd) ~= "table" then return end

            local name = cmd.name
            if type(name) ~= "string" then return end

            local gain, pitch, fade_in, start_time, max_hear_distance =
                cmd.gain, cmd.pitch, cmd.fade, cmd.start_time, cmd.max_hear_distance

            if gain and type(gain) ~= "number" then return end
            if (gain or 0) < 0 then return end -- "must be non-negative" - docs

            if pitch and type(pitch) ~= "number" then return end
            if (pitch or 0) < 0 then return end -- "must be positive" - docs

            if fade_in and type(fade_in) ~= "number" then return end
            if start_time and type(start_time) ~= "number" then return end
            if max_hear_distance and type(max_hear_distance) ~= "number" then return end

            -- i sure hope nobody is confused!
            max_hear_distance = max_hear_distance or max_max_hear_distance
            max_hear_distance = math.min(max_max_hear_distance, math.abs(max_hear_distance))

            local fades, sound_length = cmd.fades, cmd.sound_length

            if fades and type(fades) ~= "table" then return end
            if fades and #fades == 0 then return end

            if fades then
                for _, fade in ipairs(fades) do
                    if type(fade) ~= "table" then return end
                    if type(fade.start) ~= "number" then return end
                    if type(fade.gain) ~= "number" then return end
                end
                if sound_actions + #fades > max_sound_action_limit then return end
            end

            if sound_length and type(sound_length) ~= "number" then return end

            local ephemeral = not (fades or sound_length)

            local id = core.sound_play(name, {
                gain = gain,
                pitch = pitch,
                fade = fade_in,

                start_time = start_time,
                max_hear_distance = max_hear_distance,

                pos = pos,
            }, ephemeral)
            sound_actions = sound_actions + 1

            if sound_length then
                core.after(sound_length, core.sound_stop, id)
                sound_actions = sound_actions + 1
            end
            if fades then
                for _, fade in ipairs(fades) do
                    core.after(fade.start, core.sound_fade, id, fade.step, fade.gain)
                    sound_actions = sound_actions + 1
                end
            end

            meta:set_int("sound_actions", sound_actions)
            meta:set_string("infotext", ("Sound actions: %s/%s"):format(sound_actions, max_sound_action_limit))
        end
    end,
})

do
    core.register_craft({
        output = "sbz_luacontroller_devices:noteblock",
        recipe = {
            { "sbz_chem:silicon_ingot", "sbz_chem:silicon_ingot", "sbz_chem:silicon_ingot" },
            { "sbz_resources:lua_chip", "sbz_resources:warp_crystal", "sbz_resources:lua_chip" },
            { "sbz_chem:silicon_ingot", "sbz_chem:silicon_ingot", "sbz_chem:silicon_ingot" },
        },
    })
end
