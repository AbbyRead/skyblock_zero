---@diagnostic disable: undefined-global, lowercase-global, unused-local
-- Allow every player to switch by default.
local function can_player_switch(player)
    return true
end

-- Shift the wield list so another row becomes the hotbar.
local function switch(player, row)
    local listname = player:get_wield_list()
    local inv = player:get_inventory()
    local hotbar_size = player:hud_get_hotbar_itemcount()
    local list = inv:get_list(listname)
    local list_size = #list

    -- Skip lists smaller than two hotbar rows.
    if hotbar_size * 2 > list_size then return end
    if row < 0 then row = (list_size / hotbar_size) + row end

    local from_index = row * hotbar_size

    local new_list = {}

    for i = 1, list_size do
        new_list[i] = list[(((i + from_index) - 1) % list_size) + 1]
    end

    inv:set_list(listname, new_list)

    local controls_text = ""
    if hotbar_switching.default_controls == true then
        controls_text = "(Use sneak+aux1+right click to move up, sneak+aux1+left click to move down)"
    end
    core.chat_send_player(player:get_player_name(), "[hotbar_switching] Moved your hotbar. " .. controls_text)
end

_G.hotbar_switching = {
    default_controls = true,
    silent = false,
    can_player_switch = can_player_switch,
    switch = switch,
}

-- core.get_modpath over core.global_exists in this case because `controls` is a super generic name
if core.get_modpath("controls") then
    controls.register_on_press(function(player, key)
        local c = player:get_player_control()
        local activated = c.sneak and c.aux1
        if
            _G.hotbar_switching.default_controls == true
            and hotbar_switching.can_player_switch(player)
            and activated
        then
            if key == "LMB" then
                hotbar_switching.switch(player, 1)
            elseif key == "RMB" then
                hotbar_switching.switch(player, -1)
            end
        end
    end)
end
