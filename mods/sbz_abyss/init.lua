--[[
    sbz_abyss - Implements the abyss for Skyblock: Zero
    Copyright (C) 2026 lnee

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with this program.  If not, see <https://www.gnu.org/licenses/>.
]]

local modpath = core.get_modpath("sbz_abyss")
dofile(modpath .. "/realm_manager.lua")
dofile(modpath .. "/mapgen.lua")
dofile(modpath .. "/prefabs.lua")
dofile(modpath .. "/block_helpers.lua")
dofile(modpath .. "/conf.lua")
dofile(modpath .. "/realms.lua")
dofile(modpath .. "/blocks.lua")
dofile(modpath .. "/actions.lua")
dofile(modpath .. "/tools.lua")
dofile(modpath .. "/rifts.lua")
dofile(modpath .. "/emitters.lua")
dofile(modpath .. "/resources.lua")
dofile(modpath .. "/super_jetpack.lua")
dofile(modpath .. "/commands.lua")
core.register_mapgen_script(modpath .. "/async_mapgen.lua")
