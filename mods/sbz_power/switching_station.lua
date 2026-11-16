local S = core.get_translator("sbz_power")

---@type string|boolean|nil
local unload_switching_stations = core.settings:get("sbz_switching_station_unload")
if unload_switching_stations == nil or unload_switching_stations == "default" then
    unload_switching_stations = not core.is_singleplayer()
elseif unload_switching_stations == "always" then
    unload_switching_stations = true
else
    unload_switching_stations = false
end

local all_switching_stations = {} -- h(pos) = true|nil

local touched_nodes = {}

local assemble_jobs = {} -- h(pos) = assembly job state
local battery_index = {} -- h(pos) = pooled battery entry

---@type function
local hash = core.hash_node_position
local h = hash
---@type function
local unhash = core.get_position_from_hash
---@type table
local node_defs = core.registered_nodes
---@type function
local IG = core.get_item_group

local wallmounted_to_dir = {
    [0] = vector.new(0, 1, 0),
    [1] = vector.new(0, -1, 0),
    [2] = vector.new(1, 0, 0),
    [3] = vector.new(-1, 0, 0),
    [4] = vector.new(0, 0, 1),
    [5] = vector.new(0, 0, -1),
}

---@type table<integer, integer> Node hash -> network id.
sbz_api.pos2network = {}
---@type table<integer, sbz_api.Network>
sbz_api.networks = {}

local pos2network = sbz_api.pos2network
local networks = sbz_api.networks

local max_net_id = 0
local function get_next_network_id()
    max_net_id = max_net_id + 1
    return max_net_id
end

---@param pos vector
---@return sbz_api.Network? network Nil when unmapped, dirty or stale.
local function get_network(pos)
    local hpos = h(pos)
    if hpos and pos2network[hpos] then
        ---@type sbz_api.Network?
        local net = networks[pos2network[hpos]]
        if net then
            if net.dirty or os.difftime(net.lagstamp, os.time()) > 12 then
                networks[pos2network[hpos]] = nil
                net = nil
            end
            return net
        end
    end
end

---@param start_pos vector
---@param seen table|nil
---@param parent_net_id number|nil
---@param job table|nil
---@return (integer|table)? net_id_or_network Network id, or the network table when `parent_net_id` is given. Nil when aborted because the network changed.
function sbz_api.assemble_network(start_pos, seen, parent_net_id, job)
    local t0 = sbz_api.clock_ms()
    local by_connector = parent_net_id
    seen = seen or {}
    local running = coroutine.running()

    local net_id = parent_net_id or get_next_network_id()
    local network
    if not by_connector then
        if job then job.net_id = net_id end

        networks[net_id] = {
            generators = {},
            machines = {},
            switching_stations = {},
            batteries = {},
            connectors = {},
            subticking_machines = {},
            --            dirty = false
            timer_subtick = math.random(-25, 0) / 10,
            lag = 0,
            lagstamp = os.time(),
            supply = 0,
            demand = 0,
            battery_supply_only = 0,
            battery_max = 0,
            battery_power = 0,
            battery_capacity = 0,
            battery_scan = 1,
            battery_sync = 1,
            battery_priming = true,
            battery_type_count = {},
            special_batteries = {},
            assembling = true,
        }
        network = networks[net_id]
    else
        network = {
            generators = {},
            machines = {},
            switching_stations = {},
            batteries = {},
            connectors = {},
            subticking_machines = {},
            special_batteries = {},
            battery_capacity = 0,
            dirty = false,
        }
    end

    local generators = network.generators
    local machines = network.machines
    local switching_stations = network.switching_stations
    local batteries = network.batteries

    setmetatable(seen, {
        __index = function(t, k)
            return rawget(t, h(k))
        end,
        __newindex = function(t, k, v)
            rawset(t, h(k), v)
        end,
    })

    local queue = Queue.new()
    -- I ask: DO NOT CHANGE THIS TO A STACK in the quest of optimizing
    -- It is there because with a breadth-first search it is easy to guess which machines execute in what order
    -- With a depth first search??? not so much...
    -- ================================================
    -- Okay, on second thought: logic gates are useless
    -- do whatever you want, just make sure you somehow make logic gates work or just deprecate them

    queue:enqueue({ start_pos, vector.zero() })
    seen[start_pos] = true
    pos2network[h(start_pos)] = net_id

    -- inspired somewhat by https://github.com/core-mods/digilines/blob/7d4895d5d4a093041e3e6c8a8676f3b99bb477b7/internal.lua#L99

    local batch_size = 4096
    local nodes_processed = 0

    while not queue:is_empty() do
        if not by_connector and network.dirty then
            networks[net_id] = nil
            if job then job.retry_at = os.time() + 2 end
            return
        end
        local current_pos, dir = unpack(queue:dequeue())
        local nn = (sbz_api.get_or_load_node(current_pos) or {}).name -- node name

        local is_conducting = IG(nn, "pipe_conducts") > 0
        local is_generator = IG(nn, "sbz_generator") > 0
        local is_machine = IG(nn, "sbz_machine") > 0
        local is_battery = IG(nn, "sbz_battery") > 0
        local is_connector = IG(nn, "sbz_connector") > 0
        local is_subticking = IG(nn, "sbz_machine_subticking") > 0
        local is_teleporter = IG(nn, "sbz_power_teleporter") > 0

        if nn == "sbz_power:switching_station" then
            if by_connector then
                touched_nodes[hash(current_pos)] = os.time()
            elseif h(current_pos) ~= h(start_pos) then
                switching_stations[#switching_stations + 1] = current_pos
            end
        -- Battery entry layout: [1] pos, [2] node name, [3] dir,
        -- [4] max capacity, [5] cached power, [6] cached force_off, [7] special=true
        elseif is_battery then
            local entry = { current_pos, nn, dir }
            local def = node_defs[nn]
            if
                def.get_power
                or def.get_battery_id
                or def.get_battery_max
                or def.always_action
                or IG(nn, "limited_battery") > 0
            then
                entry[7] = true
            else
                entry[4] = def.battery_max
                battery_index[h(current_pos)] = entry
                network.battery_capacity = network.battery_capacity + def.battery_max
            end
            batteries[#batteries + 1] = entry
            if entry[7] then network.special_batteries[#network.special_batteries + 1] = entry end
            if not by_connector then network.battery_type_count[nn] = (network.battery_type_count[nn] or 0) + 1 end
        elseif is_generator then
            generators[#generators + 1] = { current_pos, nn, dir }
        elseif is_machine then
            machines[#machines + 1] = { current_pos, nn, dir }
        elseif is_connector then
            local def = core.registered_nodes[nn]
            local node = sbz_api.get_or_load_node(current_pos)

            if def.can_assemble(current_pos, node, dir, network, seen, parent_net_id) then
                pos2network[h(current_pos)] = net_id
                core.registered_nodes[nn].assemble(current_pos, node, dir, network, seen, net_id)
            else
                seen[current_pos] = false
            end
        elseif is_teleporter then
            local def = core.registered_nodes[nn]
            local node = sbz_api.get_or_load_node(current_pos)

            local new_pos = def._sbz_power_teleport(current_pos)
            if new_pos and not seen[new_pos] then
                queue:enqueue({ new_pos, vector.zero() })
                seen[new_pos] = true
            end
        end

        if is_subticking then network.subticking_machines[#network.subticking_machines + 1] = { current_pos, nn } end

        if is_conducting then
            if net_id then pos2network[h(current_pos)] = net_id end
            for i = 0, 5 do
                local dir = wallmounted_to_dir[i]
                local np = vector.offset(current_pos, dir.x, dir.y, dir.z)
                if not seen[np] then
                    seen[np] = true
                    queue:enqueue({ np, dir })
                end
            end
        end

        nodes_processed = nodes_processed + 1
        if running and nodes_processed >= batch_size then
            nodes_processed = 0
            coroutine.yield()
        end
    end

    network.lag = sbz_api.clock_ms() - t0
    network.lagstamp = os.time()
    network.assembling = nil
    if not by_connector then
        if network.dirty then networks[net_id] = nil end
        return net_id
    else
        return network
    end
end

local function format_duration(seconds)
    seconds = math.ceil(seconds)
    if seconds < 60 then return seconds .. "s" end
    if seconds < 3600 then return string.format("%dm %ds", seconds / 60, seconds % 60) end
    return string.format("%dh %dm", seconds / 3600, seconds % 3600 / 60)
end

-- How long the batteries last (or take to fill) if supply and demand stay like in the last tick.
local function battery_estimate(excess, stored, capacity)
    if capacity <= 0 then return "" end
    if excess < 0 and stored > 0 then
        return "\nBatteries empty in: " .. format_duration(stored / -excess * sbz_api.power_tick)
    elseif excess > 0 and stored < capacity then
        return "\nBatteries full in: " .. format_duration((capacity - stored) / excess * sbz_api.power_tick)
    end
    return ""
end

---Run one power tick of the network containing `start_pos`.
---@param start_pos vector Switching station position.
function sbz_api.switching_station_tick(start_pos)
    local hpos = h(start_pos)
    if touched_nodes[hpos] and os.time() - touched_nodes[hpos] < 1 then
        core.get_meta(start_pos):set_string("infotext", S("Inactive (connected to another network)"))
        return
    end

    local job = assemble_jobs[hpos]
    if job and coroutine.status(job.co) ~= "dead" then
        core.get_meta(start_pos):set_string("infotext", S("Calibrating..."))
        return true
    end

    local meta = core.get_meta(start_pos)
    local network_before = get_network(start_pos)

    if network_before ~= nil then
        -- ah batteries
        local excess = (network_before.supply - network_before.battery_supply_only) - network_before.demand
        local net_excess = excess -- excess itself gets used up below while charging the batteries
        local supply = network_before.supply
        local demand = network_before.demand
        local batteries = network_before.batteries
        local n_batteries = #batteries
        if n_batteries > 0 and excess ~= 0 then
            local i = network_before.battery_scan or 1
            if i > n_batteries then i = 1 end
            local scanned = 0
            while excess ~= 0 and scanned < n_batteries do
                local v = batteries[i]
                scanned = scanned + 1
                if v then
                    local position = v[1]
                    local node = v[2]
                    local dir = v[3]
                    local max = v[4]
                    local def = node_defs[node]
                    local current = nil
                    local meta = nil
                    if v[7] then
                        meta = core.get_meta(position)
                        if def.get_power then
                            current = def.get_power(position, node, meta, supply, demand, dir)
                        else
                            current = meta:get_int("power")
                        end
                    else
                        current = v[5]
                    end

                    if max and current then -- if not max then battery has not been ran
                        local set_power = def.set_power
                            or function(pos, node, meta, current_power, supplied_power, dir)
                                meta:set_int("power", supplied_power)
                            end
                        if excess > 0 then -- charging
                            local power_add = max - current
                            if power_add > excess then power_add = excess end
                            excess = excess - power_add
                            if power_add ~= 0 then
                                meta = meta or core.get_meta(position)
                                set_power(position, node, meta, current, current + power_add, dir)
                                if not v[7] then
                                    v[5] = current + power_add
                                    if v[6] ~= 1 then
                                        network_before.battery_power = network_before.battery_power + power_add
                                    end
                                    def.action(position, node, meta, supply, demand, dir)
                                end
                            else
                                network_before.battery_scan = (i % n_batteries) + 1
                            end
                        elseif excess < 0 then -- discharging
                            local power_remove = current
                            if power_remove > -excess then power_remove = -excess end
                            excess = excess + power_remove
                            if power_remove ~= 0 then
                                meta = meta or core.get_meta(position)
                                set_power(position, node, meta, current, current - power_remove, dir)
                                if not v[7] then
                                    v[5] = current - power_remove
                                    if v[6] ~= 1 then
                                        network_before.battery_power = network_before.battery_power - power_remove
                                    end
                                    def.action(position, node, meta, supply, demand, dir)
                                end
                            else
                                network_before.battery_scan = (i % n_batteries) + 1
                            end
                        end
                    end
                end
                i = i + 1
                if i > n_batteries then i = 1 end
            end
        end

        local network_size = #network_before.generators + #network_before.machines + #network_before.batteries

        meta:set_string(
            "infotext",
            string.format(
                "Supply: %s\nDemand: %s\nBattery capacity: %s%s\nLag: %sms\nNetwork Size: %s",
                sbz_api.format_power(network_before.supply - network_before.battery_supply_only),
                sbz_api.format_power(network_before.demand),
                sbz_api.format_power(network_before.battery_supply_only, network_before.battery_max),
                battery_estimate(net_excess, network_before.battery_supply_only, network_before.battery_max),
                math.floor(network_before.lag),
                network_size
            )
        )
    end

    local net_id = pos2network[hpos]
    ---@type sbz_api.Network?
    local network = networks[net_id]

    if network and network.dirty then
        networks[net_id] = nil
        network = nil
    end
    if network == nil then
        local job = assemble_jobs[hpos]
        if job then
            if job.retry_at and os.time() < job.retry_at then
                meta:set_string("infotext", S("Calibrating..."))
                return true
            end
            assemble_jobs[hpos] = nil
        end
        job = { co = nil, net_id = nil }
        job.co = coroutine.create(function()
            sbz_api.assemble_network(start_pos, nil, nil, job)
        end)
        assemble_jobs[hpos] = job
        local ok, err = coroutine.resume(job.co)
        if not ok then
            core.log("error", "Switching station network assembly Coroutine Error: " .. tostring(err))
            assemble_jobs[hpos] = nil
            return true
        end
        if coroutine.status(job.co) ~= "dead" then
            meta:set_string("infotext", S("Calibrating..."))
            return true
        end
        assemble_jobs[hpos] = nil
        network = networks[job.net_id]
        if not network then
            meta:set_string("infotext", S("Calibrating..."))
            return true
        end
    end

    local t0 = sbz_api.clock_ms()

    local generators = network.generators
    local machines = network.machines
    local switching_stations = network.switching_stations
    local batteries = network.batteries

    local profiler = {}

    network.switching_station_pos = start_pos

    local supply = network.battery_power
    local demand = 0
    local battery_max = network.battery_capacity

    if #switching_stations > 0 then
        local pos = vector.copy(start_pos)
        local range = vector.new(5, 5, 5)
        core.add_particlespawner({
            amount = 500,
            time = 0.3,
            texture = "error_particle.png",
            glow = 14,
            pos = pos,
            radius = 0.1,
            acc = { min = -range, max = range },
            vel = { min = -range, max = range },
            drag = { x = 0.5, y = 0.5, z = 0.5 },
        })
        --        networks[net_id] = nil
        core.remove_node(start_pos)
        return false
    end

    local ids = {}
    local now = os.time()
    local battery_loop_t0 = sbz_api.clock_ms()
    local special_power = 0
    local special_batteries = network.special_batteries
    for k, v in ipairs(special_batteries) do
        local position = v[1]
        local node = v[2]
        local meta = core.get_meta(position)
        local d = node_defs[node]
        local id_good = true
        if d.get_battery_id then
            local id = d.get_battery_id(position, meta)
            if ids[id] then id_good = false end
            ids[id] = true
        end
        if meta:get_int("force_off") ~= 1 and id_good then
            v[4] = d.battery_max
            if d.get_battery_max then v[4] = d.get_battery_max(position, meta) end

            if d.always_action then d.action(position, node, meta, supply, demand, v[3]) end

            local battery_power = 0
            if d.get_power then
                battery_power = d.get_power(position, node, meta, supply, demand, v[3])
            else
                battery_power = meta:get_int("power")
            end

            if battery_power ~= v[5] then
                v[5] = battery_power
                if not d.always_action then d.action(position, node, meta, supply, demand, v[3]) end
            end

            battery_max = battery_max + v[4]
            supply = supply + battery_power
            if IG(node, "limited_battery") == 0 then special_power = special_power + battery_power end
        elseif not id_good then
            local battery_power = 0
            if d.get_power then
                battery_power = d.get_power(position, node, meta, supply, demand, v[3])
            else
                battery_power = meta:get_int("power")
            end
            if battery_power ~= v[5] then
                v[5] = battery_power
                d.action(position, node, meta, supply, demand, v[3])
            end
        end
    end
    network.special_battery_power = special_power

    local sync_t0 = sbz_api.clock_ms()
    local n_batteries = #batteries
    local sync_batch = network.battery_priming and math.max(2048, math.ceil(n_batteries / 120))
        or math.max(128, math.ceil(n_batteries / 480))
    if sync_batch > 0 and n_batteries > 0 then
        local i = network.battery_sync or 1
        if i > n_batteries then i = 1 end
        local target = math.min(sync_batch, n_batteries)
        local scanned = 0
        while scanned < target do
            local v = batteries[i]
            if v and not v[7] then
                local position = v[1]
                local meta = core.get_meta(position)
                local power = meta:get_int("power")
                local force = meta:get_int("force_off") == 1
                local was_counted = v[6] ~= 1
                if power ~= v[5] then
                    local old = v[5] or 0
                    v[5] = power
                    if was_counted and not force then network.battery_power = network.battery_power + power - old end
                    node_defs[v[2]].action(position, v[2], meta, 0, 0, v[3])
                end
                if v[6] == nil or (v[6] == 1) ~= force then
                    if v[6] ~= nil and v[5] then
                        if force then
                            network.battery_power = network.battery_power - v[5]
                        else
                            network.battery_power = network.battery_power + v[5]
                        end
                    end
                    v[6] = force and 1 or 0
                end
            end
            scanned = scanned + 1
            i = i + 1
            if i > n_batteries then
                i = 1
                network.battery_priming = false
            end
        end
        network.battery_sync = i
    end

    local battery_loop_lag = (sbz_api.clock_ms() - battery_loop_t0)
    local battery_type_count = network.battery_type_count
    local total_batteries = #batteries
    if total_batteries > 0 then
        for name, count in pairs(battery_type_count) do
            profiler[name] = profiler[name] or {}
            profiler[name].lag = (profiler[name].lag or 0) + battery_loop_lag * count / total_batteries
            profiler[name].count = (profiler[name].count or 0) + count
        end
    end

    network.battery_supply_only = supply -- copy

    for k, v in ipairs(generators) do
        local position = v[1]
        local node = v[2]
        if core.get_meta(v[1]):get_int("force_off") ~= 1 then
            touched_nodes[hash(position)] = now

            local profiler_t0 = sbz_api.clock_ms()
            local action_result = node_defs[node].action(position, node, core.get_meta(position), supply, demand)
            assert(action_result, "You need to return something in the action function... faulty node: " .. node)
            supply = supply + action_result

            profiler[node] = profiler[node] or {}
            profiler[node].generated = (profiler[node].generated or 0) + action_result
            profiler[node].lag = (profiler[node].lag or 0) + (sbz_api.clock_ms() - profiler_t0)
            profiler[node].count = (profiler[node].count or 0) + 1
        end
    end

    for k, v in ipairs(machines) do
        local position = v[1]
        local node = v[2]

        if core.get_meta(v[1]):get_int("force_off") ~= 1 then
            touched_nodes[hash(position)] = now

            local profiler_t0 = sbz_api.clock_ms()

            local action_result = node_defs[node].action(position, node, core.get_meta(position), supply, demand)
            assert(action_result, "You need to return something in the action function... faulty node: " .. node)
            if action_result >= 0 then
                demand = demand + action_result
            else
                supply = supply - action_result
            end

            profiler[node] = profiler[node] or {}
            profiler[node].generated = (profiler[node].generated or 0) - action_result
            profiler[node].lag = (profiler[node].lag or 0) + (sbz_api.clock_ms() - profiler_t0)
            profiler[node].count = (profiler[node].count or 0) + 1
        end
    end

    local t1 = sbz_api.clock_ms()
    local lag = t1 - t0
    if network.lagstamp == os.time() then
        network.lag = network.lag + lag
    else
        network.lag = lag
    end

    network.lagstamp = os.time()
    network.supply = supply
    network.demand = demand
    network.battery_max = battery_max
    network.profiler = profiler
    return true
end

---Run the subticking machines of the network containing `start_pos`.
---@param start_pos vector Switching station position.
function sbz_api.switching_station_sub_tick(start_pos)
    local job = assemble_jobs[h(start_pos)]
    if job and coroutine.status(job.co) ~= "dead" then return end

    local t0 = sbz_api.clock_ms()

    local network = get_network(start_pos)
    if network == nil then return end
    if network.dirty then networks[pos2network[h(start_pos)]] = nil end

    local machines = network.subticking_machines or {}
    local supply = network.supply
    local demand = network.demand
    local profiler = network.profiler or {}
    for k, v in ipairs(machines) do
        local position = v[1]
        local node = v[2]
        touched_nodes[hash(position)] = os.time()
        local profiler_t0 = sbz_api.clock_ms()
        local action_result = node_defs[node].action_subtick(position, node, core.get_meta(position), supply, demand)
        demand = demand + action_result
        profiler[node] = profiler[node] or {}
        profiler[node].generated = (profiler[node].generated or 0) + action_result
        profiler[node].lag = (profiler[node].lag or 0) + (sbz_api.clock_ms() - profiler_t0)
        profiler[node].count = (profiler[node].count or 0) + 1
    end

    local t1 = sbz_api.clock_ms()
    network.lag = network.lag + (t1 - t0)

    network.demand = demand
    network.profiler = profiler
    return true
end

local function profiler_formspec(pos, username)
    local net = get_network(pos)
    if not net then
        core.chat_send_player(username, S("The switching station has not found its network yet, try again in a moment"))
        return
    end
    if not net.profiler then return end
    core.chat_send_player(username, S("[Switching Station] Network ID: ") .. dump(sbz_api.pos2network[h(pos)])) -- use: detect if the network has changed
    local fs = [[
formspec_version[7]
size[12,11]
tablecolumns[text,align=left,width=12;text,align=center,padding=4;text,align=center;text,align=center]
table[0,0;12,10;machines;Type,Amount,Lag,Power,%s;1]
button_exit[0,10;12,1;exit;Exit]
]]
    local table_text = {}

    for k, v in pairs(net.profiler) do
        table_text[#table_text + 1] = k
        table_text[#table_text + 1] = v.count
        table_text[#table_text + 1] = v.lag and (math.floor(v.lag) .. "ms") or "-"
        table_text[#table_text + 1] = v.generated or "-"
    end
    fs = string.format(fs, table.concat(table_text, ","))
    core.show_formspec(username, "sbz_power:switching_station_profiler", fs)
end

core.register_node("sbz_power:switching_station", {
    description = S("Switching Station"),
    sounds = sbz_audio.matter(),
    tiles = { "switching_station.png" },
    groups = { matter = 1, cracky = 1, pipe_connects = 1, pipe_conducts = 1 },
    light_source = 3,

    on_construct = function(pos)
        local meta = core.get_meta(pos)
        meta:set_string("infotext", "Loading....")
    end,
    on_rightclick = function(pos, node, clicker, stack, pointed)
        profiler_formspec(pos, clicker:get_player_name())
    end,
})

do -- Switching Station recipe scope
    local Switching_Station = "sbz_power:switching_station"
    local MP = "sbz_resources:matter_plate"
    local AB = "sbz_resources:antimatter_blob"
    core.register_craft({
        output = Switching_Station,
        recipe = {
            { "", MP, "" },
            { MP, AB, MP },
            { "", MP, "" },
        },
    })
end

core.register_abm({
    label = "Machine activation - switching stations",
    nodenames = { "sbz_power:switching_station" },
    interval = 1,
    chance = 1,
    catch_up = false,
    action = function(pos)
        local pos_hash = hash(pos)
        if not all_switching_stations[pos_hash] then all_switching_stations[hash(pos)] = true end
    end,
})

local timeout_limit = 3 -- seconds

core.register_abm({
    label = "Machine timeout check",
    nodenames = { "group:sbz_machine" },
    interval = timeout_limit,
    chance = 1,
    action = function(pos, node)
        if core.get_item_group(node.name, "sbz_battery") > 0 then return end
        if
            not touched_nodes[hash(pos)]
            or (os.time() - touched_nodes[hash(pos)] >= timeout_limit)
                and core.get_item_group(node.name, "network_always_found") ~= 1
        then
            core.get_meta(pos):set_string("infotext", S("No network found"))
            if node_defs[node.name].stateful then sbz_api.turn_off(pos) end
            if node_defs[node.name].on_timeout then node_defs[node.name].on_timeout(pos, node) end
        end
    end,
})

sbz_api.power_tick = 1
sbz_api.power_subtick = 0.25

local has_monitoring = core.get_modpath("monitoring")
local switching_station_count
if has_monitoring then
    switching_station_count =
        monitoring.gauge("sbz_switching_station_count", S("Number of active switching stations"), { autoflush = true })
end

---@param dtime number
sbz_api.switching_station_globalstep = function(dtime)
    if not sbz_api.enable_switching_station_globalstep then return end
    local get_node = not unload_switching_stations and sbz_api.get_or_load_node or core.get_node
    -- local get_node = core.get_node
    local sw_count = 0

    for k, _ in pairs(all_switching_stations) do
        sw_count = sw_count + 1
        local pos = unhash(k)
        if get_node(pos).name ~= "sbz_power:switching_station" then
            all_switching_stations[k] = nil
        else
            local network = get_network(pos)
            if network then
                network.timer_subtick = (network.timer_subtick or 0) + dtime
                if network.timer_subtick >= sbz_api.power_subtick then
                    network.timer_subtick = 0
                    network.timer_tick = (network.timer_tick or 0) + sbz_api.power_subtick
                    sbz_api.switching_station_sub_tick(pos)
                end
                if (network.timer_tick or 0) >= sbz_api.power_tick then
                    network.timer_tick = 0
                    sbz_api.switching_station_tick(pos)
                end
            else
                sbz_api.switching_station_tick(pos)
            end
        end
    end
    if switching_station_count then switching_station_count.set(sw_count) end
end

core.register_globalstep(sbz_api.switching_station_globalstep)

if has_monitoring then
    local switching_station_lag = monitoring.counter("sbz_switching_station_lag", S("Switching station lag"))
    sbz_api.switching_station_globalstep = switching_station_lag.wraptime(sbz_api.switching_station_globalstep)
end

core.register_globalstep(function()
    for hpos, job in pairs(assemble_jobs) do
        if coroutine.status(job.co) == "dead" then
            if not job.retry_at then assemble_jobs[hpos] = nil end
        else
            local ok, err = coroutine.resume(job.co)
            if not ok then
                core.log("error", "Switching station network assembly Coroutine Error: " .. tostring(err))
                if job.net_id then networks[job.net_id] = nil end
                assemble_jobs[hpos] = nil
            elseif coroutine.status(job.co) == "dead" and not job.retry_at then
                assemble_jobs[hpos] = nil
            end
        end
    end
end)

mesecon.register_on_mvps_move(function(moved_nodes)
    for i = 1, #moved_nodes do
        local moved_node = moved_nodes[i]
        local oldpos = moved_node.oldpos
        local pos = moved_node.pos
        local node = moved_node.node

        if node.name == "sbz_power:switching_station" then
            all_switching_stations[hash(oldpos)] = nil
            all_switching_stations[hash(pos)] = true
            assemble_jobs[hash(oldpos)] = nil
        elseif touched_nodes[hash(oldpos)] then
            touched_nodes[hash(pos)] = touched_nodes[hash(oldpos)]
            touched_nodes[hash(oldpos)] = nil
        end
    end
end)

-- A jumpdrive teleports nodes without firing on_construct/on_destruct, so the
-- cached networks are not invalidated and a station landing on a vacated site
-- would adopt the stale network (wrong members, "No network found", no power).
-- Mark the affected networks dirty so the owning station's tick reassembles
-- them from the world (the reassembly rebuilds every mapping it reaches).
mesecon.register_on_mvps_move(function(moved_nodes)
    for i = 1, #moved_nodes do
        local moved_node = moved_nodes[i]
        local old_hash = hash(moved_node.oldpos)
        local net = get_network(moved_node.pos)
        if net then
            net.dirty = true
        else
            local old_net_id = pos2network[old_hash]
            if old_net_id and networks[old_net_id] then networks[old_net_id].dirty = true end
        end
    end
end)

core.register_chatcommand("toggle_power", {
    description = S("Toggles if switching stations are enabled or not"),
    params = "<yes/no>",

    privs = { ["server"] = true },
    func = function(name, param)
        if core.is_yes(param) then
            sbz_api.enable_switching_station_globalstep = true
            core.chat_send_player(name, S("Enabled switching stations"))
        else
            sbz_api.enable_switching_station_globalstep = false
            core.chat_send_player(name, S("Temporarily disabled switching stations."))
        end
    end,
})

-- MISC api related to sbz_api.assemble_network
---Power stored in the network's batteries, excluding `limited_battery` ones.
---@param start_pos vector Any node of the network.
---@param radius number? Only batteries within this distance of the origin; unlimited by default.
---@return number
function sbz_api.get_power_from_batteries(start_pos, radius)
    radius = radius or math.huge
    local network = get_network(start_pos)
    if network and not network.dirty then
        if radius == math.huge then return network.battery_power + (network.special_battery_power or 0) end
        local radius_vector = vector.new(radius, radius, radius)
        local bat_power = 0
        for k, v in ipairs(network.batteries) do
            local pos = v[1]
            if vector.in_area(pos, -radius_vector, radius_vector) then
                local name = v[2]
                local battery_power = 0
                if core.get_item_group(name, "limited_battery") == 0 then
                    if v[7] then
                        local def = node_defs[name]
                        if def.get_power then
                            battery_power = def.get_power(pos, name, core.get_meta(pos), 0, 0, v[3])
                        else
                            battery_power = core.get_meta(pos):get_int("power")
                        end
                    else
                        battery_power = v[5] or 0
                    end
                    bat_power = bat_power + battery_power
                end
            end
        end
        return bat_power
    end
    return 0
end

---Take up to `power` out of the network's batteries.
---@param start_pos vector Any node of the network.
---@param power number
---@param radius number? Only batteries within this distance of the origin; unlimited by default.
function sbz_api.drain_power_from_batteries(start_pos, power, radius)
    local network = get_network(start_pos)
    radius = radius or math.huge
    local radius_vector = vector.new(radius, radius, radius)
    if network and not network.dirty then
        for k, v in ipairs(network.batteries) do
            local pos = v[1]
            local name = v[2]
            local def = node_defs[name]
            if vector.in_area(pos, -radius_vector, radius_vector) then
                if core.get_item_group(name, "limited_battery") == 0 then
                    local battery_power = 0
                    local meta = nil
                    if v[7] then
                        meta = core.get_meta(pos)
                        if def.get_power then
                            battery_power = def.get_power(pos, name, meta, 0, 0, v[3])
                        else
                            battery_power = meta:get_int("power")
                        end
                    elseif v[5] ~= nil then
                        battery_power = v[5]
                    else
                        meta = core.get_meta(pos)
                        battery_power = meta:get_int("power")
                    end
                    local taken_away = math.min(power, battery_power)
                    if taken_away ~= 0 then
                        meta = meta or core.get_meta(pos)
                        local set_power = def.set_power
                            or function(pos, node, meta, current_power, supplied_power, dir)
                                meta:set_int("power", supplied_power)
                            end
                        set_power(pos, name, meta, battery_power, battery_power - taken_away, v[3])
                        if not v[7] then
                            v[5] = battery_power - taken_away
                            if v[6] ~= 1 then network.battery_power = network.battery_power - taken_away end
                        end
                    end
                    power = power - taken_away
                    if power <= 0 then break end
                end
            end
        end
    end
end

---Update the network's cached power after a battery's stored power was changed elsewhere.
---@param pos vector
---@param new_power number
function sbz_api.battery_power_changed(pos, new_power)
    local entry = battery_index[h(pos)]
    if entry and entry[5] ~= nil then
        local net = networks[pos2network[h(pos)]]
        if net then
            if entry[6] ~= 1 then net.battery_power = net.battery_power + new_power - entry[5] end
            entry[5] = new_power
        end
    end
end

---@param pos vector
---@param force boolean True when the battery was forced off.
function sbz_api.battery_force_changed(pos, force)
    local entry = battery_index[h(pos)]
    if entry then
        local net = networks[pos2network[h(pos)]]
        if net then
            if entry[5] ~= nil then
                if force and entry[6] ~= 1 then
                    net.battery_power = net.battery_power - entry[5]
                elseif not force and entry[6] == 1 then
                    net.battery_power = net.battery_power + entry[5]
                end
            end
            entry[6] = force and 1 or 0
        end
    end
end

---Add a freshly placed node to the adjacent network without reassembling it.
---@param pos vector
---@return boolean? extended False when the node is not part of a network, true when something was added, nil when the network must be reassembled instead.
function sbz_api.network_extend(pos)
    local node = sbz_api.get_or_load_node(pos)
    local nn = node.name
    if not (IG(nn, "pipe_connects") > 0 or IG(nn, "pipe_conducts") > 0) then return false end

    local net = nil
    local net_id = nil
    local any_mapped = false
    for i = 0, 5 do
        local dir = wallmounted_to_dir[i]
        local np = vector.offset(pos, dir.x, dir.y, dir.z)
        local nh = h(np)
        if pos2network[nh] then
            any_mapped = true
            local n = get_network(np)
            if n then
                net = n
                net_id = pos2network[nh]
                break
            end
        end
    end
    if not net then return any_mapped and nil or false end
    if net.assembling then return nil end

    local seen = { [h(pos)] = true }
    local queue = Queue.new()
    queue:enqueue({ pos, vector.zero() })
    local extended = false
    while not queue:is_empty() do
        local p, dir = unpack(queue:dequeue())
        local p_node = sbz_api.get_or_load_node(p)
        local p_name = p_node.name
        if
            p_name == "sbz_power:switching_station"
            or IG(p_name, "sbz_connector") > 0
            or IG(p_name, "sbz_power_teleporter") > 0
        then
            return nil
        end
        local is_conducting = IG(p_name, "pipe_conducts") > 0
        if is_conducting then pos2network[h(p)] = net_id end
        if IG(p_name, "sbz_battery") > 0 then
            local def = node_defs[p_name]
            local entry = { p, p_name, dir }
            if
                def.get_power
                or def.get_battery_id
                or def.get_battery_max
                or def.always_action
                or IG(p_name, "limited_battery") > 0
            then
                entry[7] = true
            else
                entry[4] = def.battery_max
                battery_index[h(p)] = entry
                net.battery_capacity = net.battery_capacity + def.battery_max
            end
            net.batteries[#net.batteries + 1] = entry
            if entry[7] then net.special_batteries[#net.special_batteries + 1] = entry end
            net.battery_type_count[p_name] = (net.battery_type_count[p_name] or 0) + 1
            extended = true
        elseif IG(p_name, "sbz_generator") > 0 then
            net.generators[#net.generators + 1] = { p, p_name, dir }
            extended = true
        elseif IG(p_name, "sbz_machine") > 0 then
            net.machines[#net.machines + 1] = { p, p_name, dir }
            extended = true
        end
        if IG(p_name, "sbz_machine_subticking") > 0 then
            net.subticking_machines[#net.subticking_machines + 1] = { p, p_name }
        end
        if is_conducting then
            for i = 0, 5 do
                local n_dir = wallmounted_to_dir[i]
                local np = vector.offset(p, n_dir.x, n_dir.y, n_dir.z)
                local nh = h(np)
                if not seen[nh] then
                    local other = pos2network[nh]
                    if other and other ~= net_id then return nil end
                    if not other then
                        seen[nh] = true
                        queue:enqueue({ np, n_dir })
                    end
                end
            end
        end
    end
    return extended
end

core.register_on_mods_loaded(function()
    for name, def in pairs(core.registered_nodes) do
        if IG(name, "pipe_connects") > 0 or IG(name, "pipe_conducts") > 0 then
            local og_construct = def.on_construct
            local og_destruct = def.on_destruct
            local og_on_rotate = def.on_rotate
            core.override_item(name, {
                on_construct = function(pos)
                    if sbz_api.network_extend(pos) == nil then
                        iterate_around_pos(pos, function(ipos, dir)
                            if get_network(ipos) then get_network(ipos).dirty = true end
                        end)
                    end

                    if og_construct then return og_construct(pos) end
                end,
                on_destruct = function(pos)
                    iterate_around_pos(pos, function(ipos, dir)
                        if get_network(ipos) then get_network(ipos).dirty = true end
                    end)

                    if og_destruct then return og_destruct(pos) end
                end,
                on_rotate = function(pos, ...)
                    iterate_around_pos(pos, function(ipos, dir)
                        if get_network(ipos) then get_network(ipos).dirty = true end
                    end)
                    if og_on_rotate then return og_on_rotate(pos, ...) end
                end,
            })
        end
    end
end)

sbz_api.get_switching_station_network = get_network

-- debug

---Mark the nodes of a network in an area with debug entities.
---@param p1 vector
---@param p2 vector
---@param net integer Network id.
sbz_api.make_network_visible = function(p1, p2, net)
    p1, p2 = vector.sort(p1, p2)
    local va = VoxelArea(p1, p2)
    local network = networks[net]
    for i in va:iterp(p1, p2) do
        local p = va:position(i)
        if pos2network[core.hash_node_position(p)] == net then core.add_entity(p, "sbz_base:debug_entity") end
    end
end

core.register_chatcommand("teleport_to_laggiest_switching_station", {
    description = S(
        "Teleports to the laggiest switching station, useful to diagnose issues with skyblock zero on multiplayer."
    ),
    privs = { ["server"] = true },
    func = function(name, param)
        local pos = nil
        local max_lag = -math.huge
        for k, v in pairs(networks) do
            local lag = v.lag
            if lag > max_lag then
                max_lag = lag
                pos = v.switching_station_pos
            end
        end
        if pos == nil then return false, S("Could not find a switching station like that") end
        local player = core.get_player_by_name(name)
        if not player then return false end
        player:set_pos(pos)
        return true, S("Done")
    end,
})
