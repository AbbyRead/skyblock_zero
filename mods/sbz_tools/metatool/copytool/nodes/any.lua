--
-- Fallback (wildcard) handler to match any node not registered with a specific handler.
-- The only active function is showing the teleport tube list when the tool holds tube data.
--
local S = core.get_translator("metatool")

local S = core.get_translator("metatool")
local modpath = core.get_modpath("copytool")
local tp = dofile(modpath .. "/tp_tube_helpers.lua")

local definition = {
    name = "*",
    nodes = "*",
    group = "*",
}

-- Returning false from before_read/before_write prevents copy and paste on unknown nodes.
function definition:before_read()
    return false
end
function definition:before_write()
    return false
end
function definition:before_info()
    return true
end
function definition:copy() end
function definition:paste() end

function definition:info(node, pos, player, itemstack)
    -- This handler only does something useful when the tool already holds teleport tube
    -- data; it lets the player inspect the stored channel from any pointing position.
    local tooldata = core.deserialize(itemstack:get_meta():get_string("data"))
    if not tooldata or tooldata.group ~= "teleport tube" then return end

    if not tp.check_pipeworks_tptube_api(player) then return end

    local channel = tooldata.data and tooldata.data.channel
    if not channel or channel == "" then
        core.chat_send_player(player:get_player_name(), S("Invalid channel, impossible to list connected tubes."))
        return
    end

    -- Permission check uses the stored channel (tool data), not the targeted node.
    if not tp.allow_teleport_tube_info(player, channel) then
        core.chat_send_player(
            player:get_player_name(),
            S("You are not allowed to list locations on stored channel @1.", channel)
        )
        return
    end

    local tubes = tp.get_teleport_tubes(channel, pos)
    metatool.form.show(player, "copytool:teleport_tube_list", { pos = pos, channel = channel, tubes = tubes })
end

return definition
