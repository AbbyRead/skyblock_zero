local S = core.get_translator("travelnet")

local mod_data_path = core.get_worldpath() .. "/mod_travelnet.data"

local storage = core.get_mod_storage()

-- migrate file-based storage to mod-storage
local function migrate_file_storage()
    local file = io.open(mod_data_path, "r")
    if not file then return end

    -- load from file
    local data = file:read("*all")
    ---@type table<string, travelnet.PlayerNetworks>?
    local old_targets
    if data:sub(1, 1) == "{" then
        core.log("info", S("[travelnet] migrating from json-file to mod-storage"))
        old_targets = core.parse_json(data) --[[@as table<string, travelnet.PlayerNetworks>?]]
    else
        core.log("info", S("[travelnet] migrating from serialize-file to mod-storage"))
        old_targets = core.deserialize(data) --[[@as table<string, travelnet.PlayerNetworks>?]]
    end

    if type(old_targets) ~= "table" then
        core.log("error", "[travelnet] could not read " .. mod_data_path .. ", skipping migration")
        file:close()
        return
    end

    for playername, player_targets in pairs(old_targets) do
        storage:set_string(playername, core.write_json(player_targets))
    end

    -- rename old file
    os.rename(mod_data_path, mod_data_path .. ".bak")
end

-- migrate old data as soon as possible
migrate_file_storage()

-- returns the player's travelnets
---@param playername string
---@return travelnet.PlayerNetworks
function travelnet.get_travelnets(playername)
    local json = storage:get_string(playername)
    if not json or json == "" or json == "null" then
        -- default to empty object
        travelnet.log("action", "get_travelnets: player '" .. playername .. "' doesn't have an entry, creating one")
        json = "{}"
    end
    return core.parse_json(json) --[[@as travelnet.PlayerNetworks]]
end

-- saves the player's modified travelnets
---@param playername string
---@param travelnets travelnet.PlayerNetworks
function travelnet.set_travelnets(playername, travelnets)
    travelnet.log("action", "set_travelnets: persisting travelnets for player '" .. playername .. "'")
    storage:set_string(playername, core.write_json(travelnets))
end
