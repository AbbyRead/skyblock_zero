local modpath = core.get_modpath("sbz_chem")

_sbz_chem = {} -- Mod-local API functions and tables

dofile(modpath .. "/api.lua")
dofile(modpath .. "/fluids.lua")
dofile(modpath .. "/elements.lua")
dofile(modpath .. "/radiation.lua")
dofile(modpath .. "/centrifuge.lua")
dofile(modpath .. "/crusher.lua")
dofile(modpath .. "/alloy_furnace.lua")
dofile(modpath .. "/hpef.lua")
dofile(modpath .. "/compressor.lua")
dofile(modpath .. "/high_density_stacking_compressor.lua")
dofile(modpath .. "/crystal_grower.lua")
dofile(modpath .. "/reactor.lua")
dofile(modpath .. "/pebble_enhancer.lua")
dofile(modpath .. "/decay_chains.lua")
dofile(modpath .. "/decay_accel.lua")
dofile(modpath .. "/engraver.lua")
dofile(modpath .. "/melter_cooler.lua")
dofile(modpath .. "/infuser.lua")
dofile(modpath .. "/liquid_salts.lua")
dofile(modpath .. "/matter_reconstructor.lua")

_sbz_chem = nil