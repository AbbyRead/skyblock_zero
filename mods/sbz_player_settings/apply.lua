local base_formname = "sbz_base:player_settings"
local receive = core.register_on_player_receive_fields
local on_join = core.register_on_joinplayer

-- BGM
receive(function(player, formname, fields)
    if formname ~= (base_formname .. "_bgm") then return end
    if not fields.bgm_slider then return end

    local scrollbar = core.explode_scrollbar_event(fields.bgm_slider)
    if not scrollbar or not scrollbar.value then return end

    -- Accept both CHG and DRG so it fires continuously while dragging
    if scrollbar.type ~= "CHG" and scrollbar.type ~= "DRG" then return end

    local player_name = player:get_player_name()
    local pmeta = player:get_meta()
    local new_value = math.min(100, math.max(0, scrollbar.value))

    pmeta:set_int("bgm_volume", new_value)
    pmeta:set_int("has_set_volume", 1)

    local handle = sbz_api.bgm_handles and sbz_api.bgm_handles[player_name]
    if handle then
         -- HACK: +0.001 at the end so that it doesn't delete the sound
        core.sound_fade(handle, 5.0, (new_value / 100) + 0.001)
    else
        if sbz_api.update_player_bgm then
            sbz_api.update_player_bgm(player, new_value / 100)
        end
    end

    -- DO NOT call sbz_api.show_settings_formspec() here.
    -- Reshowing the formspec drops the scrollbar nubbin.
end)

local PREDICTED_ROW_MAX = 22
local HOTBAR_ROW_SIZE = 22

local function update_positions(player, rows)
    if update_hudbar_positions then update_hudbar_positions(player, rows * HOTBAR_ROW_SIZE) end
end

-- HUD/Inventory settings
receive(function(player, formname, fields)
    if formname ~= (base_formname .. "_hud") then return end
    if fields.quit then return end

    local meta = player:get_meta()
    local update_needed = false
    local final_rows = meta:get_int("hotbar_rows") or 1

    if fields.autohide_hp then meta:set_int("no_autohide_hp", fields.autohide_hp == "true" and 0 or 1) end
    if tonumber(fields.zoom_fov) then
        local zoom = tonumber(fields.zoom_fov)
        meta:set_float("zoom_fov", zoom)
        player:set_properties({ zoom_fov = zoom })
    end

    -- Manual click > Predictive slots
    if fields.cb_double_row then
        final_rows = (fields.cb_double_row == "true") and 2 or 1
        update_needed = true
    elseif fields.hotbar_size then
        local size = tonumber(fields.hotbar_size)
        if size then
            size = math.floor(sbz_api.clamp(size, 1, 32))
            meta:set_int("hotbar_size", size)
            player:hud_set_hotbar_itemcount(size)
            final_rows = (size > PREDICTED_ROW_MAX) and 2 or 1
            update_needed = true
        end
    end

    if update_needed then
        meta:set_int("hotbar_rows", final_rows)
        update_positions(player, final_rows)
    end

    sbz_api.show_settings_formspec(fields, player)
end)

on_join(function(player)
    local pm = player:get_meta()
    local size = pm:get_int("hotbar_size")
    if size > 0 then player:hud_set_hotbar_itemcount(size) end

    local zoom = pm:get_float("zoom_fov")
    if zoom > 0 then player:set_properties({ zoom_fov = zoom }) end

    local rows = pm:get_int("hotbar_rows")
    if rows > 0 then
        core.after(0.5, function()
            if player:is_player() then update_positions(player, rows) end
        end)
    end
end)
