sbz_sub_blocks = {}

sbz_sub_blocks.S = core.get_translator("sbz_sub_blocks")

local modpath = core.get_modpath(core.get_current_modname())

sbz_sub_blocks.shapes = dofile(modpath .. "/shapes.lua")
sbz_sub_blocks.crafting = dofile(modpath .. "/crafting.lua")
sbz_sub_blocks.rotation = dofile(modpath .. "/rotation.lua")
sbz_sub_blocks.octants = dofile(modpath .. "/octants.lua")
sbz_sub_blocks.textures = dofile(modpath .. "/textures.lua")

-- Populated by register.lua: maps each registered variant node name to its
-- { base, shape } metadata.
sbz_sub_blocks._shape_info = {}

-- Haven't done much with leveled yet.  Future update stuff.
dofile(modpath .. "/leveled.lua")

-- What most of the logic feeds down into
dofile(modpath .. "/register.lua")
