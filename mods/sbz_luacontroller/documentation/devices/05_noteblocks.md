# Note Blocks
Note blocks allow your luacontroller to make sounds

```lua
-- If you mess up the types, the noteblock will be silent

luacomm_send(links.noteblock, {
    {
        name = 'saw', -- can be any sound name, must NOT end in ".ogg"

        -- Specifies volume (1.0 = 100%)
        -- Must be positive
        -- Optional, defaults to 1
        gain = 1.5,

        -- Applies a pitch-shift to the sound
        -- Each factor of 2.0 results in a pitch-shift of +12 semitones (from luanti documentation)
        -- Optional, defaults to 1
        pitch = 0.5, 

        -- Fades in the sound, with this value in gain per second until gain is reached (from luanti docs)
        -- Optional, defaults to 0
        fade = .5,

        -- Optional, starts the sound with an offset
        start_time = 0,

        -- Optional, defaults to 16
        -- Maximum is 16
        max_hear_distance = 5,

        -- Optional, Specifies multiple fades
        -- You should use the `fade` option if you want fade-in
        -- Due to how luanti works, the timings will be inaccurate
        fades = {
            {
                start = .5, -- When to start the fade (in seconds)
                step = .2, -- The gain change per second
                gain = 1.2, -- The gain that is reached
            },
            -- You can have multiple fades
        },

        -- Optional, stops the sound after that time
        -- Due to how luanti works, the timing it will be inaccurate
        sound_length = .5,
    },
    -- You can have multiple sounds at once

    -- The note block forgets about the sound after firing it (doesn't mean luanti does)
})
```

*If you are testing the noteblock, make sure you have sounds enabled.*

# The limits
- Maximum hear distance is 16 nodes
- Maximum sound action limit per second is 128
    - The infotext gets updated when you send something to the noteblock
    - Each sound is a sound action
    - Each sound stop is a sound action (so using the `sound_length` parameter, without any fades would be two sound actions)
    - Each fade is a sound action
- You cannot specify the position of the sound, so you will have to have multiple noteblocks if you want to do that  



List of some useful sounds (there are more):
- `saw`
- `sine`
- `square`
- `triangle`
- `noise`
- `pulse5`
- `pulse10`
- `pulse15`
- `pulse20`
- `pulse25`
- `pulse30`
- `pulse35`
- `pulse40`
- `pulse45`
