--
-- Register teleport tube copy/paste handler for copytool.
--

local S = core.get_translator("metatool")
local modpath = core.get_modpath("copytool")
local tp = dofile(modpath .. "/tp_tube_helpers.lua")

-- Build the list of registered teleport tube node names.
local nodes = {}
local nodenameprefix = "pipeworks:teleport_tube_"
for i = 1, 10 do
    table.insert(nodes, nodenameprefix .. i)
end
nodes[#nodes + 1] = "sbz_instatube:teleport_instant_tube"

-- Per-player table that remembers which table row the player last selected
-- in the tube-list formspec, so double-click / waypoint button work correctly.
local tp_tube_form_index = {}

-- Register the formspec that lists all tubes on a channel.
-- metatool.form.register_form is equivalent to core.register_on_player_receive_fields
-- scoped to a named form; on_create builds the formspec string, on_receive handles input.
metatool.form.register_form("copytool:teleport_tube_list", {
    on_create = function(player, data)
        -- Build the row data string for the tablecolumns widget.
        local rows = ""
        for i, tube in ipairs(data.tubes) do
            local dist = math.floor(tube.distance or -1)
            rows = rows
                .. ",1"
                .. ","
                .. (dist < 0 and "???" or dist)
                .. "m"
                .. (i == 1 and " (targeted)" or "")
                .. ","
                .. core.formspec_escape(core.pos_to_string(tube.pos))
                .. ","
                .. (tube.can_receive and "yes" or "no")
        end

        local form = metatool.form.Form({ width = 12, height = 10 })
        form:raw(
            "label[0.1,0.5;Found "
                .. #data.tubes
                .. " teleport tubes, channel: "
                .. core.formspec_escape(data.channel)
                .. "]"
                .. ("button_exit[0,9;6,1;wp;" .. core.formspec_escape(S("Waypoint")) .. "]")
                .. ("button_exit[6,9;6,1;exit;" .. core.formspec_escape(S("Exit")) .. "]")
                .. "tablecolumns[indent;text,width=15;text,width=15;text,align=center]"
                .. "table[0,1;12,8;items;1,Distance,Location,Receive"
                .. rows
                .. ";]"
        )
        return form
    end,

    on_receive = function(player, fields, data)
        local name = player:get_player_name()
        local evt = core.explode_table_event(fields.items)

        if tp_tube_form_index[name] and (evt.type == "DCL" or (fields.wp and fields.quit)) then
            -- Player double-clicked a row or pressed Waypoint — add a HUD waypoint.
            local tube = data.tubes[tp_tube_form_index[name]]
            if tube and tube.pos and data.channel then
                local id = player:hud_add({
                    hud_elem_type = "waypoint",
                    name = string.format("%s\n\nReceive: %s", data.channel, tube.can_receive and "yes" or "no"),
                    text = "m",
                    number = 0xE0B020,
                    world_pos = tube.pos,
                })
                -- Remove the waypoint after 60 seconds.
                core.after(60, function()
                    if player then player:hud_remove(id) end
                end)
            else
                core.chat_send_player(name, S("Invalid tube entry in database."))
            end
        elseif evt.type == "CHG" or evt.type == "DCL" then
            -- Track which row is selected (table rows are 1-indexed; row 1 is the header).
            tp_tube_form_index[name] = evt.row > 1 and evt.row - 1 or nil
        end
    end,
})

-- Node definition --

local definition = {
    name = "teleport_tube",
    nodes = nodes,
    group = "teleport tube",
    protection_bypass_read = "interact",
}

function definition:before_info(pos, player)
    -- Only check channel ownership, not position protection,
    -- because info reads stored tool data rather than the node at pos.
    local channel = core.get_meta(pos):get_string("channel")
    if not tp.allow_teleport_tube_info(player, channel) then
        core.chat_send_player(
            player:get_player_name(),
            S("You are not allowed to list locations on channel @1.", channel)
        )
        return false
    end
    return true
end

function definition:info(node, pos, player)
    if not tp.check_pipeworks_tptube_api(player) then return end
    local channel = core.get_meta(pos):get_string("channel")
    if not channel or channel == "" then
        core.chat_send_player(player:get_player_name(), S("Invalid channel, impossible to list connected tubes."))
        return
    end
    local tubes = tp.get_teleport_tubes(channel, pos)
    metatool.form.show(player, "copytool:teleport_tube_list", { pos = pos, channel = channel, tubes = tubes })
end

function definition:copy(node, pos, player)
    local meta = core.get_meta(pos)
    local channel = meta:get_string("channel")
    local receive = meta:get_int("can_receive")
    local description
    if channel == "" then
        description = S("Teleport tube configuration cleaner")
    else
        description = meta:get_string("infotext")
    end
    return {
        description = description,
        channel = channel,
        receive = receive,
    }
end

function definition:paste(node, pos, player, data)
    local name = player:get_player_name()
    local receive = data.receive

    -- Downgrade private receivers when the player is not the channel owner.
    if receive == 1 then
        local owner, mode = tp.explode_teleport_tube_channel(data.channel)
        if owner ~= name and mode == ";" then
            receive = 0
            if type(player) == "userdata" then
                core.chat_send_player(name, S("Receive was disabled because you're not owner of private receiver."))
            end
        end
    end

    -- Apply settings via the pipeworks API when available; fall back to formspec handler.
    if type(pipeworks.tptube) == "table" and type(pipeworks.tptube.update_tube) == "function" then
        pipeworks.tptube.update_tube(pos, data.channel, receive, name)
        pipeworks.tptube.update_meta(core.get_meta(pos))
    else
        local fields = {
            set_channel = 1,
            key_enter_field = "channel",
            channel = data.channel,
            ["cr" .. receive] = receive,
        }
        core.registered_nodes[node.name].on_receive_fields(pos, "", fields, player)
    end
end

return definition
