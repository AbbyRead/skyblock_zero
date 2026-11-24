---@return string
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

-- Tab buttons that run an action instead of opening a page, plus the equipment and waypoints
-- buttons. The craft, craftguide and home buttons are registered next to their pages.
-- Strip order comes from `order` (see sbz_ui.button_order), not from load order.

-- Fullbright toggle backed by fullbright.lua.
local function can_use_fullbright(player)
    local fullbright = skyblock_zero_fullbright
    return fullbright and fullbright.is_available(player) or false
end

local function is_fullbright_on(player)
    local fullbright = skyblock_zero_fullbright
    return fullbright ~= nil and fullbright.is_enabled(player)
end

local function toggle_fullbright(player)
    local player_name = player:get_player_name()
    local fullbright = skyblock_zero_fullbright

    if not fullbright then
        core.chat_send_player(player_name, S("Fullbright is unavailable."))
        return false
    end

    local enabled = not fullbright.is_enabled(player)
    local success, reason = fullbright.set_enabled(player, enabled)

    if success then
        core.chat_send_player(player_name, S("Fullbright: @1", enabled and "ON" or "OFF"))
    else
        core.chat_send_player(player_name, S("Fullbright unavailable: @1", tostring(reason)))
    end

    -- Redraw so the icon matches the new state
    return true
end

sbz_ui.register_button("fullbright", {
    order = sbz_ui.button_order.fullbright,
    texture_name = function(player)
        return is_fullbright_on(player) and "sun_on.png" or "sun_off.png"
    end,
    tooltip = function(player)
        return is_fullbright_on(player) and S("Fullbright: ON") or S("Fullbright: OFF")
    end,
    on_event = toggle_fullbright,
    condition = can_use_fullbright,
})

sbz_ui.register_button("clear_inventory", {
    order = sbz_ui.button_order.clear_inventory,
    texture_name = sbz_ui.icons.trash,
    tooltip = S("Clear Inventory"),
    on_event = sbz_ui.clear_inventory,
    condition = sbz_ui.can_clear_inventory,
})

sbz_ui.register_button("settings", {
    order = sbz_ui.button_order.player_settings,
    texture_name = "icon_settings.png",
    tooltip = S("Player Settings"),
    on_event = function(player)
        sbz_ui.show_settings_formspec(player)
    end,
})

sbz_ui.register_button("equipment", {
    order = sbz_ui.button_order.equipment,
    texture_name = "equipment_icon.png",
    tooltip = S("Equipment"),
})

sbz_ui.register_button("waypoints", {
    order = sbz_ui.button_order.waypoints,
    texture_name = "waypoint_icon.png",
    tooltip = S("Waypoints"),
})

sbz_ui.register_button("to_core", {
    order = sbz_ui.button_order.to_core,
    texture_name = "blank.png",
    tooltip = S("Teleport to Core"),
    drawborder = false,
    style = {
        bgimg = "core_icon.png",
        content_offset = 0, -- No movement when pressed
        -- Clicking focuses the button, and the theme's :focused style would
        -- replace bgimg, so every focus combination needs its own images
        { sel = "$hovered", bgimg = "core_icon_hover.png" },
        { sel = "$pressed", bgimg = "core_icon_press.png" },
        { sel = "$focused", bgimg = "core_icon.png" },
        { sel = "$focused+hovered", bgimg = "core_icon_hover.png" },
        { sel = "$focused+pressed", bgimg = "core_icon_press.png" },
    },
    on_event = function(player)
        if not player then return end
        sbz_api.send_to_core(player)
    end,
})
