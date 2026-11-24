local S = core.get_translator("sbz_ui")

local STRING_TRIM_LEADING_SPACE = 2

---Player name to saved home position
---@type table<string, vector>
sbz_ui.home_pos = {}
sbz_ui.home_filename = core.get_worldpath() .. "/sbz_ui_home.home"
-- Loads all players' home positions from a plain-text file (custom format,
-- not engine mod storage): "x y z \nplayername" per entry.
-- Kept from the unified_inventory fork so existing worlds keep their homes;
-- core.get_mod_storage() or player meta would need a one-time migration.
local function load_home()
    local input = io.open(sbz_ui.home_filename, "r")
    if not input then
        sbz_ui.home_pos = {}
        return
    end
    while true do
        local x = input:read("*n")
        if not x then break end
        local y = input:read("*n")
        local z = input:read("*n")
        local name = input:read("*l") -- Rest of the line after z, including its leading space
        sbz_ui.home_pos[name:sub(STRING_TRIM_LEADING_SPACE)] = { x = x, y = y, z = z } -- Drop that leading space
    end
    io.close(input)
end

load_home()

---Persists a player's home position, rewriting the whole save file
---@param player PlayerRef
---@param pos vector
function sbz_ui.set_home(player, pos)
    local player_name = player:get_player_name()
    sbz_ui.home_pos[player_name] = vector.round(pos)

    local output = io.open(sbz_ui.home_filename, "w")
    if not output then
        core.log("warning", "[sbz_ui] Failed to save file: " .. sbz_ui.home_filename)
        return
    end
    for k, v in pairs(sbz_ui.home_pos) do
        output:write(v.x .. " " .. v.y .. " " .. v.z .. " " .. k .. "\n")
    end
    io.close(output)
end

---Teleports the player to their saved home; false if none is set
---@param player PlayerRef
---@return boolean
function sbz_ui.go_home(player)
    local pos = sbz_ui.home_pos[player:get_player_name()]
    if pos then
        player:set_pos(pos)
        return true
    end
    return false
end

-- Gated by the "home" priv; hidden in the lite UI.
sbz_ui.register_button("home_pos_set", {
    order = sbz_ui.button_order.home_pos_set,
    texture_name = "sbz_sethome_icon.png",
    tooltip = S("Set Home Position"),
    hide_lite = true,
    on_event = function(player)
        local player_name = player:get_player_name()
        sbz_ui.set_home(player, player:get_pos())
        local home = sbz_ui.home_pos[player_name]
        if home ~= nil then
            core.sound_play("dingdong", { to_player = player_name })
            core.chat_send_player(player_name, S("Home position set to: @1", core.pos_to_string(home)))
        end
    end,
    condition = function(player)
        return select(1, core.check_player_privs(player:get_player_name(), { home = true }))
    end,
})

sbz_ui.register_button("home_pos_go", {
    order = sbz_ui.button_order.home_pos_go,
    texture_name = "sbz_gohome_icon.png",
    tooltip = S("Go Home"),
    hide_lite = true,
    on_event = function(player)
        local player_name = player:get_player_name()
        if sbz_ui.go_home(player) then core.sound_play("teleport", { to_player = player_name }) end
    end,
    condition = function(player)
        return select(1, core.check_player_privs(player:get_player_name(), { home = true }))
    end,
})
