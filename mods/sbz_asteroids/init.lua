sbz_asteroids = {}

local modpath = core.get_modpath("sbz_asteroids")

core.register_alias("sbz_meteorites:antineutronium", "sbz_asteroids:antineutronium")
core.register_alias("sbz_meteorites:emerging_meteorite", "sbz_asteroids:emerging_meteorite")
core.register_alias("sbz_meteorites:gravitational_attractor", "sbz_asteroids:gravitational_attractor")
core.register_alias("sbz_meteorites:gravitational_attractor_entity", "sbz_asteroids:gravitational_attractor_entity")
core.register_alias("sbz_meteorites:gravitational_repulsor", "sbz_asteroids:gravitational_repulsor")
core.register_alias("sbz_meteorites:meteoric_antimatter", "sbz_asteroids:meteoric_antimatter")
core.register_alias("sbz_meteorites:meteoric_emittrium", "sbz_asteroids:meteoric_emittrium")
core.register_alias("sbz_meteorites:meteoric_matter", "sbz_asteroids:meteoric_matter")
core.register_alias("sbz_meteorites:meteoric_metal", "sbz_asteroids:meteoric_metal")
core.register_alias("sbz_meteorites:meteorite", "sbz_asteroids:meteorite")
core.register_alias("sbz_meteorites:meteorite_maker", "sbz_asteroids:meteorite_maker")
core.register_alias("sbz_meteorites:meteorite_maker_off", "sbz_asteroids:meteorite_maker_off")
core.register_alias("sbz_meteorites:meteorite_maker_on", "sbz_asteroids:meteorite_maker_on")
core.register_alias("sbz_meteorites:meteorite_radar", "sbz_asteroids:meteorite_radar")
core.register_alias("sbz_meteorites:neutronium", "sbz_asteroids:neutronium")
core.register_alias("sbz_meteorites:restore_attractors_repulsors", "sbz_asteroids:restore_attractors_repulsors")

-- Order matters for registration to and use of the global table: sbz_asteroids
dofile(modpath .. "/config.lua") -- Set general attributes of asteroids
dofile(modpath .. "/asteroid_types.lua") -- Assign asteroid types by material
dofile(modpath .. "/explosion.lua") -- Dictate explosion behavior
dofile(modpath .. "/entity.lua") -- Register entity definitions
dofile(modpath .. "/player_collision.lua") -- Handle player collision with entity
dofile(modpath .. "/commands.lua") -- Admin/Debug commands (/spawn_asteroid <type>)
dofile(modpath .. "/objects.lua") -- Identify asteroid entities
dofile(modpath .. "/spawning.lua") -- Natural asteroid spawning
dofile(modpath .. "/nodes.lua") -- Meteoric nodes, neutronium and decay
dofile(modpath .. "/waypoints.lua") -- Waypoint HUD shown by the radar
dofile(modpath .. "/attractor.lua") -- Gravitational attractors/repulsors
dofile(modpath .. "/visualiser.lua") -- Asteroid radar
dofile(modpath .. "/asteroid_maker.lua") -- Asteroid maker machine
