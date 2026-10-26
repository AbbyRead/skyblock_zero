-- Areas mod by ShadowNinja
-- Based on node_ownership
-- License: LGPLv2+

---@class areas
areas = {}

areas.factions_available = core.get_modpath("playerfactions") and true

areas.adminPrivs = { areas = true }
local startTime = os.clock()

areas.modpath = core.get_modpath("areas")
dofile(areas.modpath .. "/settings.lua")

local async_dofile = core.register_async_dofile or dofile
async_dofile(areas.modpath .. "/async.lua")

dofile(areas.modpath .. "/api.lua")
dofile(areas.modpath .. "/internal.lua")
dofile(areas.modpath .. "/chatcommands.lua")
dofile(areas.modpath .. "/pos.lua")
dofile(areas.modpath .. "/interact.lua")
dofile(areas.modpath .. "/legacy.lua")
dofile(areas.modpath .. "/hud.lua")
dofile(areas.modpath .. "/pvp.lua")
areas:load()

local S = core.get_translator("areas")

core.register_privilege("areas", {
    description = S("Can administer areas."),
    give_to_singleplayer = false,
})
core.register_privilege("areas_high_limit", {
    description = S("Can protect more, bigger areas."),
    give_to_singleplayer = false,
})

if not core.registered_privileges[areas.config.self_protection_privilege] then
    core.register_privilege(areas.config.self_protection_privilege, {
        description = S("Can protect areas."),
    })
end

if core.settings:get_bool("log_mods") then
    local diffTime = os.clock() - startTime
    core.log("action", "areas loaded in " .. diffTime .. "s.")
end
