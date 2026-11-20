local S = core.get_translator("sbz_abyss")
local storage = core.get_mod_storage()

local function split_by_space(s)
    local parts = {}
    for part in s:gmatch("%S+") do
        parts[#parts + 1] = part
    end
    return parts
end

core.register_chatcommand("dev_abyss_state", {
    description = S(
        "Sets the abyss state for a player (nil, trapped, free, nosafenet (nosafenet can cause issues becareful))"
    ),
    params = "<name> [free|trapped|nosafenet]",

    privs = { ["server"] = true },
    func = function(name, param)
        local pt = split_by_space(param)
        local pn, un = pt[1], pt[2]
        if not pn then
            core.chat_send_player(name, S("Usage: /dev_abyss_state <name> [nil|free|trapped|nosafenet]"))
            return
        end
        if un == "trapped" or un == "free" or un == "nosafenet" then
            sbz_api.allow_players_in_abyss[pn] = { state = un }
            storage:set_string("_player_abyss_state" .. pn, un)
        elseif un == "nil" then
            sbz_api.allow_players_in_abyss[pn] = nil
            storage:set_string("_player_abyss_state" .. pn, "")
        elseif un == nil then
            if type(sbz_api.allow_players_in_abyss[pn]) == "table" then
                core.chat_send_player(name, S("Player state: ") .. tostring(sbz_api.allow_players_in_abyss[pn].state))
            else
                core.chat_send_player(name, S("Player state: nil"))
            end
        else
            core.chat_send_player(name, S("Invalid state: '") .. un .. S("', use nil, free, trapped, or nosafenet"))
        end
    end,
})

core.register_chatcommand("dev_abyss_regen", {
    description = S("Regenerates the realm you are in, or realm <id>"),
    params = "[<realm id>]",
    privs = { ["server"] = true },
    func = function(name, param)
        local pt = split_by_space(param)
        local id = tonumber(pt[1])
        if not id then
            local player = core.get_player_by_name(name)
            if not player then
                core.chat_send_player(name, S("No realm id given"))
                return
            end
            id = sbz_realms.get_realm_id_by_pos(player:get_pos())
            if not id then
                core.chat_send_player(name, S("You are not inside a realm"))
                return
            end
        elseif not sbz_realms.get_realm_type_by_id(id) then
            core.chat_send_player(name, S("Realm does not exist"))
            return
        end
        sbz_realms.reset_realm(id)
        core.chat_send_player(name, S("Regenerating realm #") .. tostring(id))
    end,
})
