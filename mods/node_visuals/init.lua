local MP = core.get_modpath("node_visuals")

---@class node_visuals
---@field DISPLAY_ENTITY string
node_visuals = {}

dofile(MP .. "/rotation.lua")
dofile(MP .. "/image.lua")
dofile(MP .. "/entity.lua")
dofile(MP .. "/spawning.lua")
