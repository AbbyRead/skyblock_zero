-- Debug tests, loaded by init.lua when DEBUG is true.

local floor = math.floor

local using_fs = {}
local function poll()
    for _, player in ipairs(core.get_connected_players()) do
        local name = player:get_player_name()
        local fs = "formspec_version[3]"
            .. "size[4,4.5] position[1,0] anchor[1,0] no_prepend[]"
            .. "bgcolor[#00000022;true]"
            .. "box[0,0;5,2;#380C2AFF]"
            .. "label[0.25,0.5;This is a test HUD]"
            .. "label[0.25,1;"
            .. core.colorize("#00ffff", "Server uptime: " .. floor(core.get_server_uptime()) .. " seconds")
            .. "]"
            .. "label[0.25,1.5;Run /hud to interact!]"
        if math.random(0, 1) == 0 then fs = fs .. "image[3,1.5;1,1;default_dirt.png]" end
        fs = fs
            .. "box[0,2;5,2;#380C2ABF]"
            .. "container[0,2.5]"
            .. "item_image[0,0;1,1;carts:rail]"
            .. "item_image[1,0;1,1;default:dirt_with_grass]"
            .. "container[2,-0.5]"
            .. "item_image[0,0.5;1,1;default:cactus]"
            .. "item_image[1,0.5;1,1;default:tree]"
            .. "container_end[]"
            .. "container_end[]"
            .. "button[0,4;2,0.5;mrkr;Waypoints]"
            .. "button[2,4;2,0.5;close;Close]"
        if using_fs[name] then
            core.show_formspec(name, "hud_fs:uptime", fs)
            hud_fs.close_hud(name, "hud_fs:uptime")
        else
            hud_fs.show_hud(name, "hud_fs:uptime", fs)
        end
    end
end

local function poll_outer()
    poll()
    core.after(1, poll_outer)
end
core.register_on_mods_loaded(poll_outer)

core.register_chatcommand("hud", {
    func = function(name, _)
        using_fs[name] = true
        poll()
    end,
})

core.register_chatcommand("hud2", {
    func = function(name, _)
        core.show_formspec(
            name,
            "hud_fs:uptime",
            "formspec_version[3]"
                .. "size[4,4.5] position[1,0] anchor[1,0] no_prepend[]"
                .. "bgcolor[#ff000000;neither;#00ff0000]"
                .. "button[0,4;2,0.5;mrkr;Waypoints]"
                .. "button[2,4;2,0.5;close;Close]"
        )
    end,
})

core.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= "hud_fs:uptime" then return end
    local name = player:get_player_name()
    if fields.mrkr then
        core.registered_chatcommands["mrkr"].func(name, "")
    elseif fields.close then
        core.close_formspec(name, "hud_fs:uptime")
    elseif not fields.quit then
        return
    end

    using_fs[name] = nil
    poll()
end)
