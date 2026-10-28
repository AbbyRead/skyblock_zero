-- Layout:
--[[
+--------+-------------------+
|        | container[<that plus, it will hold the settings sub-menu>]
| Themes | Also, BGM setting will be a "window"
| BGM    | Will need an ui "window lib" for this
|        | Also a box too, yeah
|        |                   | 
|        |                   |
+--------+-------------------+
--]]
local S = core.get_translator("sbz_player_settings")
local mp = core.get_modpath(core.get_current_modname())
dofile(mp .. "/theming_settings.lua")
dofile(mp .. "/apply.lua")

local settings_prepend = [[
formspec_version[10]
size[26,20]
]]

local buttons = {
    {
        display_name = S("Themes"),
        name = "themes",
        get_formspec = sbz_api.get_theme_settings_ui,
    },
    {
        display_name = S("HUD/Inventory"),
        name = "hud",
        get_formspec = function(player, _)
            local meta = player:get_meta()
            -- Get the current state (default to 1 row if not set)
            local is_double = meta:get_int("hotbar_rows") == 2 and "true" or "false"

            local fs = {
                sbz_ui.box(0.4, 0.4, 19, 19.2),
                "container[0.6,1]",

                ("checkbox[0,0;autohide_hp;Autohide HP;%s]"):format(
                    meta:get_int("no_autohide_hp") == 1 and "false" or "true"
                ),

                -- Hotbar Size field
                "field_close_on_enter[hotbar_size;false]",
                "field_enter_after_edit[hotbar_size;true]",
                sbz_ui.field(0, 1.5, 5, 1, "hotbar_size", S("Hotbar Slots"), player:hud_get_hotbar_itemcount()),

                -- Specify if hotbar is double (since that's a client-side detail unavailable to the server)
                ("checkbox[6,2.0;cb_double_row;Raise Damage/Breath Bars;%s]"):format(is_double),

                "field_close_on_enter[zoom_fov;false]",
                "field_enter_after_edit[zoom_fov;true]",
                sbz_ui.field(0, 3.5, 8, 1, "zoom_fov", S("Zoom FOV"), player:get_properties().zoom_fov),

                "container_end[]",
            }
            return table.concat(fs)
        end,
    },
    {
        display_name = S("BGM volume"),
        name = "bgm",
        get_formspec = function(player, _)
            local fs = {}
            local w, h = 8, 3
            table.insert(fs, sbz_ui.window((26 - w) / 2, (20 - h) / 2, w, h))
            table.insert(
                fs,
                sbz_ui.hypertext(0.5, 0.3, w - 1.7, 1, "", "<mono><left>Adjust BGM Volume</left></mono>")
            )

            local pmeta = player:get_meta()
            local volume = 100 -- Default volume level

            if pmeta:get_int("has_set_volume") == 1 then volume = pmeta:get_int("bgm_volume") end
            if volume > 100 then volume = 100 end

            table.insert(fs, "scrollbaroptions[min=0;max=100]")
            -- Place slider leaving room on the right for the value display container
            table.insert(fs, sbz_ui.scrollbar(0.5, 1.8, w - 2.8, 0.5, "horizontal", "bgm_slider", volume))

            -- HACK: A scroll container with 101 labels in it is used here because showing the formspec
            --       again on update would cause the little nubbin to get dropped, meaning we couldn't
            --       have continuous scrolling to adjust volume seemlessly.  That sucks, so I used a trick
            --       shared on a GitHub issue about the very same problem: https://github.com/luanti-org/luanti/issues/13993
            table.insert(fs, "scroll_container[5.7,1.8;1.8,0.6;bgm_slider;vertical;1]")
            for i = 0, 100 do
                table.insert(fs, ("label[0.2,%s;%s%%]"):format(i + 0.25, i))
            end
            table.insert(fs, "scroll_container_end[]")

            table.insert(fs, sbz_ui.window_end())
            return table.concat(fs)
        end,
        no_container = true,
    },
}

function sbz_api.register_player_settings_screen(def)
    assert(type(def.name) == "string", "Cannot register settings screen: missing name or not string")
    assert(type(def.display_name) == "string", "Cannot register settings screen: missing display_name or not string")
    assert(type(def.get_formspec) == "function", "Cannot register settings screen: missing get_formspec or not string")
    table.insert(buttons, def)
end

local buttons_by_name = {}
core.register_on_mods_loaded(function()
    for _, v in pairs(buttons) do
        buttons_by_name[v.name] = v
    end
end)

local formname = "sbz_base:player_settings"

local function display_settings_formspec(fields, player, prepend)
    sbz_ui.set_player(player)

    local pal = sbz_ui.get_theme().palette or sbz_api.default_palette
    local data = sbz_ui.get_playerdata(formname) or { selected = buttons[1].name }

    local formspec = { settings_prepend }
    if prepend then table.insert(formspec, "no_prepend[]" .. prepend) end -- for themes

    table.insert(formspec, sbz_ui.box(0.4, 0.4, 5.6, 19.2))
    table.insert(formspec, sbz_ui.big_hypertext(0.6, 0.6, 5.8, 2, "_", S("Player Settings")))

    local selected_button_data = buttons_by_name[data.selected]

    table.insert(formspec, ("style[%s;bgcolor=%s]"):format(selected_button_data.name, pal.neutral_green))

    local y = 2.5
    for _, button_data in pairs(buttons) do
        table.insert(formspec, ("button[0.6,%s;5.2,1;%s;%s]]"):format(y, button_data.name, button_data.display_name))
        y = y + 1.5
    end

    if not selected_button_data.no_container then table.insert(formspec, "container[6,0]") end
    table.insert(formspec, selected_button_data.get_formspec(player, fields))
    if not selected_button_data.no_container then table.insert(formspec, "container_end[]") end

    core.show_formspec(player:get_player_name(), formname .. "_" .. data.selected, table.concat(formspec))
    sbz_ui.set_playerdata(formname, data)

    sbz_ui.del_player()
end

sbz_api.show_settings_formspec = display_settings_formspec -- Any setting sub-menu is in charge of calling this

core.register_on_player_receive_fields(function(player, supplied_formname, fields)
    if string.sub(supplied_formname, 1, #formname) == formname then
        local selected_button = nil

        local quit_window = false

        for name, _ in pairs(fields) do
            if name == "try_quit" then quit_window = true end
            for button_name, _ in pairs(buttons_by_name) do
                if name == button_name then selected_button = button_name end
            end
        end

        if quit_window then selected_button = buttons[1].name end

        if selected_button ~= nil then
            sbz_ui.set_player(player)
            local pdata = sbz_ui.get_playerdata(formname)
            pdata.selected = selected_button
            sbz_ui.del_player()
            sbz_api.show_settings_formspec(fields, player)
            return true
        end
    end
end)
