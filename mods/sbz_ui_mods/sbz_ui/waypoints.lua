local S = core.get_translator("sbz_ui")
local gui = flow.widgets

local COUNT = 5

local BTN_SPACING = sbz_ui.metrics.btn_gap
local INFO_LABEL_SPACING = 0.1

local hud_colors = {
    { "#FFFFFF", 0xFFFFFF, S("White") },
    { "#DBBB00", 0xf1d32c, S("Yellow") },
    { "#DD0000", 0xDD0000, S("Red") },
    { "#2cf136", 0x2cf136, S("Green") },
    { "#2c4df1", 0x2c4df1, S("Blue") },
}

local waypoints_temp = {}

---@param player_name string
---@return table temp Per-slot transient UI state of the player
local function get_temp(player_name)
    waypoints_temp[player_name] = waypoints_temp[player_name] or {}
    return waypoints_temp[player_name]
end

---@param player PlayerRef
---@param waypoints WaypointsData
local function set_waypoint_data(player, waypoints)
    local meta = player:get_meta()
    if not next(waypoints.data or {}) then
        meta:set_string("ui_waypoints", "")
    else
        meta:set_string("ui_waypoints", core.write_json(waypoints))
    end
end

---@param player PlayerRef
---@return WaypointsData
local function get_waypoint_data(player)
    local raw = player:get_meta():get("ui_waypoints")
    ---@type WaypointsData
    local waypoints = raw and core.parse_json(raw) --[[@as WaypointsData?]] or {}
    waypoints.data = waypoints.data or {}

    return waypoints
end

---@param player PlayerRef
---@param waypoints WaypointsData
---@param temp table<integer, { edit: boolean|nil, hud: HUDID|nil }> Per-slot transient UI state, keyed by slot index
---@param i integer Waypoint slot index
local function update_hud(player, waypoints, temp, i)
    local waypoint = waypoints.data[i]
    if not waypoint then return end

    temp[i] = temp[i] or {}
    local slot = temp[i]

    local pos = waypoint.world_pos or vector.new()
    local name
    if waypoint.display_pos then
        name = core.pos_to_string(pos)
        if waypoint.name then name = name .. ", " .. waypoint.name end
    else
        name = waypoint.name or S("Waypoint @1", i)
    end

    if slot.hud then
        player:hud_remove(slot.hud)
        slot.hud = nil
    end
    if waypoint.active then
        ---@type HUDDef.waypoint
        local hud_def = {
            type = "waypoint",
            number = hud_colors[waypoint.color or 1][2],
            name = name,
            text = "m",
            world_pos = pos,
        }
        if not core.features.hud_def_type_field then
            -- Older engines call the field `hud_elem_type`
            hud_def.hud_elem_type = "waypoint"
            hud_def.type = nil
        end
        slot.hud = player:hud_add(hud_def)
    end
end

---@param i integer Waypoint slot index
---@param change fun(waypoint: table, waypoints: WaypointsData, temp: table, ctx: PlayerUIState, player: PlayerRef) Mutates the slot
---@param hud boolean|nil Update the HUD element afterwards
---@return fun(player: PlayerRef, ctx: PlayerUIState): boolean on_event handler that saves the change and redraws
local function edit_slot(i, change, hud)
    return function(player, ctx)
        local waypoints = get_waypoint_data(player)
        local temp = get_temp(player:get_player_name())
        local waypoint = waypoints.data[i] or {}
        change(waypoint, waypoints, temp, ctx, player)
        waypoints.data[i] = waypoint
        set_waypoint_data(player, waypoints)
        if hud then update_hud(player, waypoints, temp, i) end
        sbz_ui.play_click(player:get_player_name())
        return true
    end
end

---@param player PlayerRef
---@param style PerPlayerStyle
---@param sel integer
---@param waypoint table
---@return table[] buttons Action buttons for the selected slot
local function action_buttons(player, style, sel, waypoint)
    local color_str = hud_colors[waypoint.color or 1][1]
    local list = {
        {
            waypoint.active and "toggle_on.png" or "toggle_off.png",
            waypoint.active and S("Hide waypoint") or S("Show waypoint"),
            edit_slot(sel, function(w)
                w.active = not w.active
            end, true),
        },
        {
            "pencil.png",
            S("Edit waypoint name"),
            edit_slot(sel, function(_, _, temp, ctx)
                temp[sel] = temp[sel] or {}
                temp[sel].edit = true
                ctx.form.rename_box = nil
            end),
        },
        {
            "flag_wave.png^[verticalframe:6:0",
            S("Set waypoint to current location"),
            edit_slot(sel, function(w, _, _, _, p)
                w.world_pos = vector.round(p:get_pos())
            end, true),
        },
        {
            waypoint.display_pos and "sbz_xyz.png" or "sbz_xyz.png^[hsl:0:0:-50",
            waypoint.display_pos and S("Hide coordinates") or S("Show coordinates"),
            edit_slot(sel, function(w)
                w.display_pos = not w.display_pos
            end, true),
        },
        {
            "[fill:16x16:0,0:" .. color_str .. "^sbz_color_rotate.png",
            S("Change color of waypoint display"),
            edit_slot(sel, function(w)
                w.color = ((w.color or 1) % #hud_colors) + 1
            end, true),
        },
    }
    if core.get_player_privs(player:get_player_name()).teleport then
        table.insert(list, {
            "ui_teleport.png",
            S("Teleport to waypoint"),
            function(p)
                local pos = (get_waypoint_data(p).data[sel] or {}).world_pos
                if not pos then return false end
                core.sound_play("teleport", { to_player = p:get_player_name() })
                p:set_pos(pos)
                return false
            end,
        })
    end

    local buttons = {}
    for n, def in ipairs(list) do
        buttons[n] = gui.ImageButton({
            w = style.btn_size,
            h = style.btn_size,
            texture_name = def[1],
            tooltip = def[2],
            on_event = def[3],
        })
    end
    return buttons
end

local RENAME_FIELD_MIN_W = 3.5

sbz_ui.register_page("waypoints", {
    build = function(player, ctx, style)
        local player_name = player:get_player_name()
        local waypoints = get_waypoint_data(player)
        local sel = waypoints.selected or 1
        local waypoint = waypoints.data[sel] or {}
        local temp = get_temp(player_name)[sel] or {}
        local default_name = S("Waypoint @1", sel)

        local selectors = gui.VBox({ spacing = BTN_SPACING })
        for i = 1, COUNT do
            selectors[i] = gui.ImageButton({
                w = style.btn_size,
                h = style.btn_size,
                texture_name = ((i == sel) and "ui_blue_icon_background.png^" or "") .. "ui_" .. i .. "_icon.png",
                tooltip = S("Select Waypoint #@1", i),
                on_event = function(p, c)
                    if sel == i then return false end
                    local data = get_waypoint_data(p)
                    data.selected = i
                    data.data[i] = data.data[i] or {} -- Empty data is not saved, selection included
                    set_waypoint_data(p, data)
                    c.form.rename_box = nil
                    sbz_ui.play_click(p:get_player_name())
                    return true
                end,
            })
        end

        local info = gui.VBox({
            spacing = INFO_LABEL_SPACING,
            expand = true,
            gui.Image({ w = 1, h = 1, texture_name = "waypoint_icon.png", align_h = "left" }),
            gui.Label({ label = waypoint.active and S("Waypoint active") or S("Waypoint inactive") }),
            gui.Label({ label = S("World position") .. ": " .. core.pos_to_string(waypoint.world_pos or vector.new()) }),
            gui.Label({ label = S("Name") .. ": " .. (waypoint.name or default_name) }),
            gui.Label({ label = S("HUD text color") .. ": " .. hud_colors[waypoint.color or 1][3] }),
        })

        local confirm_rename = edit_slot(sel, function(w, _, t, c)
            t[sel] = t[sel] or {}
            t[sel].edit = false
            w.name = c.form.rename_box
        end, true)

        local bottom = gui.VBox({ spacing = BTN_SPACING, align_h = "right" })
        if temp.edit then
            bottom[#bottom + 1] = gui.HBox({
                spacing = BTN_SPACING,
                gui.Field({
                    name = "rename_box",
                    default = waypoint.name or default_name,
                    min_w = RENAME_FIELD_MIN_W,
                    h = style.btn_size,
                    on_key_enter = confirm_rename,
                }),
                gui.ImageButton({
                    w = style.btn_size,
                    h = style.btn_size,
                    texture_name = "sbz_checkmark.png",
                    tooltip = S("Finish editing"),
                    on_event = confirm_rename,
                }),
            })
        end
        local actions = gui.HBox({ spacing = BTN_SPACING, align_h = "right" })
        for _, button in ipairs(action_buttons(player, style, sel, waypoint)) do
            actions[#actions + 1] = button
        end
        bottom[#bottom + 1] = actions

        return gui.VBox({
            gui.Label({ label = S("Waypoints") }),
            gui.HBox({ spacing = 0.4, selectors, info }),
            bottom,
        }),
            { draw_inventory = not style.is_lite_mode }
    end,
})

-- Inserted first so the HUD elements exist before other join callbacks run;
-- core.register_on_joinplayer has no way to request an earlier position.
table.insert(core.registered_on_joinplayers, 1, function(player)
    local player_name = player:get_player_name()
    local waypoints = get_waypoint_data(player)

    waypoints_temp[player_name] = {}
    for i = 1, COUNT do
        update_hud(player, waypoints, waypoints_temp[player_name], i)
    end
end)

core.register_on_leaveplayer(function(player)
    waypoints_temp[player:get_player_name()] = nil
end)
