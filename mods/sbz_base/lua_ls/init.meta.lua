---@meta _

--[[
Additional fields specific to SBZ: original_pos, owner (player name, "" if none), radius
]]
---@class core.NodeDef
---@field on_blast fun(pos:ivec, intensity:number?, original_pos:ivec?, owner:string?, radius:number?)?
