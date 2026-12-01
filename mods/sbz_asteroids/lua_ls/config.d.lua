---@meta _

---@class sbz_asteroids
---@field config sbz_asteroids.Config
sbz_asteroids = {}

---@class sbz_asteroids.Config
---@field targeting sbz_asteroids.Config.Targeting
---@field spawn sbz_asteroids.Config.Spawn
---@field entity sbz_asteroids.Config.Entity
---@field explosion sbz_asteroids.Config.Explosion
---@field flight sbz_asteroids.Config.Flight
---@field waypoint sbz_asteroids.Config.Waypoint
---@field player_collision sbz_asteroids.Config.PlayerCollision
---@field sounds sbz_asteroids.Config.Sounds
---@field natural_spawn sbz_asteroids.Config.NaturalSpawn
---@field attractor sbz_asteroids.Config.Attractor
---@field radar sbz_asteroids.Config.Radar
---@field maker sbz_asteroids.Config.Maker
---@field decay sbz_asteroids.Config.Decay

---@class sbz_asteroids.Config.Targeting
---@field player_search_radius number

---@class sbz_asteroids.Config.Spawn
---@field max_unloaded_time number
---@field protected_area_min vector
---@field protected_area_max vector
---@field rare_type string
---@field rare_chance_denominator number
---@field target_offset_min number
---@field target_offset_max number
---@field initial_speed number
---@field rotation_scale vector

---@class sbz_asteroids.Config.Entity
---@field visual_size { x: number, y: number }
---@field selectionbox number[]
---@field automatic_rotate number
---@field glow number
---@field physical boolean

---@class sbz_asteroids.Config.Explosion
---@field radius number
---@field strength number
---@field blast_option any
---@field default_core_node string
---@field replacement_attempts number
---@field knockback_radius number
---@field knockback_strength number
---@field knockback_upward_bias number
---@field protected_effect_divisor number
---@field particle_spawner sbz_asteroids.Config.ParticleSpawner
---@field burst_particles sbz_asteroids.Config.BurstParticles

---@class sbz_asteroids.Config.ParticleSpawner
---@field time number
---@field amount number
---@field radius number
---@field drag number
---@field glow number
---@field exptime { min: number, max: number }
---@field size { min: number, max: number }

---@class sbz_asteroids.Config.BurstParticles
---@field count number
---@field glow number
---@field expiry_min number
---@field expiry_random number
---@field size_min number
---@field size_random number
---@field velocity_min number
---@field velocity_random number
---@field drag vector

---@class sbz_asteroids.Config.Flight
---@field liquid_resistance_factor number
---@field node_check_radius number
---@field trail sbz_asteroids.Config.Trail

---@class sbz_asteroids.Config.Trail
---@field bounds vector
---@field velocity_range number
---@field drag number
---@field glow number
---@field exptime { min: number, max: number }
---@field size { min: number, max: number }

---@class sbz_asteroids.Config.Waypoint
---@field remove_after number
---@field distance number
---@field image string

---@class sbz_asteroids.Config.PlayerCollision
---@field radius number

---@class sbz_asteroids.Config.Sounds
---@field flight sbz_asteroids.Config.FlightSound
---@field explosion sbz_asteroids.Config.ExplosionSound

---@class sbz_asteroids.Config.FlightSound
---@field name string
---@field gain number
---@field fade number
---@field max_hear_distance number

---@class sbz_asteroids.Config.ExplosionSound
---@field name string
---@field gain number
---@field max_hear_distance number

---@class sbz_asteroids.Config.NaturalSpawn
---@field interval number Seconds between spawn rolls.
---@field chance number Chance that a roll spawns a asteroid.
---@field min_y number No spawns at or below this height.
---@field min_distance number Minimum distance from the chosen player.
---@field max_distance number Maximum distance from the chosen player.
---@field attempts integer Random offsets sampled per spawn.
---@field sample_range integer Half-extent of the sampled cube.

---@class sbz_asteroids.Config.Attractor
---@field radius number Objects within this radius are affected.
---@field default_magnitude number Pull strength applied to asteroids.
---@field effect_duration number Seconds the "attracted" effect lasts on players.
---@field particle_interval number Seconds between particle bursts per attractor.

---@class sbz_asteroids.Config.Radar
---@field scan_radius number
---@field idle_power number
---@field alert_power number
---@field trail_steps integer
---@field trail_steps_optimised integer
---@field trail_step_time number
---@field field_strength number
---@field alarm { name: string, gain: number, max_hear_distance: number }

---@class sbz_asteroids.Config.Maker
---@field power number
---@field power_holding number
---@field items_per_second integer
---@field min_size number
---@field max_size number
---@field launch_speed number

---@class sbz_asteroids.Config.Decay
---@field lifetime number
---@field interval number
---@field chance number
