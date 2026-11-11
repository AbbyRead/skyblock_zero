local S = core.get_translator("sbz_abyss")
local E = core.formspec_escape

local last_stand_on = {}
local last_node_in = {}
local aoe_cache = {}
local aoe_scan_timer = {}
local aoe_last_scan_pos = {}
local aoe_names = {}

-- Rescan AOE when either:
-- a. The player has moved the amount of nodes specified by AOE_MOVE_THRESHOLD, or
-- b. The timer interval specified by AOE_SCAN_INTERVAL has elapsed.
-- When nothing is near, an idle player never rescans.
local AOE_SCAN_INTERVAL = 0.5
local AOE_MOVE_THRESHOLD = 1
-- Max effect radius of any registered effect.
local AOE_RANGE = 20
local AOE_OFFSET = vector.new(AOE_RANGE, AOE_RANGE, AOE_RANGE)
local FEET_OFFSET = vector.new(0, 1, 0)

core.register_globalstep(function(dtime)
    local players = core.get_connected_players()
    for _, player in pairs(players) do
        -- Get what blocks a player is on
        local name = player:get_player_name()
        local ppos = player:get_pos()
        --fixing the stupid lua player placement
        local standing = { x = math.floor(ppos.x + 0.5), y = math.floor(ppos.y - 0.5), z = math.floor(ppos.z + 0.5) }
        local feet = vector.add(standing, FEET_OFFSET)
        local node_on = core.get_node(standing)
        local node_in = core.get_node(feet)
        if node_on.name ~= "ignore" and node_in.name ~= "ignore" then
            local ndef

            ndef = core.registered_nodes[node_on.name]
            if ndef and type(ndef.on_step) == "function" then
                ndef.on_step(player, standing, node_on, last_stand_on[name])
            end

            -- Capture the previous node before overwriting it, so
            -- on_step_off actually fires against it.
            local prev_stand_on = last_stand_on[name]
            if prev_stand_on ~= node_on.name then
                ndef = core.registered_nodes[node_on.name]
                if ndef and type(ndef.on_step_on) == "function" then
                    ndef.on_step_on(player, standing, node_on, prev_stand_on)
                end
                ndef = core.registered_nodes[prev_stand_on]
                if ndef and type(ndef.on_step_off) == "function" then
                    ndef.on_step_off(player, standing, node_on, prev_stand_on)
                end
                last_stand_on[name] = node_on.name
            end

            --on_enter on_enter_node and on_exit_node are like on step on and step off but for when the player is in the node like for example a plant
            -- This should not be realm gated

            ndef = core.registered_nodes[node_in.name]
            if ndef and type(ndef.on_enter) == "function" then
                ndef.on_enter(player, feet, node_in, last_node_in[name])
            end

            if last_node_in[name] ~= node_in.name then
                ndef = core.registered_nodes[node_in.name]
                if ndef and type(ndef.on_enter_node) == "function" then
                    ndef.on_enter_node(player, feet, node_in, last_node_in[name])
                end

                ndef = core.registered_nodes[last_node_in[name]]
                if ndef and type(ndef.on_exit_node) == "function" then
                    ndef.on_exit_node(player, feet, node_in, last_node_in[name])
                end

                last_node_in[name] = node_in.name
            end
        end

        -- Handle AOE: only scan for effect nodes when they can be in range
        if #aoe_names > 0 then
            local cache = aoe_cache[name]
            if type(cache) ~= "table" then
                cache = {}
                aoe_cache[name] = cache
            end

            local do_scan = false
            local last_scan_pos = aoe_last_scan_pos[name]
            if not last_scan_pos then
                do_scan = true
            elseif vector.distance(ppos, last_scan_pos) >= AOE_MOVE_THRESHOLD then
                do_scan = true
            end

            if not do_scan and next(cache) ~= nil then
                aoe_scan_timer[name] = (aoe_scan_timer[name] or 0) + dtime
                if aoe_scan_timer[name] >= AOE_SCAN_INTERVAL then
                    aoe_scan_timer[name] = 0
                    do_scan = true
                end
            end

            if do_scan then
                aoe_last_scan_pos[name] = ppos

                local mins = vector.subtract(ppos, AOE_OFFSET)
                local maxs = vector.add(ppos, AOE_OFFSET)

                local by_name
                local nodes = core.find_nodes_in_area(mins, maxs, aoe_names)
                if #nodes > 0 then
                    by_name = {}
                    for i = 1, #nodes do
                        local n = core.get_node(nodes[i]).name
                        local list = by_name[n]
                        if not list then
                            list = {}
                            by_name[n] = list
                        end
                        list[#list + 1] = nodes[i]
                    end
                end

                for k, v in pairs(sbz_realms.area_of_effect.effects) do
                    local list = by_name and by_name[k]
                    if list or cache[k] == true then
                        if list then
                            cache[k] = true
                            sbz_realms.sort_vectors_by_distance(ppos, list)
                            if type(v) == "function" then v(player, k, list) end
                        else
                            cache[k] = nil
                            if type(v) == "function" then v(player, k, {}) end
                        end
                    end
                end
            end
        end
    end
end)

core.register_on_leaveplayer(function(player)
    local name = player:get_player_name()
    last_stand_on[name] = nil
    last_node_in[name] = nil
    aoe_cache[name] = nil
    aoe_scan_timer[name] = nil
    aoe_last_scan_pos[name] = nil
end)

---Sort positions by distance to `origin`, nearest first. Sorts in place.
---@param origin vector
---@param vectors vector[]
function sbz_realms.sort_vectors_by_distance(origin, vectors)
    local ox, oy, oz = origin.x, origin.y, origin.z
    table.sort(vectors, function(a, b)
        local dx_a, dy_a, dz_a = a.x - ox, a.y - oy, a.z - oz
        local dx_b, dy_b, dz_b = b.x - ox, b.y - oy, b.z - oz
        local da2 = dx_a * dx_a + dy_a * dy_a + dz_a * dz_a
        local db2 = dx_b * dx_b + dy_b * dy_b + dz_b * dz_b
        return da2 < db2
    end)
end

-- The range of this is bound by AOE_RANGE.
---Run `todo` for players near nodes of this type.
---@param nodename string
---@param todo sbz_realms.AoeCallback
function sbz_realms.register_aoe(nodename, todo)
    sbz_realms.area_of_effect.effects[nodename] = todo
    aoe_names = {}
    for k in pairs(sbz_realms.area_of_effect.effects) do
        aoe_names[#aoe_names + 1] = k
    end
end

---Collect the realm context of a position.
---@param pos vector
---@param player core.PlayerRef?
---@param realm_type string? Overrides the realm type looked up from `pos`.
---@return sbz_realms.Actions|false actions False when `pos` is not inside a realm.
function sbz_realms.get_actions(pos, player, realm_type)
    local actions = { has_actions = true, pos = pos }

    actions.id = sbz_realms.get_realm_id_by_pos(pos)
    if not actions.id then return false end
    actions.realm_type = sbz_realms.get_realm_type_by_id(actions.id)
    if realm_type and type(realm_type) == "string" then actions.realm_type = realm_type end
    if not actions.realm_type or actions.realm_type == "" then return false end
    actions.apos = sbz_area_containers.get_room_pos_by_id(actions.id)
    actions.room_size = sbz_area_containers.get_room_size_by_id(actions.id)
    actions.realm = sbz_realms.realm[actions.realm_type]
    actions.node = core.get_node(pos)
    local ndef = core.registered_nodes[core.get_node(pos).name]
    if ndef then
        actions.statename = ndef.sbz_realms_statename
        actions.todo = ndef.sbz_realms_todo
        actions.conf = sbz_realms.get_conf(pos)
    end
    if player then
        actions.player = player
        actions.player_name = player:get_player_name()
    end

    return actions
end

local event = {}

---@param nodename string
---@param statename string
---@param conf sbz_realms.ConfDefinition[]
---@param todo table<sbz_realms.TriggerType, sbz_realms.TriggerCallback>
local function register_action_node(nodename, statename, conf, todo)
    core.register_node(nodename, {
        description = S("Trigger Block") .. " (" .. nodename .. ")",
        drawtype = "glasslike",
        tiles = { { name = "trigger_block.png^[opacity:192", animation = { type = "vertical_frames", length = 0.25 } } },
        use_texture_alpha = "blend",
        post_effect_color = "#a0ffff40",
        post_effect_color_shaded = true,
        paramtype = "light",
        sunlight_propagates = true,
        walkable = false,
        groups = { matter = 1, transparent = 1, action_node = 1, creative = 1, hidden_from_encyclopedia = 1 },
        sbz_realms_statename = statename,
        sbz_realms_todo = todo,
        conf = conf,
        on_enter_node = false,
        on_exit_node = false,
        on_enter = false,
    })
    core.register_node(nodename .. "_inv", {
        description = S("A trigger block. ") .. nodename,
        tiles = { { name = "blank.png" } },
        inventory_image = "trigger_inv.png",
        drawtype = "airlike",
        drop = "",
        paramtype = "light",
        sunlight_propagates = true,
        diggable = false,
        walkable = false,
        buildable_to = true,
        pointable = false,
        is_ground_content = true,
        air = true,
        groups = { transparent = 1, airlike = 1, not_in_creative_inventory = 1, action_node_inv = 1 },

        sbz_realms_statename = statename,
        sbz_realms_todo = todo,
        conf = conf,
        on_enter_node = false,
        on_exit_node = false,
        on_enter = false,
    })
end

---@param actions sbz_realms.Actions|false|nil
---@param ttype sbz_realms.TriggerType?
local function handle_trigger(actions, ttype)
    if not ttype then return end
    if actions == false or actions == nil then return end
    local state
    if actions.statename then
        state = sbz_realms.get_state(actions.id, actions.statename) or {}

        if state.players == nil then state.players = {} end
        if not state.players[actions.player_name] then state.players[actions.player_name] = {} end
    end

    if type(actions.todo[ttype]) == "function" then
        actions.todo[ttype](actions, state, state.players[actions.player_name], ttype)
    end

    if actions.statename then sbz_realms.set_state(actions.id, actions.statename, state) end
end

---Register `todo` to run when a player triggers the node. Registers the node (and its `_inv` variant) if needed.
---@param nodename string
---@param ttype "on_enter"|"on_enter_node"|"on_exit_node"
---@param statename string Realm state key shared by nodes with the same name.
---@param conf sbz_realms.ConfDefinition[] Used only when the node is registered by this call.
---@param todo sbz_realms.TriggerCallback
function sbz_realms.register_trigger(nodename, ttype, statename, conf, todo)
    local trigger
    if ttype == "on_enter" then
        trigger = function(player, feet, node_in)
            local actions = sbz_realms.get_actions(feet, player)
            if not actions then return end
            handle_trigger(actions, "on_enter")
        end
    end
    if ttype == "on_enter_node" then
        trigger = function(player, feet, node_in)
            local actions = sbz_realms.get_actions(feet, player)
            if not actions then return end
            handle_trigger(actions, "on_enter_node")
        end
    end
    if ttype == "on_exit_node" then
        trigger = function(player, feet, node_in)
            local actions = sbz_realms.get_actions(feet, player)
            if not actions then return end
            handle_trigger(actions, "on_exit_node")
        end
    end
    if not trigger then return end

    local ndef

    for _, nodename in ipairs({ nodename, nodename .. "_inv" }) do
        ndef = core.registered_nodes[nodename]
        if not ndef then
            register_action_node(nodename, statename, conf, {})
            ndef = core.registered_nodes[nodename]
        end
        ndef[ttype] = trigger
        if not ndef.sbz_realms_todo then ndef.sbz_realms_todo = {} end
        ndef.sbz_realms_todo[ttype] = todo
    end
end

---Register the handler run by `send_event` for the node.
---@param nodename string
---@param statename string
---@param conf sbz_realms.ConfDefinition[] Used only when the node is registered by this call.
---@param event sbz_realms.TriggerCallback
function sbz_realms.register_event(nodename, statename, conf, event)
    local ndef = core.registered_nodes[nodename]
    local ndef2 = core.registered_nodes[nodename .. "_inv"]
    if not ndef then
        register_action_node(nodename, statename, conf, { event = event })
    else
        ndef.sbz_realms_todo.event = event
        ndef2.sbz_realms_todo.event = event
    end
end

---Run the `event` handler of every node of this type in the player's realm.
---@param nodename string
---@param actions sbz_realms.Actions
---@param state sbz_realms.TriggerState Unused.
---@param ps table<string, any> Unused.
function sbz_realms.send_event(nodename, actions, state, ps)
    for k, v in ipairs(core.find_nodes_in_area(actions.apos.min, actions.apos.max, { nodename, nodename .. "_inv" })) do
        local actions = sbz_realms.get_actions(v, actions.player)
        if not actions then return end
        handle_trigger(actions, "event")
    end
end

---Find the corner of a contiguous blob of `nodename` nodes, scanning down and then along x and z.
---@param pos vector?
---@param nodename string
---@param ax integer X scan direction, 1 or -1.
---@param az integer Z scan direction, 1 or -1.
---@return vector? corner
function sbz_realms.find_blob_org(pos, nodename, ax, az)
    if not pos then return end
    local spos = pos
    local node = nodename
    local stepnode = node
    local x = 0
    local y = 0
    local z = 0
    while stepnode == node do
        y = y + 1
        stepnode = core.get_node(vector.new(spos.x - x, spos.y - y, spos.z - z)).name
    end
    y = y - 1
    stepnode = core.get_node(vector.new(spos.x - x, spos.y - y, spos.z - z)).name
    while stepnode == node do
        x = x + ax
        stepnode = core.get_node(vector.new(spos.x - x, spos.y - y, spos.z - z)).name
    end

    x = x - ax
    stepnode = core.get_node(vector.new(spos.x - x, spos.y - y, spos.z - z)).name
    while stepnode == node do
        z = z + az
        stepnode = core.get_node(vector.new(spos.x - x, spos.y - y, spos.z - z)).name
    end
    z = z - az
    if z == pos.z - az or x == pos.x - az then return end

    return vector.new(spos.x - x, spos.y - y, spos.z - z)
end

---Find nodes of the actions' node type in its room whose configuration has `conf[key] == value`.
---@param actions sbz_realms.Actions
---@param key string
---@param value any
---@return vector[]
function sbz_realms.find_myself_withconf(actions, key, value)
    local nodes = core.find_nodes_in_area(actions.apos.min, actions.apos.max, { actions.node.name })
    local out = {}
    for k, v in ipairs(nodes) do
        local conf = sbz_realms.get_conf(v)
        if conf and conf[key] == value then table.insert(out, v) end
    end

    return out
end

---Rotate `pos` around `org` on the Y axis; Y is unchanged.
---@param pos vector?
---@param org vector?
---@param yaw number? Radians.
---@return vector? rotated Nil if any argument is missing.
function sbz_realms.rotate_vector(pos, org, yaw)
    if not pos or not org or not yaw then return end
    local n = vector.subtract(pos, org)
    local c, s = math.cos(yaw), math.sin(yaw)
    return { x = org.x + (n.x * c - n.z * s), y = pos.y, z = org.z + (n.x * s + n.z * c) }
end

---Replace the room interior with a prefab from the realm's stack.
---@param actions sbz_realms.Actions
---@param prefab_name string
function sbz_realms.swap_prefab(actions, prefab_name)
    if actions and actions.realm and actions.realm.prefab_stack then
        local prefab = actions.realm.prefab_stack[prefab_name]
        if type(prefab_name) == "string" and prefab then
            sbz_realms.load_prefab(actions.apos.min, actions.apos.max, prefab)
        end
    end
end

---Replace the prefab-sized chunk of the room containing `pos`.
---@param actions sbz_realms.Actions
---@param prefab_name string
---@param pos vector
function sbz_realms.swap_prefab_chunk(actions, prefab_name, pos)
    if actions and actions.realm and actions.realm.prefab_stack then
        local prefab = actions.realm.prefab_stack[prefab_name]
        if type(prefab_name) == "string" and prefab then
            local a = prefab.size
            local b = vector.subtract(pos, actions.apos.min)
            local c = { x = math.floor(b.x / a.x), y = math.floor(b.y / a.y), z = math.floor(b.z / a.z) }
            local d = vector.add(actions.apos.min, vector.multiply(a, c))
            sbz_realms.load_prefab(d, vector.add(d, vector.subtract(a, vector.new(1, 1, 1))), prefab)
        end
    end
end
