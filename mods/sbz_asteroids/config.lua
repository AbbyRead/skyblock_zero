sbz_asteroids.config = {
    targeting = {
        player_search_radius = 200,
    },

    spawn = {
        -- Asteroids are removed if unloaded for longer than this.
        max_unloaded_time = 600,

        -- Area where rare asteroids cannot spawn.
        protected_area_min = vector.new(-100, -100, -100),
        protected_area_max = vector.new(100, 100, 100),

        -- Rare asteroid selection.
        rare_type = "strange_blob",
        rare_chance_denominator = 20,

        -- Initial trajectory.
        target_offset_min = -48,
        target_offset_max = 48,
        initial_speed = 1.5,

        -- Random initial rotation, multiplied by pi.
        rotation_scale = vector.new(2, 1, 2),
    },

    entity = {
        visual_size = { x = 2, y = 2 },
        selectionbox = { -1, -1, -1, 1, 1, 1 },
        automatic_rotate = 0.2,
        glow = 14,
        physical = false,
    },

    explosion = {
        radius = 8,
        strength = 0.9,
        -- Passed as the third argument to sbz_api.explode.
        blast_option = false,

        default_core_node = "sbz_asteroids:neutronium",
        replacement_attempts = 16,

        knockback_radius = 16,
        knockback_strength = 0.5,
        knockback_upward_bias = 0.5,

        -- Protected explosions have their particle counts reduced by this factor.
        protected_effect_divisor = 5,

        particle_spawner = {
            time = 0.1,
            amount = 2000,
            radius = 1,
            drag = 0.2,
            glow = 14,
            exptime = { min = 2, max = 5 },
            size = { min = 3, max = 6 },
        },

        burst_particles = {
            count = 500,
            glow = 14,
            expiry_min = 2,
            expiry_random = 3,
            size_min = 3,
            size_random = 3,
            velocity_min = 5,
            velocity_random = 1,
            drag = vector.new(0.2, 0.2, 0.2),
        },
    },

    flight = {
        -- Resistance applied when passing through liquids.
        liquid_resistance_factor = 0.0625,

        -- Number of nodes checked in each direction around the asteroid.
        node_check_radius = 1,

        trail = {
            bounds = vector.new(1, 1, 1),
            velocity_range = 0.5,
            drag = 0.2,
            glow = 14,
            exptime = { min = 10, max = 20 },
            size = { min = 2, max = 4 },
        },
    },

    waypoint = {
        remove_after = 2,
        distance = 10,
        image = "visualiser_trail.png^[verticalframe:3:0",
    },

    player_collision = {
        radius = 1,
    },

    sounds = {
        flight = {
            name = "rocket-loop-99748",
            gain = 0.15,
            fade = 0.1,
            max_hear_distance = 100,
        },

        explosion = {
            name = "distant-explosion-47562",
            gain = 0.4,
            max_hear_distance = 300,
        },
    },

    natural_spawn = {
        -- Seconds between spawn rolls.
        interval = 120,
        -- Chance that a roll spawns a asteroid.
        chance = 0.25,
        -- No spawns at or below this height.
        min_y = -300,
        -- Spawn distance from the chosen player.
        min_distance = 80,
        max_distance = 100,
        -- Random offsets sampled per spawn.
        attempts = 256,
        -- Offsets are sampled from a cube with this half-extent.
        sample_range = 100,
    },

    attractor = {
        -- Objects within this radius are affected.
        radius = 200,
        -- Pull strength applied to asteroids.
        default_magnitude = 256,
        -- Seconds the "attracted" effect lasts on players.
        effect_duration = 2,
        -- Seconds between particle bursts per attractor.
        particle_interval = 1,
    },

    radar = {
        scan_radius = 150,
        idle_power = 10,
        alert_power = 40,

        -- Predicted trajectory.
        trail_steps = 500,
        trail_steps_optimised = 3,
        trail_step_time = 0.2,
        field_strength = 51.2,

        alarm = {
            name = "alarm",
            gain = 0.7,
            max_hear_distance = 64,
        },
    },

    maker = {
        power = 800,
        power_holding = 80,
        items_per_second = 30,
        -- Visual size of the emerging asteroid.
        min_size = 0.3,
        max_size = 2,
        -- Speed of a finished asteroid along the maker's facing. 0 = stationary.
        launch_speed = 0,
    },

    decay = {
        -- Seconds after which asteroid nodes disappear.
        lifetime = 3 * 3600,
        interval = 60,
        chance = 6,
    },
}
