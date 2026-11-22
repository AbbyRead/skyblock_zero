local S = core.get_translator("sbz_ui")

-- Privileges

core.register_privilege("creative", {
    description = S("Can use the creative inventory"),
    give_to_singleplayer = false,
    on_grant = function(name, granter_name)
        core.chat_send_player(name, S("Creative privilege granted by @1.", granter_name or ""))
    end,
    on_revoke = function(name, revoker_name)
        core.chat_send_player(name, S("Creative privilege revoked by @1.", revoker_name or ""))
    end,
})

core.register_privilege("ui_full", {
    description = S("Forces Unified Inventory to be displayed in Full mode if Lite mode is configured globally"),
    give_to_singleplayer = false,
    on_grant = function(name, granter_name)
        core.chat_send_player(name, S("Your UI is forced to full mode by @1.", granter_name or ""))
    end,
    on_revoke = function(name, revoker_name)
        core.chat_send_player(name, S("@1 revoked ui_full your privilege", revoker_name or ""))
    end,
})

-- Tab buttons that run an action instead of opening a page.
-- The craft, craftguide and home buttons are registered next to their pages.

-- Ticks of a 24000-tick day
local TIME_DAY = 6000
local TIME_NIGHT = 21000
local TIME_MAX = 24000

sbz_ui.register_button("misc_set_day", {
    image = "ui_sun_icon.png",
    tooltip = S("Set time to day"),
    hide_lite = true,
    action = function(player)
        local player_name = player:get_player_name()
        core.sound_play("ui_morning", { to_player = player_name })
        core.set_timeofday(TIME_DAY / TIME_MAX)
        core.chat_send_player(player_name, S("Time of day set to 6am"))
    end,
    condition = function(player)
        return (core.check_player_privs(player, { settime = true }))
    end,
})

sbz_ui.register_button("misc_set_night", {
    image = "ui_moon_icon.png",
    tooltip = S("Set time to night"),
    hide_lite = true,
    action = function(player)
        local player_name = player:get_player_name()
        core.sound_play("ui_owl", { to_player = player_name })
        core.set_timeofday(TIME_NIGHT / TIME_MAX)
        core.chat_send_player(player_name, S("Time of day set to 9pm"))
    end,
    condition = function(player)
        return (core.check_player_privs(player, { settime = true }))
    end,
})

sbz_ui.register_button("settings", {
    image = "icon_settings.png",
    tooltip = S("Player Settings"),
    action = function(player)
        sbz_ui.show_settings_formspec(player)
    end,
})

-- Least-used tabs go last
sbz_ui.register_button("equipment", {
    image = "equipment_icon.png",
    tooltip = S("Equipment"),
})

sbz_ui.register_button("waypoints", {
    image = "waypoint_icon.png",
    tooltip = S("Waypoints"),
})
