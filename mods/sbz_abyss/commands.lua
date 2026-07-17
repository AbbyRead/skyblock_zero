local S = core.get_translator("sbz_abyss")
local storage = core.get_mod_storage()

local function split_by_space(s)
    local parts = {}
    for part in s:gmatch("%S+") do
        parts[#parts+1] = part
    end
    return parts
end

core.register_chatcommand("dev_abyss_state", {
    description = S('Sets the abyss state for a player they are "", "trapped", and "free"'),
    params = '<name> <state>',

    privs = { ["server"] = true },
    func = function(name, param)
        local pt = split_by_space(param)
        local un = pt[2]
        local pn = pt[1]
        if un == "trapped" or un == "free" then
            sbz_api.allow_players_in_abyss[pn] = { state = un }
            storage:set_string("_player_abyss_state" .. pn, un)
        elseif un == nil then
            sbz_api.allow_players_in_abyss[pn] = nil
            storage:set_string("_player_abyss_state" .. pn, "")
        end
    end,
})
