local S = core.get_translator("sbz_abyss")

---@class sbz_realms
sbz_realms = {
    realm_type = {},
    realm = {},
    players = {},
    area_sizes = {},
    loot_tables = {},
    timers = {},
    area_of_effect = { effects = {} },
    prefab_cache = {},
}

---Register a realm type. Does nothing and returns false when a required key is missing.
---@param realm_type string
---@param data sbz_realms.RealmDefinition
---@return false? failed
function sbz_realms.register_realm(realm_type, data)
    local realm = { realm_type = realm_type }
    realm.on_enter = {}
    realm.on_exit = {}
    realm.on_in = {}
    realm.generator = {}

    --This table will exit if not all entries are init
    local required = { "room_size", "room_spawn_pos", "entry_point" }
    for _, key in ipairs(required) do
        if not data[key] then return false end
    end

    --This set set what elements get copied
    local copy = {
        "room_size",
        "room_spawn_pos",
        "entry_point",
        "pool",
        "bulk",
        "no_protect",
        "no_teleport_items",
        "no_fly",
        "timer",
        "prefab_load",
    }
    for _, key in ipairs(copy) do
        if data[key] then realm[key] = data[key] end
    end

    if type(realm.hud) ~= "table" then realm.hud = {} end
    if type(data.hud) == "table" then realm.hud = data.hud end

    if type(data.loot_table) == "table" then sbz_realms.loot_tables[realm_type] = data.loot_table end

    --initialize multiplexers
    sbz_realms._make_mux("on_player_enter_container", "on_enter", realm)
    sbz_realms._make_mux("on_player_exit_container", "on_exit", realm)
    sbz_realms._make_mux("on_player_in_container", "on_in", realm)
    sbz_realms._make_mux("on_reset_realm", "on_reset", realm)

    local conf_default_check = function(key, value, pos)
        local actions = sbz_realms.get_actions(pos)
        if value == true and key == "vis" or key == "invis" then
            local group
            if key == "vis" then
                group = "group:action_node_inv"
            else
                group = "group:action_node"
            end
            if not actions then return end
            for k, v in pairs(core.find_nodes_in_area(actions.apos.min, actions.apos.max, { group })) do
                local s = core.get_node(v)
                local newname
                if s.name:sub(-4) == "_inv" then
                    newname = s.name:sub(1, -5)
                else
                    newname = s.name .. "_inv"
                end
                core.swap_node(v, { name = newname, param1 = s.param1, param2 = s.param2 })
            end
        end
        return false
    end

    realm.conf_def = {
        { type = "button", id = "vis", name = "Make actions visible", default = "", check = conf_default_check },
        { type = "button", id = "invis", name = "Make actions invisible", default = "", check = conf_default_check },
        {
            type = "button",
            id = "reload",
            name = "Reload realm",
            default = "",
            check = function(key, value, pos)
                local actions = sbz_realms.get_actions(pos)
                if value == true and key == "reload" and actions and actions.realm then
                    local players = core.get_connected_players()
                    for _, v in pairs(players) do
                        sbz_realms.check_player(v, true)
                    end
                end
            end,
        },
        {
            type = "button",
            id = "param2",
            name = "reset param2",
            default = "",
            check = function(key, value, pos)
                local actions = sbz_realms.get_actions(pos)
                if value == true and key == "param2" and actions and actions.realm then
                    do
                        local minp = actions.apos.min
                        local maxp = actions.apos.max

                        if minp and maxp then
                            core.load_area(minp, maxp)

                            local vm = core.get_voxel_manip()
                            local emin, emax = vm:read_from_map(minp, maxp)
                            local area = VoxelArea:new({ MinEdge = emin, MaxEdge = emax })

                            local voxel_data = vm:get_data()
                            local param2_data = vm:get_param2_data()
                            local changed = false

                            for z = minp.z, maxp.z do
                                for y = minp.y, maxp.y do
                                    for x = minp.x, maxp.x do
                                        local index = area:index(x, y, z)

                                        if param2_data[index] == 0 then
                                            local node_name = core.get_name_from_content_id(voxel_data[index])
                                            local def = core.registered_nodes[node_name]

                                            if
                                                def
                                                and def.palette
                                                and (
                                                    def.paramtype2 == "color"
                                                    or def.paramtype2 == "colorwallmounted"
                                                    or def.paramtype2 == "colorfacedir"
                                                )
                                            then
                                                param2_data[index] = 240
                                                changed = true
                                            end
                                        end
                                    end
                                end
                            end

                            if changed then
                                vm:set_param2_data(param2_data)
                                vm:write_to_map(true)
                            end
                        end
                    end
                end
            end,
        },
    }
    if realm.conf_def and type(data.conf) == "table" then
        for i = 1, #data.conf do
            realm.conf_def[#realm.conf_def + 1] = data.conf[i]
        end
    end

    --Prefab management
    if type(data.prefabs) == "table" then
        realm.prefab_stack = {}
        for k, v in pairs(data.prefabs) do
            if type(v.name) == "string" then
                if type(v.file) == "string" then
                    realm.prefab_stack[v.name] = sbz_realms.load_prefab_from_file(v.file)
                elseif type(v.base64) == "string" then
                    realm.prefab_stack[v.name] = sbz_realms.deserialize_prefab("._noone", v.base64, true)
                elseif type(v.raw) == "table" then
                    realm.prefab_stack[v.name] = v.raw
                end
            end
        end
    end

    --Generation

    if data.set_wall or data.set_floor then
        -- if the floor is not set set it to the wall
        local wall = data.set_wall
        local floor = data.set_floor
        if floor == nil then floor = wall end
        if type(wall) == "string" then wall = { name = wall } end
        if type(floor) == "string" then floor = { name = floor } end
        realm.set_wall = wall
        realm.set_floor = floor

        realm.generator[#realm.generator + 1] = function(pos, maxpos, id, realm)
            core.load_area(pos, maxpos)
            local vm = core.get_voxel_manip()
            local emin, emax = vm:read_from_map(pos, maxpos)
            local area = VoxelArea:new({ MinEdge = emin, MaxEdge = emax })
            local data = vm:get_data()
            local param2_data = vm:get_param2_data()
            local wall_id = core.get_content_id(realm.set_wall.name)
            local floor_id = core.get_content_id(realm.set_floor.name)
            local wall_param2 = realm.set_wall.param2 or 240
            local floor_param2 = realm.set_floor.param2 or 240

            for z = pos.z, maxpos.z do
                for y = pos.y, maxpos.y do
                    for x = pos.x, maxpos.x do
                        local index = area:index(x, y, z)
                        if x == pos.x or x == maxpos.x or y == maxpos.y or z == pos.z or z == maxpos.z then
                            data[index] = wall_id
                            param2_data[index] = wall_param2
                        elseif y == pos.y then
                            data[index] = floor_id
                            param2_data[index] = floor_param2
                        end
                    end
                end
            end

            vm:set_data(data)
            vm:set_param2_data(param2_data)
            vm:write_to_map(true)
        end
    end

    if type(data.prefab_load) == "table" then
        if data.prefab_load.type == "random" then
            realm.generator[#realm.generator + 1] = function(pos, maxpos, id, realm)
                local count = 0
                for k, v in pairs(realm.prefab_stack) do
                    count = count + 1
                end
                local pick = math.random(1, count)
                count = 1
                for k, v in pairs(realm.prefab_stack) do
                    if pick == count then
                        sbz_realms.load_prefab(pos, maxpos, v, realm)
                        return
                    end
                    count = count + 1
                end
            end
        end
        if data.prefab_load.type == "single" then
            realm.generator[#realm.generator + 1] = function(pos, maxpos, id, realm)
                if type(realm.prefab_load.name) == "string" and realm.prefab_stack[realm.prefab_load.name] then
                    sbz_realms.load_prefab(pos, maxpos, realm.prefab_stack[realm.prefab_load.name], realm)
                end
            end
        end
    end

    if data.generate_area ~= nil then realm.generator[#realm.generator + 1] = data.generate_area end

    --Protection management
    if data.protect then
        realm.generator[#realm.generator + 1] = function(pos, maxpos, id, realm)
            local proid = areas:add(".sbz_realms", "", pos, maxpos)
            if data.protect_open then areas.areas[proid].open = true end
            areas:save()
        end

        sbz_realms._add_mux("on_reset", realm, function(_, id, realm)
            local state = sbz_realms.get_state(id, "prot_area_id")
            for k, v in pairs(areas:getAreasAtPos(sbz_area_containers.get_room_pos_by_id(id).min)) do
                areas:remove(k)
            end
            areas:save()
        end)
    end

    -- multiplex function
    if #realm.generator > 0 then
        realm.generate_area = function(pos, maxpos, id, data)
            if not data.realm_type then return end
            local realm = sbz_realms.realm[data.realm_type]
            if realm.generator ~= nil then
                for _, generator in ipairs(realm.generator) do
                    if type(generator) == "function" then generator(pos, maxpos, id, realm) end
                end
            end
        end
    end

    --Manage player effects

    if data.no_fly then
        realm.on_enter[#realm.on_enter + 1] = function(player, id, realm)
            sbz_api.no_fly_list[player:get_player_name()] = true
        end
        realm.on_exit[#realm.on_exit + 1] = function(player, id, realm)
            sbz_api.no_fly_list[player:get_player_name()] = false
        end
    end
    if data.no_teleport_items then
        realm.on_enter[#realm.on_enter + 1] = function(player, id, realm)
            sbz_api.no_teleport_items_list[player:get_player_name()] = true
        end
        realm.on_exit[#realm.on_exit + 1] = function(player, id, realm)
            sbz_api.no_teleport_items_list[player:get_player_name()] = false
        end
    end

    if data.skybox then
        realm.skybox = data.skybox
        realm.on_enter[#realm.on_enter + 1] = function(player, id, realm)
            player:set_sky(realm.skybox)
        end
        realm.on_exit[#realm.on_exit + 1] = function(player, id, realm)
            player:set_sky({ fog = { fog_distance = -1, fog_start = -1, fog_color = "#00000000" } })
            sbz_api.reset_skybox(player)
        end
    end

    --automate monoid copying
    local monoids = {
        "gravity",
        "speed",
        "fly",
        "jump",
        "saturation",
        "light",
        "acceleration_air",
        "noclip",
        "collisionbox",
        "visual_size",
        "sneak_glitch",
        "no_teleport",
    }
    local monoid_multi = { gravity = 1 / sbz_api.gravity, light = 1 / 14 }

    for _, key in ipairs(monoids) do
        if data[key] ~= nil then
            realm[key] = data[key]
            realm.monoids = monoids --sets realm.monoids only if used so as to save resources
        end
    end

    if realm.monoids then
        if monoid_multi then realm.monoid_multi = monoid_multi end

        realm.on_enter[#realm.on_enter + 1] = function(player, id, realm)
            for _, key in ipairs(realm.monoids) do
                local value = realm[key]
                if value ~= nil then
                    if type(value) == "number" and realm.monoid_multi[key] then
                        value = value * realm.monoid_multi[key]
                    end
                    player_monoids[key]:add_change(player, value, "sbz_realms:" .. key)
                end
            end
        end

        realm.on_exit[#realm.on_exit + 1] = function(player, id, realm)
            for _, key in ipairs(realm.monoids) do
                if realm[key] then player_monoids[key]:del_change(player, "sbz_realms:" .. key) end
            end
        end
    end

    --Manage reset timers
    local t = data.timer
    if type(t) == "table" then
        if type(t.length) == "number" then
            sbz_realms.register_timer("sbz_abyss_timer", function(id, name, length, rid)
                sbz_realms.reset_realm(rid)
            end)
            table.insert(realm.hud, {
                name = "sbz_abyss:timer",
                def = {
                    type = "text",
                    position = { x = 0.1, y = 0.95 },
                    offset = { x = 0, y = 0 },
                    alignment = { x = 0, y = 0 },
                    number = 0xFFFFFF,
                    text = "",
                },
            })
            table.insert(realm.hud, {
                name = "sbz_abyss:timer_overlay",
                def = {
                    type = "image",
                    position = { x = 0.1, y = 0.95 },
                    offset = { x = 0, y = 0 },
                    alignment = { x = 0, y = 0 },
                    scale = { x = 12, y = 1 },
                    z_index = -100,
                    text = "black.png",
                },
            })

            sbz_realms._add_mux("on_enter", realm, function(player, id, realm)
                local ids = sbz_realms.get_timer_by_arg("sbz_abyss_timer", 1, id)
                if #ids == 0 then sbz_realms.start_timer("sbz_abyss_timer", realm.timer.length, id) end
            end)
            sbz_realms._add_mux("on_in", realm, function(player, id, realm)
                local ids = sbz_realms.get_timer_by_arg("sbz_abyss_timer", 1, id)
                if #ids == 1 then
                    local timer = sbz_realms.get_timer_by_id(ids[1])
                    if not timer then return end
                    local remaining = timer.length - core.get_gametime()
                    local name = player:get_player_name()
                    if realm._hud and realm._hud[name] and realm._hud[name]["sbz_abyss:timer"] then
                        player:hud_change(
                            realm._hud[name]["sbz_abyss:timer"],
                            "text",
                            S("Time remaining: ") .. sbz_realms.fmt_hhmmss(remaining)
                        )
                    end
                end
            end)
        end
    end

    sbz_realms._add_mux("on_enter", realm, function(player, id, realm)
        unlock_achievement(player:get_player_name(), "qid_" .. realm.realm_type)
    end)

    --Manage HUDs
    sbz_realms._add_mux("on_enter", realm, function(player, id, realm)
        local name = player:get_player_name()
        if type(realm.hud) ~= "table" then return end
        if not realm._hud then realm._hud = {} end
        if not realm._hud[name] then realm._hud[name] = {} end

        for k, v in pairs(realm.hud) do
            if v.name and type(v.def) == "table" then realm._hud[name][v.name] = player:hud_add(v.def) end
        end
    end)

    sbz_realms._add_mux("on_exit", realm, function(player, id, realm)
        local name = player:get_player_name()
        if not realm._hud or type(realm._hud[name]) ~= "table" then return end
        for k, v in pairs(realm._hud[name]) do
            player:hud_remove(v)
        end
    end)

    -- Manage the on_things

    sbz_realms._add_mux("on_enter", realm, data.on_player_enter_container)
    sbz_realms._add_mux("on_exit", realm, data.on_player_exit_container)
    sbz_realms._add_mux("on_in", realm, data.on_player_in_container)
    sbz_realms._add_mux("on_reset", realm, data.on_realm_reset)

    sbz_realms.realm[realm_type] = realm
end

--Multiplexers because I need them a lot

---Create the callback list `mux_name` and the dispatcher `mux_function` on a realm.
---@param mux_function sbz_realms.MuxFunction
---@param mux_name sbz_realms.MuxList
---@param realm sbz_realms.Realm
function sbz_realms._make_mux(mux_function, mux_name, realm)
    if not realm._mux_data then realm._mux_data = {} end
    realm[mux_name] = {}
    realm._mux_data[mux_function] = mux_name
    realm[mux_function] = function(mux_name, player, id, realm)
        if realm ~= nil then
            if realm[mux_name] ~= nil then
                for _, torun in ipairs(realm[mux_name]) do
                    if type(torun == "function") then torun(player, id, realm) end
                end
            end
        end
    end
end

---Append a callback to a realm's list; nil is ignored.
---@param mux_name sbz_realms.MuxList
---@param realm sbz_realms.Realm
---@param data (sbz_realms.RealmCallback|sbz_realms.ResetCallback)?
function sbz_realms._add_mux(mux_name, realm, data)
    if data then table.insert(realm[mux_name], data) end
end

---Run a realm's dispatcher. Does nothing if the realm type is not registered.
---@param mux_function sbz_realms.MuxFunction
---@param player PlayerRef|"" Empty string for realm resets.
---@param id integer? Container id. Nil only when `realm_type` is nil, which makes the call a no-op.
---@param realm_type string|false|nil
function sbz_realms._run_mux(mux_function, player, id, realm_type)
    local realm = sbz_realms.realm[realm_type]
    if
        type(sbz_realms.realm) == "table"
        and type(sbz_realms.realm[realm_type]) == "table"
        and type(sbz_realms.realm[realm_type][mux_function]) == "function"
    then
        sbz_realms.realm[realm_type][mux_function](realm._mux_data[mux_function], player, id, realm)
    end
end

--Protection stuff
areas:registerProtectionCondition(function(pos1, pos2, name)
    local pos = vector.add(
        pos1,
        vector.floor(vector.divide(vector.add(vector.subtract(pos2, pos1), vector.new(1, 1, 1)), vector.new(2, 2, 2)))
    )

    local ids = sbz_room_containers.room_areastore:get_areas_for_pos(pos, true, false)
    if not next(ids) then return end
    local id = { id = next(ids) } -- Idk why this is needed
    local realm_type = sbz_realms.get_realm_type_by_id(id.id)
    if not realm_type then return end
    local realm = sbz_realms.realm[realm_type]
    if not realm then return end
    if realm.no_protect then return false, S("You are not allowed to protect this area") end
end)

--Enter exit functions

---Teleport a player out of the realm room they are in, back to its container.
---@param pos vector Player position.
---@param player PlayerRef
function sbz_realms.exit_realm(pos, player)
    -- Make it so we don't have to duplicate code
    sbz_area_containers.exit_room(pos, player)

    -- Recheck the container property
    sbz_realms.check_player(player)
end

---Teleport a player into a realm, generating the room when `id` does not name an existing one.
---@param pos vector Container node position; the new room is linked to it.
---@param player PlayerRef
---@param id integer? Room id from the container's meta; 0 or nil if not generated yet.
---@param realm_type string
function sbz_realms.enter_realm(pos, player, id, realm_type)
    local realm = sbz_realms.realm[realm_type]
    if not realm then return end
    if not sbz_area_containers.room_exists(id) then id = sbz_realms.generate_realm(pos, realm_type) end
    local apos = sbz_area_containers.get_room_pos_by_id(id)
    if apos then core.load_area(apos.min, apos.max) end
    sbz_area_containers.teleport_to_room(player, id, realm.room_size, realm.room_spawn_pos, realm.entry_point)

    -- Recheck the container property
    sbz_realms.check_player(player)
end

--Pool stuff

---Pick a random realm type from a pool.
---@param pool string
---@return string? realm_type Nil if the pool is empty.
function sbz_realms.select_realm_from_pool(pool)
    local count = 0
    for k, v in pairs(sbz_realms.realm) do
        if sbz_realms.realm[k].pool and sbz_realms.realm[k].pool == pool then count = count + 1 end
    end

    local pick = math.floor(math.random() * count)
    count = 0
    for k, v in pairs(sbz_realms.realm) do
        if sbz_realms.realm[k].pool and sbz_realms.realm[k].pool == pool then
            if pick == count then return k end
            count = count + 1
        end
    end
end

---List registered realm types.
---@param pool string? Only realms of this pool; all realms when nil or empty.
---@return string[]
function sbz_realms.get_realms(pool)
    local out = {}
    for k, v in pairs(sbz_realms.realm) do
        if sbz_realms.realm[k].pool and sbz_realms.realm[k].pool == pool or pool == "" or pool == nil then
            table.insert(out, k)
        end
    end
    return out
end

--Loot Manager

---@param table sbz_realms.LootAmount
---@param scale number?
---@return integer
local function process_loot_entry(table, scale)
    local s = scale or 1
    local count = 0
    for k, v in pairs(table) do
        if type(v) == "table" then count = count + math.random(v.min, v.max) end
    end
    if type(table.shift) == "number" then count = count + table.shift end
    if type(table.scale) == "number" then count = count * table.scale end
    if type(table.floor) == "number" and table.floor > count then count = table.floor end
    if type(table.ceil) == "number" and table.ceil < count then count = table.ceil end
    return math.floor((count * s) + 0.5)
end

local function add_item_random(inv, count, item)
    local size = inv:get_size("main")
    local stop = 0
    local flag = false
    if inv:room_for_item("main", item) then
        while flag == false and stop < 1000 do
            local i = math.random(1, size)
            local slot = inv:get_stack("main", i)
            local slotname = slot:get_name()
            if slotname == item or slotname == "" then
                if count > slot:get_free_space() then
                    slot:set_count(slot:get_stack_max())
                else
                    slot:set_count(slot:get_count() + count)
                end
                if slotname == "" then slot:set_name(item) end
                inv:set_stack("main", i, slot)
                flag = true
            end
            stop = stop + 1
        end
    end
end

---Fill the "main" list of an inventory with random items from loot tables.
---@param inv InvRef
---@param groups string[] Loot table names, e.g. `{ "main", realm_type }`.
---@param scale number? Multiplier for item counts. Default 1.
function sbz_realms.generate_loot(inv, groups, scale)
    local s = scale or 1
    for _, group in pairs(groups) do
        if type(sbz_realms.loot_tables[group]) == "table" then
            for p, e in pairs(sbz_realms.loot_tables[group]) do
                local how_many = process_loot_entry(e.how_many)
                for i = 0, how_many do
                    add_item_random(inv, process_loot_entry(e.how_much, s), e.name)
                end
            end
        end
    end
end

--Realm management

---Create a room for a realm and link it to a container node.
---@param pos vector Container node position.
---@param realm_type string
---@return integer? id Nil when no room could be created.
function sbz_realms.generate_realm(pos, realm_type)
    local meta = core.get_meta(pos)
    local realm = sbz_realms.realm[realm_type]
    local data = {
        realm_type = realm_type,
        room_size = realm.room_size,
        room_spawn_pos = realm.room_spawn_pos,
        generate_area = realm.generate_area,
    }
    local id = sbz_area_containers.new_room(".sbz_abyss:" .. realm_type, data)
    if id ~= false then
        meta:set_int("linked", 1)
        sbz_room_containers.room_container_links[id] = core.hash_node_position(pos)
        meta:set_int("id", id)
        return id
    else
        meta:set_string("infotext", S("Something went wrong when creating the room, so this points to nothing"))
    end
end

---Eject players from a realm room and regenerate it.
---@param id integer
function sbz_realms.reset_realm(id)
    local players = core.get_connected_players()
    for _, v in pairs(players) do
        local pos = v:get_pos()
        local pid = sbz_realms.get_realm_id_by_pos(pos)
        if pid == id then sbz_realms.exit_realm(pos, v) end
    end

    sbz_realms._run_mux("on_reset_realm", "", id, sbz_realms.get_realm_type_by_id(id))
    table.remove(sbz_realms.realm_type, id)

    local apos = sbz_area_containers.get_room_pos_by_id(id)
    local realm_type = sbz_realms.get_realm_type_by_id(id)
    local realm = (sbz_realms.realm and realm_type) and sbz_realms.realm[realm_type] or nil

    if apos and realm then
        core.load_area(apos.min, apos.max)
        sbz_realms.set_area_to_air(apos.min, apos.max)
        realm.generate_area(apos.min, apos.max, id, {
            realm_type = realm.realm_type,
            room_size = realm.room_size,
            room_spawn_pos = realm.room_spawn_pos,
            generate_area = realm.generate_area,
        })
    end
end

---@param id integer
function sbz_realms.delete_realm(id)
    sbz_realms.reset_realm(id)
    table.remove(sbz_realms.realm_type, id)
    sbz_area_containers.delete_room(id)
end

--realm state tools

---Store a value in the room's persistent realm state (room meta `realm_data`).
---@param id integer
---@param key string
---@param value any Must be serializable.
---@return false? failed False if the room does not exist.
function sbz_realms.set_state(id, key, value)
    local apos = sbz_area_containers.get_room_pos_by_id(id)
    if not apos then return false end
    local meta = core.get_meta(apos.min)
    if meta:get_int("realm_link") == 0 then
        meta:set_int("realm_link", 1)
        meta:set_int("realm_id", id)
    end
    local state = core.deserialize(meta:get_string("realm_data"), true)
    if state == nil then state = {} end

    state[key] = value
    --     core.chat_send_all(dump(state))
    meta:set_string("realm_data", core.serialize(state))
end

---@param id integer
---@param key string
---@return any value False if the room does not exist, nil if unset.
function sbz_realms.get_state(id, key)
    local apos = sbz_area_containers.get_room_pos_by_id(id)
    if not apos then return false end
    local meta = core.get_meta(apos.min)
    if meta:get_int("realm_link") == 0 then
        meta:set_int("realm_link", 1)
        meta:set_int("realm_id", id)
    end
    local state = core.deserialize(meta:get_string("realm_data"), true) or {}
    return state[key]
end

--Player state

---@param pos vector
---@return integer? id Container id of the room containing `pos`.
function sbz_realms.get_realm_id_by_pos(pos)
    local ids = sbz_room_containers.room_areastore:get_areas_for_pos(pos, true, false)
    if not next(ids) then return end
    return next(ids) -- if there are multiple ids the code has a problem, I won't concern myself with such things however
end

---Look up the realm type of a room, caching it in `sbz_realms.realm_type`.
---@param id integer? Container id.
---@return string|false|nil realm_type Nil or false when the room has no linked container.
function sbz_realms.get_realm_type_by_id(id)
    -- It need the id of the container
    if not id then return end
    if not sbz_room_containers.room_container_links[id] then return end
    local pos = core.get_position_from_hash(sbz_room_containers.room_container_links[id])
    if not pos then return end
    if type(sbz_realms.realm_type[id]) ~= "string" then
        local link = sbz_room_containers.room_container_links[id]
        if link == nil then return false end
        local ppos = core.get_position_from_hash(link)

        if ppos == nil then return false end
        local meta = core.get_meta(ppos)
        if type(meta:get_string("realm_type")) == "string" then
            sbz_realms.realm_type[id] = meta:get_string("realm_type")
        else
            return false
        end
    end
    return sbz_realms.realm_type[id]
end

local storage = core.get_mod_storage()
sbz_api.allow_players_in_abyss = {}
function sbz_api.check_abyss_state(player_name)
    local pstate = sbz_api.allow_players_in_abyss
    local player_state
    if type(pstate) == "table" and pstate[player_name] then
        player_state = pstate[player_name].state
    end
    if player_state ~= "" and player_state ~= nil then
        unlock_achievement(player_name, "qid_new_beginnings")
    end
    return player_state
end

--Timer managers

local active_timers = core.deserialize(storage:get_string("active_timers"), true) --[[@as sbz_abyss.ActiveTimers?]]
if active_timers == nil then active_timers = {} end

---@param name string
---@param todo sbz_realms.TimerCallback
function sbz_realms.register_timer(name, todo)
    sbz_realms.timers[name] = { todo = todo }
end

---Schedule a persistent timer. The extra arguments are saved and passed to the callback.
---@param name string Name given to `register_timer`.
---@param length number Delay in seconds of game time.
---@param ... any
---@return integer? id Nil if no such timer is registered.
function sbz_realms.start_timer(name, length, ...)
    if
        sbz_realms.timers[name]
        and type(sbz_realms.timers[name].todo) == "function"
        and type(active_timers) == "table"
    then
        local args = {}
        local n = select("#", ...)
        args._n = n
        for i = 1, n do
            args[i] = select(i, ...)
        end
        if type(active_timers.id) == "number" then
            active_timers.id = active_timers.id + 1
        else
            active_timers.id = 1
        end

        active_timers[active_timers.id] = { name = name, length = core.get_gametime() + length, args = args }
        storage:set_string("active_timers", core.serialize(active_timers))
        return active_timers.id
    end
end

---Find active timers by one of their saved arguments.
---@param name string
---@param n integer Argument index.
---@param equals any
---@return integer[] ids
function sbz_realms.get_timer_by_arg(name, n, equals)
    local ids = {}
    for id, timer in pairs(active_timers) do
        if
            type(timer) == "table"
            and type(timer.args) == "table"
            and timer.name == name
            and timer.args[n] == equals
        then
            table.insert(ids, id)
        end
    end
    return ids
end

---@param id integer
---@return sbz_abyss.Timer?
function sbz_realms.get_timer_by_id(id)
    if active_timers and active_timers[id] then return active_timers[id] end
end

local function safe_call(fn, id, name, length, args)
    local n = args._n or 0
    if n == 0 then return fn(id, name, length) end
    -- build vararg list preserving nils
    local a = {}
    for i = 1, n do
        a[i] = args[i]
    end
    -- call by constructing a function that takes the table and expands it via select
    -- since we don't have unpack, use this trampoline to call with the explicit arguments
    return (function(...)
        return fn(...)
    end)(id, name, length, table.unpack and table.unpack(a) or unpack(a))
end

---@param seconds number? Negative or nil is treated as 0.
---@return string # `HH:MM:SS`
function sbz_realms.fmt_hhmmss(seconds)
    seconds = math.max(0, math.floor(seconds or 0))
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = seconds % 60
    return string.format("%02d:%02d:%02d", h, m, s)
end

local function check_and_trigger_timers()
    for id, timer in pairs(active_timers) do
        if type(timer) == "table" and timer.length and timer.length <= core.get_gametime() then
            local fn = sbz_realms.timers and sbz_realms.timers[timer.name] and sbz_realms.timers[timer.name].todo
            safe_call(fn, id, timer.name, timer.length, timer.args)
            active_timers[id] = nil
            storage:set_string("active_timers", core.serialize(active_timers))
        end
    end
end

--Player state managers

---Update which realm a player is in and run the enter/exit/in dispatchers.
---@param player PlayerRef
---@param reset boolean? Run exit then enter even if the realm did not change.
---@param disconnect boolean? Run exit for the current realm and forget the player.
function sbz_realms.check_player(player, reset, disconnect)
    local pos = player:get_pos()
    local player_name = player:get_player_name()
    if not sbz_realms.players[player:get_player_name()] then sbz_realms.players[player:get_player_name()] = {} end

    local id = sbz_realms.get_realm_id_by_pos(pos)
    local lastid = sbz_realms.players[player:get_player_name()].id

    local last_realm_type = sbz_realms.get_realm_type_by_id(lastid)

    --Manage if a player disconnects
    if disconnect then
        local realm_type = sbz_realms.get_realm_type_by_id(id)
        sbz_realms._run_mux("on_player_exit_container", player, id, realm_type)
        sbz_realms.players[player:get_player_name()] = nil
        return
    end

    if not id then
        if id ~= lastid and last_realm_type ~= nil and sbz_realms.realm[last_realm_type] ~= nil then
            sbz_realms.players[player_name] = {}
            sbz_realms._run_mux("on_player_exit_container", player, lastid, last_realm_type)
        end
        return
    end

    local realm_type = sbz_realms.get_realm_type_by_id(id)
    if realm_type ~= nil and sbz_realms.realm[realm_type] ~= nil then
        -- only run if the container id is not the player id
        if id ~= lastid or reset == true then
            sbz_realms.players[player:get_player_name()] = { id = id, realm_type = realm_type }
            if last_realm_type ~= nil and sbz_realms.realm[last_realm_type] ~= nil then
                sbz_realms._run_mux("on_player_exit_container", player, lastid, last_realm_type)
            end
            if reset == true then sbz_realms._run_mux("on_player_exit_container", player, id, realm_type) end
            sbz_realms._run_mux("on_player_enter_container", player, id, realm_type)
        end

        sbz_realms._run_mux("on_player_in_container", player, id, realm_type)
    end
end

core.register_on_joinplayer(function(player, last_login)
    local name = player:get_player_name()
    local state = storage:get_string("_player_abyss_state" .. name)
    if sbz_api.allow_players_in_abyss and state ~= "" then sbz_api.allow_players_in_abyss[name] = { state = state } end
    sbz_realms.check_player(player)
end)

core.register_on_leaveplayer(function(player, last_login)
    local name = player:get_player_name()
    sbz_realms.check_player(player, false, true)
end)

local timer = 0
local timer_max = 0.5
core.register_globalstep(function(dtime)
    timer = timer + dtime
    if timer >= timer_max then
        timer = 0
        check_and_trigger_timers()
        local players = core.get_connected_players()
        for _, v in pairs(players) do
            if
                math.abs(vector.dot(vector.add(v:get_pos(), vector.new(0, 30911, 0)), vector.new(1, 1, 1))) < 20
                and core.get_node(vector.new(0, -30912, 0)).name ~= "sbz_abyss:the_abyssal_core"
            then
                core.set_node(vector.new(0, -30912, 0), { name = "sbz_abyss:the_abyssal_core" })
            end
            if
                type(sbz_api.allow_players_in_abyss[v:get_player_name()]) == "table"
                and sbz_api.allow_players_in_abyss[v:get_player_name()].state == "trapped"
            then
                player_monoids.no_teleport:add_change(v, true, "sbz_realms:add_to_no_teleport")
            else
                player_monoids.no_teleport:del_change(v, "sbz_realms:add_to_no_teleport")
            end
            sbz_realms.check_player(v)
        end
    end
end)
