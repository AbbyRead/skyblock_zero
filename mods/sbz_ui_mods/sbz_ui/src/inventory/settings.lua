local S = core.get_translator("sbz_ui")

-- title/desc/values are display-only; conf_value and the keys are never translated
local settings = {
    lite = {
        conf_value = core.settings:get_bool("sbz_ui_lite", false),
        title = S("Lite mode"),
        desc = S("Reduced formspec layout, optimized for smaller displays.") .. " " .. S(
            "Note: This may also disable some features to free up visual space."
        ),
    },
    hide_disabled_buttons = {
        conf_value = core.settings:get_bool("sbz_ui_hide_disabled_buttons", true),
        title = S("Hide disabled buttons"),
        desc = S("If enabled, disabled buttons will be hidden instead of grayed out."),
    },
    hide_uncraftable_items = {
        conf_value = core.settings:get_bool("sbz_ui_hide_uncraftable_items", false),
        title = S("Hide uncraftable items"),
        desc = S('Hides items with no known craft recipe from the category "@1" (default).', S("Most Everything"))
            .. " "
            .. S("Has no effect on players in creative mode."),
    },
    hide_groups_ifempty = {
        conf_value = "sub_block", -- Group names, compared against item groups
        title = S("Automatically hidden groups"),
        desc = S(
            "Comma-separated list of groups to hide from the item browser when no filter is applied (i.e. empty search box)."
        )
            .. " "
            .. S("The category listed in sbz_ui.hidden_group_home still shows them."),
        values = "group1, group2, ...",
    },
    only_names = {
        conf_value = core.settings:get_bool("sbz_ui_only_names", true),
        title = S("HUD item name: first line only"),
        desc = S("Trims the shown wielded item description to the first line."),
    },
}

function sbz_ui.get_setting(player, key)
    local player_name = core.is_player(player) and (player --[[@as PlayerRef]]):get_player_name() or player
    assert(player_name == nil or type(player_name) == "string")
    assert(type(key) == "string")

    local def = settings[key]
    if not def then
        core.log("warning", ("[sbz_ui] Setting '%s' not found"):format(key))
        return nil
    end
    local value

    if player_name then
        local player_obj = core.get_player_by_name(player_name)
        if player_obj then
            local meta = player_obj:get_meta()
            local stored = meta:get_string("sbz_ui:" .. key)

            if stored ~= "" then
                -- Convert string representation back to correct type (boolean, number, string)
                if def.conf_value == true or def.conf_value == false then
                    value = (stored == "true")
                elseif type(def.conf_value) == "number" then
                    value = tonumber(stored)
                else
                    value = stored
                end
            end
        end

        -- Fallback for lite mode privilege check if unset
        if value == nil and key == "lite" then
            value = def.conf_value and not core.check_player_privs(player_name, { ui_full = true })
        end
    end

    if value == nil then value = def.conf_value end

    if value == nil then core.log("warning", ("[sbz_ui] Setting '%s' not found"):format(key)) end

    return value
end

-- Lives here, not in ui/layout.lua, so the layout module needs nothing from the settings layer.
function sbz_ui.get_style(player)
    return sbz_ui.get_layout_style(sbz_ui.get_setting(player, "lite") == true)
end

---@type fun(player: PlayerRef, key: string, old: any, new: any)[]
local change_listeners = {}

---Subscribe to changes of a player's setting; called for connected players when the value
---actually changed, whether it was set by `set_setting` or by the playersettings mod.
---@param listener fun(player: PlayerRef, key: string, old: any, new: any)
function sbz_ui.register_on_setting_changed(listener)
    assert(type(listener) == "function")
    table.insert(change_listeners, listener)
end

---@param player_name string
---@param key string
---@param old any
---@param new any
local function on_setting_changed(player_name, key, old, new)
    if old == new then return end
    local player = core.get_player_by_name(player_name)
    if not player then return end
    for _, listener in ipairs(change_listeners) do
        listener(player, key, old, new)
    end
end

function sbz_ui.set_setting(player, key, value)
    assert(settings[key], "Unknown setting: " .. tostring(key))
    local player_name = player:get_player_name()

    local old = sbz_ui.get_setting(player, key)
    player:get_meta():set_string("sbz_ui:" .. key, tostring(value))
    local new = sbz_ui.get_setting(player, key)

    on_setting_changed(player_name, key, old, new)
    return old ~= new
end

core.register_chatcommand("ui_lite", {
    params = "[on|off]",
    description = S("Turn lite inventory mode on or off (toggles when no argument is given)"),
    privs = {},
    func = function(name, param)
        local player = core.get_player_by_name(name)
        if not player then return false, S("Player not found") end

        param = param:match("^%s*(.-)%s*$"):lower()
        local enabled
        if param == "" then
            enabled = not sbz_ui.get_setting(player, "lite")
        elseif param == "on" then
            enabled = true
        elseif param == "off" then
            enabled = false
        else
            return false, S("Usage: /ui_lite [on|off]")
        end

        sbz_ui.set_setting(player, "lite", enabled)
        return true, enabled and S("Lite mode enabled") or S("Lite mode disabled")
    end,
})

local function register_playersettings()
    for key, def in pairs(settings) do
        playersettings.register("sbz_ui:" .. key, {
            type = type(def.conf_value) --[[@as "boolean"|"number"|"string"]],
            shortdesc = S("Unified Inventory: @1", def.title),
            longdesc = def.desc,
            default = def.conf_value,
            afterchange = function(player_name, old, new)
                on_setting_changed(player_name, key, old, new)
            end,
            values = def.values,
        })
    end
end

if core.get_modpath("playersettings") then core.register_on_mods_loaded(register_playersettings) end
