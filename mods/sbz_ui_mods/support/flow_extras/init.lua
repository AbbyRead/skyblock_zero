local core = _G.core

---@type flow_extras
local flow_extras = _G.flow_extras or {}
_G.flow_extras = flow_extras

local modpath = core.get_modpath("flow_extras")

dofile(modpath .. "/tools/search.lua")
dofile(modpath .. "/tools/context.lua")
dofile(modpath .. "/tools/tables.lua")
dofile(modpath .. "/widgets/grid.lua")
dofile(modpath .. "/widgets/list.lua")