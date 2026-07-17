--
-- Shared helpers for teleport tube handling.
-- Included via dofile() at the top of any node file that needs them
--  (so far just any.lua and teleport_tube.lua).
-- Returns a table of local functions so callers can name them.
--

local S = core.get_translator("metatool")

-- Split a teleport tube channel string into (owner, mode, channel).
-- Channel modes:
--   "my_channel"       public:       no owner, anyone can connect or receive
--   "Abby:my_channel"  private:      only Abby can enable receive
--   "Abby;my_channel"  semi-private: owner is recorded but no access restrictions (namespaced public)
local function explode_teleport_tube_channel(channel)
    local owner, mode, bare = channel:match("^([^:;]+)([:;])(.*)$")
    owner = (owner ~= "" and owner) or nil
    mode  = (mode  ~= "" and mode)  or nil
    if mode then return owner, mode, bare end
    return nil, nil, channel
end

-- Return sorted list of all teleport tubes on `channel`, closest to `pos` first.
-- Each entry: { pos, distance, can_receive }
local function get_teleport_tubes(channel, pos)
    local db = pipeworks.tptube.get_db()
    local tubes = {}
    for hash, data in pairs(db) do
        if data.channel == channel then
            local tube_pos = core.get_position_from_hash(hash)
            table.insert(tubes, {
                pos         = tube_pos,
                distance    = vector.distance(pos, tube_pos),
                can_receive = data.cr == 1,
            })
        end
    end
    table.sort(tubes, function(a, b) return a.distance < b.distance end)
    return tubes
end

-- Check whether the installed pipeworks version has the tptube API we need.
-- Sends a chat message to `player` and returns false if it is missing.
local function check_pipeworks_tptube_api(player)
    if not pipeworks or not pipeworks.tptube or not pipeworks.tptube.get_db then
        core.chat_send_player(
            player:get_player_name(),
            S("Installed pipeworks version does not have required @1 function.", "tptube.get_db")
        )
        return false
    end
    return true
end

-- Return true if `player` is allowed to list tube locations on `channel`.
-- Public and semi-private channels are always listable.
-- Private channels (mode ":") require ownership, a shared account, or protection_bypass.
local function allow_teleport_tube_info(player, channel)
    local owner, mode = explode_teleport_tube_channel(channel)
    -- Public or semi-private: anyone may list
    if not mode or mode == ";" then return true end
    -- Shared account channels are always listable
    if owner and owner == metatool.settings("sharetool", "shared_account") then return true end
    -- Owner can always list their own channel
    if owner == player:get_player_name() then return true end
    -- Fallback: protection_bypass privilege
    local ok, _ = core.check_player_privs(player, { protection_bypass = true })
    return ok
end

return {
    explode_teleport_tube_channel = explode_teleport_tube_channel,
    get_teleport_tubes            = get_teleport_tubes,
    check_pipeworks_tptube_api    = check_pipeworks_tptube_api,
    allow_teleport_tube_info      = allow_teleport_tube_info,
}
