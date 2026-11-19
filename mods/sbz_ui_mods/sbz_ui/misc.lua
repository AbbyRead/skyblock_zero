local S = core.get_translator("sbz_ui")

local TIME_DAY = 6000
local TIME_NIGHT = 21000
local TIME_MAX = 24000

core.register_privilege("creative", {
    description = S("Can use the creative inventory"),
    give_to_singleplayer = false,
    on_grant = function(name, granter_name)
        granter_name = granter_name or ""
        core.chat_send_player(name, S("Creative privilege granted by @1.", granter_name))
    end,
    on_revoke = function(name, revoker_name)
        revoker_name = revoker_name or ""
        core.chat_send_player(name, S("Creative privilege revoked by @1.", revoker_name))
    end,
})

core.register_privilege("ui_full", {
    description = S("Forces Unified Inventory to be displayed in Full mode if Lite mode is configured globally"),
    give_to_singleplayer = false,
    on_grant = function(name, granter_name)
        granter_name = granter_name or ""
        core.chat_send_player(name, S("Your UI is forced to full mode by @1.", granter_name))
    end,
    on_revoke = function(name, revoker_name)
        revoker_name = revoker_name or ""
        core.chat_send_player(name, S("@1 revoked ui_full your privilege", revoker_name))
    end,
})

sbz_ui.register_button("misc_set_day", {
    image = "ui_sun_icon.png",
    tooltip = S("Set time to day"),
    hide_lite = true,
    action = function(player)
        local player_name = player:get_player_name()
        core.sound_play("ui_morning", { to_player = player_name })
        core.set_timeofday((TIME_DAY % TIME_MAX) / TIME_MAX)
        core.chat_send_player(player_name, S("Time of day set to 6am"))
    end,
    condition = function(player)
        return select(1, core.check_player_privs(player:get_player_name(), { settime = true }))
    end,
})

sbz_ui.register_button("misc_set_night", {
    image = "ui_moon_icon.png",
    tooltip = S("Set time to night"),
    hide_lite = true,
    action = function(player)
        local player_name = player:get_player_name()
        core.sound_play("ui_owl", { to_player = player_name })
        core.set_timeofday((TIME_NIGHT % TIME_MAX) / TIME_MAX)
        core.chat_send_player(player_name, S("Time of day set to 9pm"))
    end,
    condition = function(player)
        return (select(1, core.check_player_privs(player:get_player_name(), { settime = true })))
    end,
})

local enable_clear_inventory = core.settings:get_bool("sbz_ui_enable_clear_inventory", true)

---Follow core.is_creative_enabled so the button matches the rest of the creative UI.
---@param player PlayerRef
---@return boolean
function sbz_ui.can_clear_inventory(player)
    return enable_clear_inventory and core.is_creative_enabled(player:get_player_name())
end

---Empties the main inventory
---@param player PlayerRef
function sbz_ui.clear_inventory(player)
    local player_name = player:get_player_name()
    player:get_inventory():set_list("main", {})
    core.chat_send_player(player_name, S("Inventory cleared!"))
    core.sound_play("trash_all_remix", { to_player = player_name, gain = 0.5 })
end

---@param player_name string
function sbz_ui.play_click(player_name)
    core.sound_play({ name = "foley_click_generic" }, { to_player = player_name, gain = 0.1 }, true)
end

---@param player_name string
function sbz_ui.play_page_turn(player_name)
    core.sound_play({ name = "foley_page_turn", gain = 0.7, pitch = 0.8 }, { to_player = player_name })
end

---Low-pitched click for failures
---@param player_name string
function sbz_ui.play_error(player_name)
    core.sound_play({ name = "ui_click", pitch = 0.6 }, { to_player = player_name, gain = 0.25 }, true)
end

---Wrap an on_event handler so it plays the click sound first.
---@param handler fun(player: PlayerRef, ctx: table, ...): boolean|nil
---@return fun(player: PlayerRef, ctx: table, ...): boolean|nil
function sbz_ui.clicking(handler)
    return function(player, ctx, ...)
        sbz_ui.play_click(player:get_player_name())
        return handler(player, ctx, ...)
    end
end

---@param player PlayerRef
---@return boolean
function sbz_ui.can_give(player)
    local name = player:get_player_name()
    return core.get_player_privs(name).give or core.is_creative_enabled(name)
end

---@param player PlayerRef
---@return boolean
function sbz_ui.can_use_trash(player)
    local name = player:get_player_name()
    return sbz_ui.trash_enabled or core.is_creative_enabled(name) or core.get_player_privs(name).give == true
end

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
