sbz_meteorites = {}

local modpath = core.get_modpath("sbz_meteorites")

-- Order matters for registration to and use of the global table: sbz_meteorites
dofile(modpath .. "/config.lua") -- Set general attributes of meteorites
dofile(modpath .. "/meteorite_types.lua") -- Assign meteorite types by material
dofile(modpath .. "/explosion.lua") -- Dictate explosion behavior
dofile(modpath .. "/entity.lua") -- Register entity definitions
dofile(modpath .. "/player_collision.lua") -- Handle player collision with entity
dofile(modpath .. "/commands.lua") -- Admin/Debug commands (/spawn_meteorite <type>)
dofile(modpath .. "/objects.lua") -- Identify meteorite entities
dofile(modpath .. "/spawning.lua") -- Natural meteorite spawning
dofile(modpath .. "/nodes.lua") -- Meteoric nodes, neutronium and decay
dofile(modpath .. "/waypoints.lua") -- Waypoint HUD shown by the radar
dofile(modpath .. "/attractor.lua") -- Gravitational attractors/repulsors
dofile(modpath .. "/visualiser.lua") -- Meteorite radar
dofile(modpath .. "/meteorite_maker.lua") -- Meteorite maker machine
