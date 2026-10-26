local HUD_COLOR_WHITE = 0xFFFFFF
local HUD_BASE_OFFSET_Y = -65
local HUD_ROW_HEIGHT = 25
local HUD_BAR_MAX_ROWS = 2

-- Floating "wielded item name" HUD text shown above the hotbar, which fades
-- out a few seconds after the wielded item stops changing.
local item_names = {}
local dlimit = 3 -- Seconds of inactivity before the text is cleared
local hudbars_mod = core.get_modpath("hudbars")
local max_length = tonumber(core.settings:get("sbz_ui_max_item_name_length")) or 80

-- (Re)creates the HUD text element for a player, positioning it above the
-- hotbar with extra clearance if the hudbars mod adds its own bars there.
local function add_item_name_hud(player)
    local player_name = player:get_player_name()
    local off = { x = 0, y = HUD_BASE_OFFSET_Y }
    if hudbars_mod and hb and type(hb.hudbars_count) == "number" then
        off.y = off.y - math.ceil(hb.hudbars_count / HUD_BAR_MAX_ROWS) * HUD_ROW_HEIGHT
    else
        off.y = off.y - HUD_ROW_HEIGHT
    end

    item_names[player_name] = {
        hud = player:hud_add({
            [core.has_feature("hud_def_type_field") and "type" or "hud_elem_type"] = "text",
            position = { x = 0.5, y = 1 },
            offset = off,
            alignment = { x = 0, y = -1 },
            number = HUD_COLOR_WHITE,
            text = "",
        }),
        dtime = dlimit, -- Start already "expired" so no text shows until the item changes
        index = 1,
        itemname = "",
        lang_code = core.get_player_information(player_name).lang_code,
    }
end

core.register_on_joinplayer(function(player)
    local player_name = player:get_player_name()
    core.after(0, function()
        local current = core.get_player_by_name(player_name)
        if current then add_item_name_hud(current) end
    end)
end)

core.register_on_leaveplayer(function(player)
    item_names[player:get_player_name()] = nil
end)

local ui_get_setting = sbz_ui.get_setting

-- Per-tick: fades out stale item-name text, and refreshes it whenever the
-- wielded item or hotbar index changes.
core.register_globalstep(function(dtime)
    for _, player in pairs(core.get_connected_players()) do
        local name = player:get_player_name()
        local data = item_names[name]
        if not data or not data.hud then
            add_item_name_hud(player)
            data = item_names[name]
        end

        local index = player:get_wield_index()
        local stack = player:get_wielded_item()
        local itemname = stack:get_name()

        if data.hud and data.dtime < dlimit then
            data.dtime = data.dtime + dtime
            if data.dtime > dlimit then player:hud_change(data.hud, "text", "") end
        end

        if data.hud and (itemname ~= data.itemname or index ~= data.index) then
            data.itemname = itemname
            data.index = index
            data.dtime = 0

            local only_names = ui_get_setting(core.get_player_by_name(name), "only_names")
            -- Short description: meta, itemdef, then first line of the description
            local desc = only_names and stack:get_short_description() or stack:get_description()
            desc = core.get_translated_string(data.lang_code, desc)
            desc = core.strip_colors(desc)
            if max_length > 0 and #desc > max_length then desc = desc:sub(1, max_length) .. " [...]" end
            player:hud_change(data.hud, "text", desc)
        end
    end
end)
