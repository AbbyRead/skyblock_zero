local S = core.get_translator("sbz_instatube")

-- instatube!!
sbz_api.instatube = {}
local instatube = sbz_api.instatube
instatube.networks = {} -- table<id, network>
instatube.pos2network = {} -- table<hpos, ids>
local pos2network = instatube.pos2network

local max_net_id = 0
local function get_next_network_id()
    max_net_id = max_net_id + 1
    return max_net_id
end

instatube.special_insert_logic = {} -- table<nodename, function>, changes if network takes a path
instatube.special_filter_logic = {} -- table<nodename, function>, different in that it accepts the stack as an argument
instatube.special_filter_accepts = {} -- table<nodename, function>, returns the item names a filter accepts, used to bucket machines by item type
instatube.special_priority = {}
local special_insert_logic = instatube.special_insert_logic
local regnodes = core.registered_nodes
local hash = core.hash_node_position

local stack = {}

-- stylua: ignore
local wallmounted_to_dir = {
    [0] = { x =  0,  y =  1,  z =  0 },
    [1] = { x =  0,  y = -1,  z =  0 },
    [2] = { x =  1,  y =  0,  z =  0 },
    [3] = { x = -1,  y =  0,  z =  0 },
    [4] = { x =  0,  y =  0,  z =  1 },
    [5] = { x =  0,  y =  0,  z = -1 },
}

local function iter_around(pos, rope, filter_logic, added_priority, seen, net_id)
    local hpos = core.hash_node_position(pos)
    local p2n = pos2network[hpos]
    if p2n then
        -- prune dead network ids and drop duplicates, networks are rebuilt in
        -- place, so without this the ids here would pile up over time
        local live = {}
        local found = false
        for i = 1, #p2n do
            local id = p2n[i]
            if id == net_id then
                found = true
            elseif instatube.networks[id] then
                live[#live + 1] = id
            end
        end
        if not found then live[#live + 1] = net_id end
        pos2network[hpos] = live
    else
        pos2network[hpos] = { net_id }
    end

    local dir, ipos
    for i = 0, 5 do
        dir = wallmounted_to_dir[i]
        ipos = {
            x = pos.x + dir.x,
            y = pos.y + dir.y,
            z = pos.z + dir.z,
        }
        if not seen[hash(ipos)] then
            rope = rope + 1
            stack[rope] = { ipos, filter_logic, added_priority, dir }
        end
    end
    return rope
end

local function sort_by_priority(a, b)
    return a.priority > b.priority
end

-- The set of item names a machine's filter path can accept, nil if it could
-- accept anything (no filters, or only filters with no known item set), or an
-- empty set if it can never accept anything.
local function accepted_item_names(machine)
    local filter_logic = machine.filter_logic
    if #filter_logic == 0 then return nil end
    local accepts
    for i = 1, #filter_logic do
        local filter = filter_logic[i]
        local accept_f = instatube.special_filter_accepts[filter.node.name]
        if accept_f then
            local names = accept_f(filter.pos, filter.node)
            local set = {}
            if names then
                for j = 1, #names do
                    set[names[j]] = true
                end
            end
            if accepts then -- every filter on the path must pass, so intersect
                for name in pairs(accepts) do
                    if not set[name] then accepts[name] = nil end
                end
            else
                accepts = set
            end
        end
        -- filters without an accepts function can't constrain the item set
    end
    return accepts
end

-- Split the network's machines into dispatch lists: generic ones (which could
-- accept anything) and per item lists (generic plus the machines whose filter
-- path accepts that item). Both preserve the machine order.
local function build_dispatch(network)
    local machines = network.machines
    local generic = {}
    local item_names = {}
    local accepts_of = {}
    for i = 1, #machines do
        local machine = machines[i]
        machine.idx = i -- position in the canonical list, used by cycling inputs
        local accepts = accepted_item_names(machine)
        accepts_of[i] = accepts
        if accepts == nil then
            generic[#generic + 1] = machine
        else
            for name in pairs(accepts) do
                item_names[name] = true
            end
        end
    end
    local by_item = {}
    for name in pairs(item_names) do
        local list = {}
        for i = 1, #machines do
            local accepts = accepts_of[i]
            if accepts == nil or accepts[name] then list[#list + 1] = machines[i] end
        end
        by_item[name] = list
    end
    network.generic = generic
    network.by_item = by_item
end

sbz_api.instatube.create_instatube_network = function(start_pos, ordering)
    local net_id = get_next_network_id()
    local seen = {}
    instatube.networks[net_id] = { machines = {} }
    local network = instatube.networks[net_id]
    -- something else may be added in the future, so thats why there is the machines = {} table instead of just machines being in the root
    -- btw its not just machines, tubes and the like too
    local machines = network.machines

    local rope = 0

    rope = rope + 1
    stack[rope] = { start_pos, {}, 0, vector.zero() }
    sbz_api.vm_begin()

    local IG = core.get_item_group
    local get_or_load_node = sbz_api.get_or_load_node
    while rope > 0 do
        local pos, filter_logic, added_priority, dir = unpack(stack[rope])
        rope = rope - 1
        if not seen[hash(pos)] then
            seen[hash(pos)] = true
            local node = get_or_load_node(pos)
            local is_wire = IG(node.name, "instatube") == 1
            local is_receiver = IG(node.name, "tubedevice") == 1
            if is_wire then
                local should_enqueue = true

                if special_insert_logic[node.name] then
                    local val = special_insert_logic[node.name](pos, node, dir)
                    if type(val) == "table" then -- means its a teleport tube of some kind
                        if val.x then -- vector
                            rope = iter_around(val, rope, filter_logic, added_priority, seen, net_id)
                            seen[hash(val)] = true
                        else -- vector array
                            for _, vec in ipairs(val) do
                                rope = iter_around(vec, rope, filter_logic, added_priority, seen, net_id)
                                seen[hash(vec)] = true
                            end
                        end
                    else
                        should_enqueue = should_enqueue and val
                    end
                end

                local supplied_filter_logic = filter_logic
                if instatube.special_filter_logic[node.name] then
                    supplied_filter_logic = table.copy(filter_logic) -- don't copy every time a change has to be made ofc
                    supplied_filter_logic[#supplied_filter_logic + 1] = {
                        pos = pos,
                        dir = dir,
                        node = node,
                    }
                end
                local supplied_added_priority = added_priority
                if instatube.special_priority[node.name] then
                    supplied_added_priority = added_priority + instatube.special_priority[node.name]
                end

                if should_enqueue then
                    rope = iter_around(pos, rope, supplied_filter_logic, supplied_added_priority, seen, net_id)
                end
            elseif is_receiver then
                local def = regnodes[node.name]
                if not def.tube then
                    core.log(
                        "error",
                        "This node: "
                            .. node.name
                            .. " does have the tubedevice group but doesn't have a tube={} table, REPORT THIS AS A BUG IF YOU SEE THIS! (no need for extra steps, just send need the name of the node, and that it came from here)"
                    )
                else
                    machines[#machines + 1] = {
                        pos = pos,
                        priority = added_priority + ((def.tube or {}).priority or 100),
                        tube = def.tube,
                        is_tube = def.tubelike == 1,
                        node = node,
                        dir = dir,
                        filter_logic = filter_logic,
                    }
                end
            end
        end
    end
    sbz_api.vm_commit()

    if ordering == nil then -- by priority
        table.sort(machines, sort_by_priority)
    end
    -- cycle/randomized inputs keep the BFS order, they rotate the scan at dispatch time
    build_dispatch(network)
    return net_id
end

local function wire(len, stretch_to)
    local full = 0.5
    local base_box = { -len, -len, -len, len, len, len }
    if stretch_to == "top" then
        base_box[5] = full
    elseif stretch_to == "bottom" then
        base_box[2] = -full
    elseif stretch_to == "front" then
        base_box[3] = -full
    elseif stretch_to == "back" then
        base_box[6] = full
    elseif stretch_to == "right" then
        base_box[4] = full
    elseif stretch_to == "left" then
        base_box[1] = -full
    elseif stretch_to == "left+right" then -- special :D
        base_box[4] = full
        base_box[1] = -full
    end
    return base_box
end

local wire_size = 3 / 16

--[[
Do you dislike pipeworks? Have you ever wanted to burn pipeworks with fire? Here is the tube for you!
You will still interact with pipeworks just much less...
]]

local instatubes_net_id = {}

local function machine_passes_filters(machine, stack)
    local filter_logic = machine.filter_logic
    for i = 1, #filter_logic do
        local filter = filter_logic[i]
        local filter_f = instatube.special_filter_logic[filter.node.name]
        if not filter_f(filter.pos, filter.node, filter.dir, stack) then return false end
    end
    return true
end

-- first index in the bucket whose machine sits at or after the given position
-- in the full machine list, cycling inputs advance through the full list, so
-- the bucket scan must start at the same spot the full list scan would
local function bucket_start(bucket, start_full)
    local lo, hi = 1, #bucket
    while lo < hi do
        local mid = math.floor((lo + hi) / 2)
        if bucket[mid].idx >= start_full then
            hi = mid
        else
            lo = mid + 1
        end
    end
    if bucket[lo].idx < start_full then
        return 1 -- wrap around
    end
    return lo
end

-- returns the machine list for this item (the unfiltered machines plus the
-- ones whose filter path accepts it) and the index to start scanning at.
-- cycling and randomizing are O(1) here, no per item shuffling or rotation.
local function get_dispatch(network, item_name, pos, ordering)
    local machines = network.by_item[item_name] or network.generic
    local len = #machines
    if ordering == "cycle" then
        local meta = core.get_meta(pos)
        local cycle = meta:get_int("cycle")
        local full_len = #network.machines
        if full_len > 0 then
            meta:set_string("infotext", "Cycle #" .. (cycle % full_len))
            meta:set_int("cycle", (cycle + 1) % full_len)
            local offset = network.cycle_offset or 0
            network.cycle_offset = (offset + 1) % full_len
            if len > 0 then
                local start_full = ((full_len - 1) - offset) % full_len + 1
                return machines, bucket_start(machines, start_full)
            end
        end
        return machines, 1
    end
    if len == 0 or ordering == nil then return machines, 1 end
    return machines, math.random(len) -- randomized
end

-- Performance instrumentation, see /instatube_stats. While disabled `stats`
-- is nil, so the hot paths below has a very small cost (in theory).

local stats -- the collected data, nil while profiling is off
local stats_saved -- data retained while profiling is off, restored on `on`
instatube.stats = stats

local function new_stats()
    return {
        since = core.get_us_time(),
        insert_calls = 0,
        insert_us = 0,
        insert_max_us = 0,
        insert_items = 0,
        insert_back = 0,
        insert_accepted_calls = 0,
        insert_accepted_us = 0,
        insert_rejected_calls = 0,
        insert_rejected_us = 0,
        creations = 0,
        can_insert_calls = 0,
        can_insert_us = 0,
        can_insert_max_us = 0,
        can_insert_accepts = 0,
        can_insert_rejects = 0,
        by_ordering = {},
        by_name = {},
        by_net = {},
    }
end

local function stats_avg(calls, us)
    if calls == 0 then return 0 end
    return math.floor(us / calls)
end

local function record_insert(s, t0, net_id, net_existed, in_items, in_name, ret, ordering)
    local us = core.get_us_time() - t0
    local ret_items = ret:get_count()
    local ord = ordering or "default"

    s.insert_calls = s.insert_calls + 1
    s.insert_us = s.insert_us + us
    s.insert_items = s.insert_items + in_items
    s.insert_back = s.insert_back + ret_items
    if not net_existed then s.creations = s.creations + 1 end
    if ret_items < in_items then
        s.insert_accepted_calls = s.insert_accepted_calls + 1
        s.insert_accepted_us = s.insert_accepted_us + us
    else
        s.insert_rejected_calls = s.insert_rejected_calls + 1
        s.insert_rejected_us = s.insert_rejected_us + us
    end
    if us > s.insert_max_us then
        s.insert_max_us = us
        s.max_detail = {
            name = in_name,
            items = in_items,
            ord = ord,
            net_existed = net_existed,
        }
    end

    local entry = s.by_ordering[ord]
    if not entry then
        entry = { calls = 0, us = 0 }
        s.by_ordering[ord] = entry
    end
    entry.calls = entry.calls + 1
    entry.us = entry.us + us

    local bin = s.by_name[in_name]
    if not bin then
        bin = { calls = 0, items = 0, back = 0 }
        s.by_name[in_name] = bin
    end
    bin.calls = bin.calls + 1
    bin.items = bin.items + in_items
    bin.back = bin.back + ret_items

    local net = s.by_net[net_id]
    if not net then
        net = {
            calls = 0,
            us = 0,
            max_us = 0,
            items = 0,
            back = 0,
            accepted_calls = 0,
            rejected_calls = 0,
            creates = 0,
            top_name = nil,
            top_items = 0,
        }
        s.by_net[net_id] = net
    end
    net.calls = net.calls + 1
    net.us = net.us + us
    net.items = net.items + in_items
    net.back = net.back + ret_items
    if ret_items < in_items then
        net.accepted_calls = net.accepted_calls + 1
    else
        net.rejected_calls = net.rejected_calls + 1
    end
    if not net_existed then net.creates = net.creates + 1 end
    if in_items > net.top_items then
        net.top_items = in_items
        net.top_name = in_name
    end
    if us > net.max_us then net.max_us = us end
end

local function record_can_insert(s, t0, accepted)
    local us = core.get_us_time() - t0
    s.can_insert_calls = s.can_insert_calls + 1
    s.can_insert_us = s.can_insert_us + us
    if us > s.can_insert_max_us then s.can_insert_max_us = us end
    if accepted then
        s.can_insert_accepts = s.can_insert_accepts + 1
    else
        s.can_insert_rejects = s.can_insert_rejects + 1
    end
end

local instatube_insert_object = function(pos, _, stack, dir, owner, ordering)
    local coming_from = vector.subtract(pos, dir)
    local s = stats
    local t0
    local in_items, in_name, net_existed
    if s then
        t0 = core.get_us_time()
        in_items = stack:get_count()
        in_name = stack:get_name()
        net_existed = instatube.networks[instatubes_net_id[hash(pos)]] ~= nil
    end
    local net_id = instatubes_net_id[hash(pos)]
    local network = instatube.networks[net_id]
    if not network then
        net_id = sbz_api.instatube.create_instatube_network(pos, ordering)
        instatubes_net_id[hash(pos)] = net_id
        network = instatube.networks[net_id]
    end
    local machines, start = get_dispatch(network, stack:get_name(), pos, ordering)
    local len = #machines

    -- next up... machines!
    for i = 1, len do
        local machine = machines[(i + start - 2) % len + 1]
        if stack:is_empty() then break end

        if not vector.equals(coming_from, machine.pos) and machine_passes_filters(machine, stack) then -- filters first, this is the cheap check
            local mnode = machine.node
            local mpos = { x = machine.pos.x, y = machine.pos.y, z = machine.pos.z } -- copy

            if not machine.is_tube then
                -- instatube_can_insert only says that *some* machine takes the stack, so ask this one too.
                -- Give it the side the item arrives from, like a normal tube would (node breakers care)
                local vel = { x = machine.dir.x, y = machine.dir.y, z = machine.dir.z, speed = 1 }
                local tube = machine.tube
                if tube.insert_object and (not tube.can_insert or tube.can_insert(mpos, mnode, stack, vel, owner)) then
                    stack = tube.insert_object(mpos, mnode, stack, vel, owner)
                end
            else -- its a tube, dump the stack in
                local entity = pipeworks.tube_inject_item(
                    mpos,
                    vector.subtract(mpos, machine.dir),
                    { x = machine.dir.x, y = machine.dir.y, z = machine.dir.z, speed = 4 },
                    stack,
                    owner
                )
                local can_insert = true
                if machine.tube.can_go then
                    can_insert = can_insert
                        and machine.tube.can_go(mpos, mnode, { x = 0, y = 0, z = 0, speed = 1 }, stack, {})
                end
                if can_insert then
                    if machine.tube.insert_object then
                        machine.tube.insert_object(mpos, mnode, stack, { x = 0, y = 0, z = 0, speed = 1 }, owner)
                    end
                    stack:clear() -- the function above (tube_inject_item) copies the stack so dont worry
                elseif entity then -- remove entity if there is entity and cant insert to tube
                    entity:remove()
                end
            end
        end
    end
    if s then record_insert(s, t0, net_id, net_existed, in_items, in_name, stack, ordering) end
    return stack
end
instatube.insert_object = instatube_insert_object

local function instatube_can_insert(pos, node, stack, vel, owner)
    local s = stats
    local t0
    if s then t0 = core.get_us_time() end
    local net_id = instatubes_net_id[hash(pos)]
    local network = instatube.networks[net_id]
    if not network then
        if s then record_can_insert(s, t0, true) end
        return true -- the network is created when the item arrives
    end
    local machines = get_dispatch(network, stack:get_name(), pos)
    for i = 1, #machines do
        local machine = machines[i]
        if machine_passes_filters(machine, stack) then -- filters first, this is the cheap check
            local mpos = { x = machine.pos.x, y = machine.pos.y, z = machine.pos.z } -- copy
            if
                not machine.tube.can_insert
                or machine.tube.can_insert(mpos, machine.node, stack, { x = 0, y = 0, z = 0, speed = 1 }, owner)
            then
                if s then record_can_insert(s, t0, true) end
                return true
            end
        end
    end
    if s then record_can_insert(s, t0, false) end
    return false
end
instatube.can_insert = instatube_can_insert

local wrap_instatube_insert_object = function(ordering)
    return function(pos, _, stack, _, owner)
        return instatube_insert_object(pos, _, stack, _, owner, ordering)
    end
end
instatube.wrap_insert_object = wrap_instatube_insert_object

core.register_node(
    "sbz_instatube:instant_tube",
    unifieddyes.def({
        description = S("Instatube"),
        sounds = sbz_audio.glass(),
        connects_to = { "sbz_instatube:instant_tube", "group:tubedevice", "pipeworks:automatic_filter_injector" },
        info_extra = { S("Deliver items in record time! (Also less lag and less weird behavior!)") },
        connect_sides = { "top", "bottom", "front", "left", "back", "right" },
        paramtype2 = "color",
        light_source = 5,
        tiles = { "instatube.png" },
        after_place_node = pipeworks.after_place,
        after_dig_node = pipeworks.after_dig,
        drawtype = "nodebox",
        paramtype = "light",
        sunlight_propagates = true,

        groups = {
            matter = 1,
            instatube = 1,
            cracky = 3,

            tubedevice_receiver = 1,
            tubedevice = 1,
        },

        node_box = {
            type = "connected",
            disconnected = wire(wire_size),
            connect_top = wire(wire_size, "top"),
            connect_bottom = wire(wire_size, "bottom"),
            connect_front = wire(wire_size, "front"),
            connect_back = wire(wire_size, "back"),
            connect_left = wire(wire_size, "left"),
            connect_right = wire(wire_size, "right"),
        },
        use_texture_alpha = "clip",
        tube = {
            connect_sides = { front = 1, back = 1, left = 1, right = 1, top = 1, bottom = 1 },
            insert_object = instatube_insert_object,
            can_insert = instatube_can_insert,
            priority = 75,
        },
    })
)

core.register_node(
    "sbz_instatube:one_way_instatube",
    unifieddyes.def({
        description = S("One Way Instatube"),
        sounds = sbz_audio.glass(),
        tiles = {
            "one_way_instatube.png^[transformFX",
            "one_way_instatube.png^[transformFX",
            "instatube.png",
            "instatube.png",
            "one_way_instatube.png",
            "one_way_instatube.png^[transformFX",
        },
        light_source = 5,
        drawtype = "nodebox",
        paramtype = "light",
        paramtype2 = "colorfacedir",
        after_place_node = pipeworks.after_place,
        after_dig_node = pipeworks.after_dig,
        groups = {
            matter = 1,
            instatube = 1,
            cracky = 3,

            tubedevice_receiver = 1,
            tubedevice = 1,
        },
        node_box = {
            type = "fixed",
            fixed = wire(wire_size, "left+right"),
        },
        use_texture_alpha = "clip",
        tube = {
            connect_sides = { left = 1, right = 1 },
            can_go = function(pos, node, stack, velocity, owner)
                return { velocity }
            end,
            can_insert = function(pos, node, stack, direction)
                if not vector.equals(pipeworks.facedir_to_right_dir(node.param2), direction) then return false end
                return instatube_can_insert(pos, node, stack, direction)
            end,
            insert_object = function(pos, node, stack, dir, owner, ordering)
                if not vector.equals(pipeworks.facedir_to_right_dir(node.param2), dir) then return stack end
                return instatube_insert_object(pos, node, stack, dir, owner, ordering)
            end,
            priority = 80,
        },
        on_rotate = function(pos, ...)
            return pipeworks.on_rotate(pos, ...)
        end,
    })
)

local vector_zero = vector.zero()
-- I hope indexing this is faster than indexing node def
special_insert_logic["sbz_instatube:one_way_instatube"] = function(pos, node, dir)
    return vector.equals(pipeworks.facedir_to_right_dir(node.param2), dir) or vector.equals(vector_zero, dir)
end

-- now the item filter

local filtlist_cache = sbz_api.make_cache("filtlist_cache", 0)

core.register_node(
    "sbz_instatube:item_filter",
    unifieddyes.def({
        description = S("Instatube Item Filter"),
        connects_to = { "group:tubedevice", "pipeworks:automatic_filter_injector" },
        connect_sides = { "top", "bottom", "front", "left", "back", "right" },
        paramtype2 = "color",
        light_source = 5,
        tiles = { "instatube_item_filter.png" },
        after_place_node = pipeworks.after_place,
        after_dig_node = pipeworks.after_dig,
        drawtype = "nodebox",
        paramtype = "light",
        sunlight_propagates = true,
        on_construct = function(pos)
            local meta = core.get_meta(pos)
            local inv = meta:get_inventory()
            meta:set_string(
                "formspec",
                [[
formspec_version[8]
size[10.2,8.2]
list[context;filter;0.22,0.5;5,1;]
list[current_player;main;0.22,3;8,4;]
listring[]
]]
            )
            inv:set_size("filter", 5) -- only has virtual items, not real items
        end,
        groups = {
            matter = 1,
            instatube = 1,
            cracky = 3,

            tubedevice_receiver = 1,
            tubedevice = 1,
        },
        -- stylua: ignore
        node_box = {
            type = "connected",
            disconnected = wire(wire_size),
            connect_top    = wire(wire_size, "top"),
            connect_bottom = wire(wire_size, "bottom"),
            connect_front  = wire(wire_size, "front"),
            connect_back   = wire(wire_size, "back"),
            connect_left   = wire(wire_size, "left"),
            connect_right  = wire(wire_size, "right"),
        },
        use_texture_alpha = "clip",
        tube = {
            connect_sides = { front = 1, back = 1, left = 1, right = 1, top = 1, bottom = 1 },
            insert_object = instatube_insert_object,
            priority = 80,
        },
        allow_metadata_inventory_put = function(pos, listname, index, stack, player)
            if not pipeworks.may_configure(pos, player) then return 0 end
            local inv = core.get_meta(pos):get_inventory()
            local stack_copy = ItemStack(stack)
            stack_copy:set_count(1)
            inv:set_stack(listname, index, stack_copy)
            filtlist_cache.data[hash(pos)] = nil
            sbz_api.instatube.remove_all_nets_around(pos) -- the dispatch buckets depend on the filter contents
            return 0
        end,
        allow_metadata_inventory_take = function(pos, listname, index, stack, player)
            if not pipeworks.may_configure(pos, player) then return 0 end
            local inv = core.get_meta(pos):get_inventory()
            inv:set_stack(listname, index, ItemStack(""))
            filtlist_cache.data[hash(pos)] = nil
            sbz_api.instatube.remove_all_nets_around(pos) -- the dispatch buckets depend on the filter contents
            return 0
        end,
        allow_metadata_inventory_move = function(pos, from_list, from_index, to_list, to_index, count, player)
            if not pipeworks.may_configure(pos, player) then return 0 end
            local inv = core.get_meta(pos):get_inventory()
            inv:set_stack(from_list, from_index, ItemStack(""))
            filtlist_cache.data[hash(pos)] = nil
            sbz_api.instatube.remove_all_nets_around(pos) -- the dispatch buckets depend on the filter contents
            return 0
        end,
        _luacomm_receive = function(pos, msg, from_pos)
            if type(msg) ~= "table" then return end

            if msg.type ~= "write" then return end

            if type(msg.data) ~= "table" then return end

            local inv = core.get_meta(pos):get_inventory()

            -- Clear the existing filter entries first.
            inv:set_list("filter", {})

            local slot = 1

            for _, item in ipairs(msg.data) do
                if slot > 5 then break end

                local stack

                if type(item) == "string" then
                    stack = ItemStack(item)
                elseif type(item) == "table" then
                    -- Allows entries such as:
                    -- { name = "default:stone" }
                    -- { name = "default:stone", count = 1 }
                    stack = ItemStack(item.name or "")
                end

                if stack and not stack:is_empty() then
                    stack:set_count(1)
                    inv:set_stack("filter", slot, stack)
                    slot = slot + 1
                end
            end

            -- The filter contents affect dispatch bucket selection.
            filtlist_cache.data[hash(pos)] = nil
            sbz_api.instatube.remove_all_nets_around(pos)
        end,
    })
)

instatube.special_filter_accepts["sbz_instatube:item_filter"] = function(pos)
    local inv = core.get_meta(pos):get_inventory()
    local list = inv:get_list("filter")
    local names = {}
    if not list then return names end
    for i = 1, 5 do
        local fstack = list[i]
        if fstack then
            local name = fstack:get_name()
            if name ~= "" then names[#names + 1] = name end
        end
    end
    return names
end

instatube.special_filter_logic["sbz_instatube:item_filter"] = function(pos, node, dir, stack)
    local filtlist = filtlist_cache.data[hash(pos)]
    if not filtlist then
        local inv = core.get_meta(pos):get_inventory()
        filtlist_cache.data[hash(pos)] = inv:get_list("filter")
        filtlist = filtlist_cache.data[hash(pos)]
        local fstack
        for i = 1, 5 do
            fstack = filtlist[i]
            filtlist[i] = { fstack:get_name(), fstack:get_count() }
        end
    end
    if not filtlist then return false end
    --if inv:is_empty("filter") then return true end -- just like pipeworks lol -- removed for optimization
    local fentry
    local stack_name = stack:get_name()
    local stack_count = stack:get_count()
    for i = 1, 5 do
        fentry = filtlist[i]

        if fentry[1] == stack_name and fentry[2] <= stack_count then return true end
    end
    return false
end

core.register_node(
    "sbz_instatube:high_priority_instant_tube",
    unifieddyes.def({
        description = S("High Priority Instatube"),
        sounds = sbz_audio.glass(),
        connects_to = { "group:tubedevice", "pipeworks:automatic_filter_injector" },
        connect_sides = { "top", "bottom", "front", "left", "back", "right" },
        paramtype2 = "color",
        light_source = 5,
        tiles = { "high_priority_instatube.png" },
        after_place_node = pipeworks.after_place,
        after_dig_node = pipeworks.after_dig,
        drawtype = "nodebox",
        paramtype = "light",
        sunlight_propagates = true,

        groups = {
            matter = 1,
            instatube = 1,
            cracky = 3,

            tubedevice_receiver = 1,
            tubedevice = 1,
        },

        node_box = {
            type = "connected",
            disconnected = wire(wire_size),
            connect_top = wire(wire_size, "top"),
            connect_bottom = wire(wire_size, "bottom"),
            connect_front = wire(wire_size, "front"),
            connect_back = wire(wire_size, "back"),
            connect_left = wire(wire_size, "left"),
            connect_right = wire(wire_size, "right"),
        },
        use_texture_alpha = "clip",
        tube = {
            connect_sides = { front = 1, back = 1, left = 1, right = 1, top = 1, bottom = 1 },
            insert_object = instatube_insert_object,
            priority = 150,
        },
    })
)
instatube.special_priority["sbz_instatube:high_priority_instant_tube"] = 150

core.register_node(
    "sbz_instatube:low_priority_instant_tube",
    unifieddyes.def({
        description = S("Low Priority Instatube"),
        sounds = sbz_audio.glass(),
        info_extra = S("Can't be used with normal tubes, but with instatubes it works fine."),
        connects_to = { "group:tubedevice", "pipeworks:automatic_filter_injector" },
        connect_sides = { "top", "bottom", "front", "left", "back", "right" },
        paramtype2 = "color",
        light_source = 5,
        tiles = { "low_priority_instatube.png" },
        after_place_node = pipeworks.after_place,
        after_dig_node = pipeworks.after_dig,
        drawtype = "nodebox",
        paramtype = "light",
        sunlight_propagates = true,

        groups = {
            matter = 1,
            instatube = 1,
            cracky = 3,

            tubedevice_receiver = 1,
            tubedevice = 1,
        },

        node_box = {
            type = "connected",
            disconnected = wire(wire_size),
            connect_top = wire(wire_size, "top"),
            connect_bottom = wire(wire_size, "bottom"),
            connect_front = wire(wire_size, "front"),
            connect_back = wire(wire_size, "back"),
            connect_left = wire(wire_size, "left"),
            connect_right = wire(wire_size, "right"),
        },
        use_texture_alpha = "clip",
        tube = {
            connect_sides = { front = 1, back = 1, left = 1, right = 1, top = 1, bottom = 1 },
            insert_object = instatube_insert_object,
            priority = -150,
        },
    })
)
instatube.special_priority["sbz_instatube:low_priority_instant_tube"] = -150

local function remove_all_nets_around(pos)
    iterate_around_pos(pos, function(ipos)
        local hpos = core.hash_node_position(ipos)
        local nets_at_hpos = pos2network[hpos]
        if nets_at_hpos then
            for k, v in ipairs(nets_at_hpos) do
                if instatube.networks[v] then instatube.networks[v] = nil end
            end
        end
        instatubes_net_id[hpos] = nil
        pos2network[hpos] = nil
    end, true)
end

sbz_api.instatube.remove_all_nets_around = remove_all_nets_around
core.register_node(
    "sbz_instatube:teleport_instant_tube",
    unifieddyes.def({
        description = S("Teleport Instatube"),
        sounds = sbz_audio.glass(),
        info_extra = { S("Links to all teleport tubes in a channel at once.") },
        connects_to = { "group:tubedevice", "pipeworks:automatic_filter_injector" },
        connect_sides = { "top", "bottom", "front", "left", "back", "right" },
        paramtype2 = "color",
        light_source = 5,
        tiles = { "teleport_instatube.png" },
        after_place_node = pipeworks.after_place,
        after_dig_node = pipeworks.after_dig,
        drawtype = "nodebox",
        paramtype = "light",
        sunlight_propagates = true,

        groups = {
            matter = 1,
            instatube = 1,
            cracky = 3,

            tubedevice_receiver = 1,
            tubedevice = 1,
            tptube = 1,

            ui_luacs = 1,
        },

        node_box = {
            type = "connected",
            disconnected = wire(wire_size),
            connect_top = wire(wire_size, "top"),
            connect_bottom = wire(wire_size, "bottom"),
            connect_front = wire(wire_size, "front"),
            connect_back = wire(wire_size, "back"),
            connect_left = wire(wire_size, "left"),
            connect_right = wire(wire_size, "right"),
        },
        use_texture_alpha = "clip",
        -- how convenient, almost like I modified pipeworks for this or something
        on_construct = function(pos)
            local meta = core.get_meta(pos)
            meta:set_int("can_receive", 1) -- Enabled by default
            pipeworks.tptube.update_meta(meta)
        end,
        _luacomm_send = function(pos, msg, sender)
            remove_all_nets_around(pos)
            return pipeworks.tptube.luacomm_action(pos, msg, sender)
        end,
        on_destruct = pipeworks.tptube.remove_tube,
        on_receive_fields = function(pos, ...)
            remove_all_nets_around(pos)
            return pipeworks.tptube.receive_fields(pos, ...)
        end,
        tube = {
            connect_sides = { front = 1, back = 1, left = 1, right = 1, top = 1, bottom = 1 },
            insert_object = instatube_insert_object,
            priority = 80,
        },
    })
)

instatube.special_insert_logic["sbz_instatube:teleport_instant_tube"] = function(pos)
    local meta = core.get_meta(pos)
    local channel = meta:get_string("channel")
    if channel == "" then return true end
    local receivers = pipeworks.tptube.get_receivers(pos, channel)
    if #receivers == 0 then return true end
    return receivers
end

mesecon.register_on_mvps_move(function(moved_nodes)
    for _, n in ipairs(moved_nodes) do
        if n.node.name == "sbz_instatube:teleport_instant_tube" then
            local meta = core.get_meta(n.pos)
            pipeworks.tptube.remove_tube(n.oldpos)
            pipeworks.tptube.set_tube(n.pos, meta:get_string("channel"), meta:get_int("can_receive"))
        end
    end
end)

core.register_node(
    "sbz_instatube:randomized_input_instant_tube",
    unifieddyes.def({
        description = S("Randomized Input Instatube"),
        sounds = sbz_audio.glass(),
        connects_to = { "group:tubedevice", "pipeworks:automatic_filter_injector" },
        connect_sides = { "top", "bottom", "front", "left", "back", "right" },
        paramtype2 = "color",
        light_source = 5,
        tiles = { "randomized_input_instatube.png" },
        after_place_node = pipeworks.after_place,
        after_dig_node = pipeworks.after_dig,
        drawtype = "nodebox",
        paramtype = "light",
        sunlight_propagates = true,

        groups = {
            matter = 1,
            instatube = 1,
            cracky = 3,

            tubedevice_receiver = 1,
            tubedevice = 1,
        },

        node_box = {
            type = "connected",
            disconnected = wire(wire_size),
            connect_top = wire(wire_size, "top"),
            connect_bottom = wire(wire_size, "bottom"),
            connect_front = wire(wire_size, "front"),
            connect_back = wire(wire_size, "back"),
            connect_left = wire(wire_size, "left"),
            connect_right = wire(wire_size, "right"),
        },
        use_texture_alpha = "clip",
        tube = {
            connect_sides = { front = 1, back = 1, left = 1, right = 1, top = 1, bottom = 1 },
            insert_object = wrap_instatube_insert_object("randomized"),
            priority = 75,
        },
    })
)

core.register_node(
    "sbz_instatube:cycling_input_instant_tube",
    unifieddyes.def({
        description = S("Cycling Input Instatube"),
        sounds = sbz_audio.glass(),
        connects_to = { "group:tubedevice", "pipeworks:automatic_filter_injector" },
        info_extra = { "" },
        connect_sides = { "top", "bottom", "front", "left", "back", "right" },
        paramtype2 = "color",
        light_source = 5,
        tiles = { "cycling_input_instatube.png" },
        after_place_node = pipeworks.after_place,
        after_dig_node = pipeworks.after_dig,
        drawtype = "nodebox",
        paramtype = "light",
        sunlight_propagates = true,

        groups = {
            matter = 1,
            instatube = 1,
            cracky = 3,

            tubedevice_receiver = 1,
            tubedevice = 1,
        },

        node_box = {
            type = "connected",
            disconnected = wire(wire_size),
            connect_top = wire(wire_size, "top"),
            connect_bottom = wire(wire_size, "bottom"),
            connect_front = wire(wire_size, "front"),
            connect_back = wire(wire_size, "back"),
            connect_left = wire(wire_size, "left"),
            connect_right = wire(wire_size, "right"),
        },
        use_texture_alpha = "clip",
        tube = {
            connect_sides = { front = 1, back = 1, left = 1, right = 1, top = 1, bottom = 1 },
            insert_object = wrap_instatube_insert_object("cycle"),
            priority = 75,
        },
    })
)

core.register_node(
    "sbz_instatube:power_instant_tube",
    unifieddyes.def({
        description = "Power Instatube",
        sounds = sbz_audio.glass(),
        connects_to = {
            "sbz_instatube:instant_tube",
            "group:tubedevice",
            "pipeworks:automatic_filter_injector",
            "group:pipe_connects",
        },
        info_extra = { "Deliver items in record time! (Also less lag and less weird behavior!)" },
        connect_sides = { "top", "bottom", "front", "left", "back", "right" },
        paramtype2 = "color",
        light_source = 5,
        tiles = { "power_instatube.png" },
        after_place_node = pipeworks.after_place,
        after_dig_node = pipeworks.after_dig,
        drawtype = "nodebox",
        paramtype = "light",
        sunlight_propagates = true,

        groups = {
            matter = 1,
            cracky = 3,

            instatube = 1,
            pipe_connects = 1,
            pipe_conducts = 1,
            tubedevice_receiver = 1,
            tubedevice = 1,
        },

        node_box = {
            type = "connected",
            disconnected = wire(wire_size),
            connect_top = wire(wire_size, "top"),
            connect_bottom = wire(wire_size, "bottom"),
            connect_front = wire(wire_size, "front"),
            connect_back = wire(wire_size, "back"),
            connect_left = wire(wire_size, "left"),
            connect_right = wire(wire_size, "right"),
        },
        use_texture_alpha = "clip",
        tube = {
            connect_sides = { front = 1, back = 1, left = 1, right = 1, top = 1, bottom = 1 },
            insert_object = instatube_insert_object,
            can_insert = instatube_can_insert,
            priority = 75,
        },
    })
)

local battery_capacity = 500

core.register_node(
    "sbz_instatube:power_battery_instant_tube",
    unifieddyes.def({
        description = "Power Battery Instatube",
        sounds = sbz_audio.glass(),
        connects_to = {
            "sbz_instatube:instant_tube",
            "group:tubedevice",
            "pipeworks:automatic_filter_injector",
            "group:pipe_connects",
        },
        info_extra = { "Deliver items in record time! (Also less lag and less weird behavior!)" },
        connect_sides = { "top", "bottom", "front", "left", "back", "right" },
        paramtype2 = "color",
        light_source = 5,
        tiles = { "power_battery_instatube.png" },
        after_place_node = pipeworks.after_place,
        after_dig_node = pipeworks.after_dig,
        drawtype = "nodebox",
        paramtype = "light",
        sunlight_propagates = true,

        groups = {
            matter = 1,
            cracky = 3,
            instatube = 1,
            pipe_connects = 1,
            pipe_conducts = 1,
            tubedevice_receiver = 1,
            tubedevice = 1,
            sbz_battery = 1,
            sbz_machine = 1,
        },
        battery_max = battery_capacity,
        node_box = {
            type = "connected",
            disconnected = wire(wire_size),
            connect_top = wire(wire_size, "top"),
            connect_bottom = wire(wire_size, "bottom"),
            connect_front = wire(wire_size, "front"),
            connect_back = wire(wire_size, "back"),
            connect_left = wire(wire_size, "left"),
            connect_right = wire(wire_size, "right"),
        },
        use_texture_alpha = "clip",
        tube = {
            connect_sides = { front = 1, back = 1, left = 1, right = 1, top = 1, bottom = 1 },
            insert_object = instatube_insert_object,
            can_insert = instatube_can_insert,
            priority = 75,
        },
        on_rightclick = function(pos, node, clicker, stack, pointed)
            local meta = core.get_meta(pos)
            local power = meta:get_int("power")
            local max_power = battery_capacity
            core.show_formspec(
                clicker:get_player_name(),
                "sbz_power:battery_fs",
                sbz_api.battery_fs(sbz_power.round_power(power), sbz_power.round_power(max_power))
            )
            meta:set_string("infotext", string.format(S("Battery: %s power"), sbz_api.format_power(power, max_power)))
        end,

        action = function(pos, node, meta, supply, demand)
            local current_power = meta:get_int("power")
            meta:set_string(
                "infotext",
                string.format(S("Battery: %s power"), sbz_api.format_power(current_power, battery_capacity))
            )
        end,
    })
)

dofile(core.get_modpath("sbz_instatube") .. "/recipes.lua")
dofile(core.get_modpath("sbz_instatube") .. "/switch.lua")

core.register_on_mods_loaded(function()
    for name, def in pairs(core.registered_nodes) do
        if core.get_item_group(name, "instatube") > 0 or core.get_item_group(name, "tubedevice") > 0 then
            local og_construct = def.on_construct
            local og_destruct = def.on_destruct
            local og_on_rotate = def.on_rotate

            ---@type function|false
            local new_on_rotate = function(pos, ...)
                remove_all_nets_around(pos)
                if og_on_rotate then return og_on_rotate(pos, ...) end
            end
            if og_on_rotate == false or og_on_rotate == nil then new_on_rotate = false end
            core.override_item(name, {
                on_construct = function(pos)
                    remove_all_nets_around(pos)
                    if og_construct then return og_construct(pos) end
                end,
                on_destruct = function(pos)
                    remove_all_nets_around(pos)
                    if og_destruct then return og_destruct(pos) end
                end,
                on_rotate = new_on_rotate,
            })
        end
    end
end)

instatube.show_network = function(p1, p2, net)
    p1, p2 = vector.sort(p1, p2)
    local A = VoxelArea(p1, p2)
    for i in A:iterp(p1, p2) do
        local p = A:position(i)
        local p2n = pos2network[core.hash_node_position(p)]
        if p2n then
            for k, v in pairs(p2n) do
                if v == net then core.add_entity(p, "sbz_base:debug_entity") end
            end
        end
    end
    local network = instatube.networks[net]
    if network then
        for k, v in pairs(network.machines) do
            core.add_entity(v.pos, "sbz_base:debug_entity", "green")
        end
    end
end

--- This is a function meant for debugging
instatube.get_machine = function(pos, net_id)
    local net = instatube.networks[net_id]
    for k, v in pairs(net.machines) do
        if vector.equals(v.pos, pos) then core.log("action", dump(v)) end
    end
end

local fsdata = {}

local function pad_profile_lines(lines)
    for i = #lines + 1, 7 do
        lines[i] = ""
    end
    return lines
end

local function network_profile_lines(chosen_net_id, chosen_net)
    local machines = chosen_net.machines or {}
    local generic = chosen_net.generic or {}
    local by_item = chosen_net.by_item or {}
    local buckets = 0
    for _ in pairs(by_item) do
        buckets = buckets + 1
    end
    local filtered = #machines - #generic

    local static = {}
    local tally = {}
    for _, m in ipairs(machines) do
        local name = m.node.name
        tally[name] = (tally[name] or 0) + 1
    end
    local best_name, best_count
    for name, count in pairs(tally) do
        if not best_count or count > best_count then
            best_name, best_count = name, count
        end
    end
    if best_name then table.insert(static, S("Most common machine: @1 (x@2)", best_name, tostring(best_count))) end
    table.insert(static, S("@1 of @2 machines have item filters", tostring(filtered), tostring(#machines)))

    local lines = {
        S(
            "Network @1 - @2 machines, @3 generic, @4 item types",
            tostring(chosen_net_id),
            tostring(#machines),
            tostring(#generic),
            tostring(buckets)
        ),
    }

    if not stats then
        table.insert(static, 1, S("Profiling off - use /instatube_stats on for timing"))
    else
        local net = stats.by_net[chosen_net_id]
        if not net or net.calls == 0 then
            table.insert(lines, S("No profile data for this network yet"))
        else
            table.insert(
                lines,
                S(
                    "@1 calls, @2 us total (@3 us avg, @4 us max)",
                    tostring(net.calls),
                    tostring(net.us),
                    stats_avg(net.calls, net.us),
                    tostring(net.max_us)
                )
            )
            local delivered = 0
            if net.items > 0 then delivered = math.floor((net.items - net.back) * 100 / net.items) end
            table.insert(
                lines,
                S(
                    "@1 items in, @2 items back (@3% delivered)",
                    tostring(net.items),
                    tostring(net.back),
                    tostring(delivered)
                )
            )
            table.insert(lines, S("Top item: @1 (x@2)", net.top_name or "?", tostring(net.top_items)))
            table.insert(
                lines,
                S(
                    "@1 accepted calls of @2 (@3%), @4 network creates",
                    tostring(net.accepted_calls),
                    tostring(net.calls),
                    tostring(net.calls > 0 and math.floor(net.accepted_calls * 100 / net.calls) or 0),
                    tostring(net.creates)
                )
            )
        end
    end
    for _, line in ipairs(static) do
        table.insert(lines, line)
    end
    return pad_profile_lines(lines)
end

local function display_formspec(username)
    local chosen_net_id = fsdata[username].chosen_net
    if not chosen_net_id then
        core.chat_send_player(username, S("Something went wrong."))
        return
    end
    local chosen_net = instatube.networks[chosen_net_id]
    if not chosen_net then
        core.chat_send_player(username, S("That network no longer exists"))
        return
    end
    local fs = [[
formspec_version[7]
size[13,13]
label[0,0.5;Select Network:]
dropdown[8,0.25;5,0.5;nets;%s;%s;false]
tablecolumns[text;text;text]
table[0,1;13,9;machines;Type,Position,Priority,%s;1]
label[0,10.50;%s]
label[0,10.70;%s]
label[0,10.90;%s]
label[0,11.10;%s]
label[0,11.30;%s]
label[0,11.50;%s]
label[0,11.70;%s]
button_exit[0,12;13,1;exit;Exit]
]]
    local netpos = fsdata[username].pos
    local nets_at_pos = pos2network[hash(netpos)]
    local dropdown_text = {}
    local dropdown_id
    local count = 0
    for k, v in ipairs(nets_at_pos) do
        if instatube.networks[v] then
            count = count + 1
            dropdown_text[count] = v
            if v == chosen_net_id then dropdown_id = count end
        end
    end
    if not dropdown_id then
        core.chat_send_player(username, S("The network you were looking at no longer exists"))
        return
    end

    local table_text = {} -- insert a comma
    local machines = chosen_net.machines
    for k, v in ipairs(machines) do
        table_text[#table_text + 1] = v.node.name
        table_text[#table_text + 1] = core.formspec_escape(vector.to_string(v.pos))
        table_text[#table_text + 1] = v.priority
    end
    local profile_lines = network_profile_lines(chosen_net_id, chosen_net)
    fs = string.format(
        fs,
        table.concat(dropdown_text, ","),
        dropdown_id,
        table.concat(table_text, ","),
        profile_lines[1],
        profile_lines[2],
        profile_lines[3],
        profile_lines[4],
        profile_lines[5],
        profile_lines[6],
        profile_lines[7]
    )
    core.show_formspec(username, "sbz_instatube:dbg_tool_fs", fs)
end

core.register_on_player_receive_fields(function(player, formname, fields)
    local username = player:get_player_name()
    if formname == "sbz_instatube:dbg_tool_fs" and fsdata[username] then
        if fields.machines and not fields.quit and not fields.exit then
            local event = core.explode_table_event(fields.machines)
            if event.type == "CHG" or event.type == "DCL" then
                local row = event.row
                local chosen_net = instatube.networks[fsdata[username].chosen_net]
                local machine = chosen_net and chosen_net.machines[row]
                if machine and sbz_api.set_waypoint then
                    local waypoint_id = sbz_api.set_waypoint(machine.pos, {
                        name = machine.node.name,
                        dist = 0,
                        max_dist = 1000,
                        precision = 0,
                        image = "instatube_debug_tool.png",
                    })
                    core.after(20, function()
                        sbz_api.remove_waypoint(waypoint_id)
                    end)
                end
            end
        elseif fields.nets and not fields.quit and not fields.exit then
            local net_id = tonumber(fields.nets)
            if net_id and net_id ~= fsdata[username].chosen_net then
                fsdata[username].chosen_net = net_id
                display_formspec(username)
            end
        end
    end
end)

core.register_craftitem("sbz_instatube:dbg_tool", {
    description = S("Instatube Debug Tool"),
    sounds = sbz_audio.glass(),
    info_extra = S("Shows all machines connected to instatube"),
    inventory_image = "instatube_debug_tool.png",
    stack_max = 1,

    on_use = function(stack, user, pointed)
        if not pointed.under then return end
        local target = pointed.under
        local username = user:get_player_name()
        local nets = pos2network[hash(target)]
        if not nets then
            core.chat_send_player(username, S("No instatube networks found."))
            return
        end
        local chosen_net = instatubes_net_id[hash(target)]

        if not chosen_net then
            local real_nets = {}
            for k, v in pairs(nets) do
                if instatube.networks[v] then table.insert(real_nets, v) end
            end
            pos2network[hash(target)] = real_nets
            chosen_net = real_nets[math.random(1, #real_nets)]
        end
        fsdata[username] = {
            pos = target,
            chosen_net = chosen_net,
        }
        display_formspec(username)
    end,
})

core.register_craft({
    type = "shapeless",
    output = "sbz_instatube:dbg_tool",
    recipe = { "sbz_screwdriver:screwdriver", "sbz_instatube:instant_tube" },
})

core.register_chatcommand("instatube_stats", {
    description = S("Show instatube performance stats; /instatube_stats on|off|reset"),
    privs = { ["server"] = true },
    func = function(name, param)
        if param == "on" then
            if not stats then stats = stats_saved or new_stats() end
            return true, S("Instatube stats collection enabled")
        elseif param == "off" then
            if stats then
                stats_saved = stats
                stats = nil
            end
            return true, S("Instatube stats collection disabled")
        elseif param == "reset" then
            if stats then
                stats = new_stats()
            elseif stats_saved then
                stats_saved = new_stats()
            end
            return true, S("Instatube stats reset")
        end

        if not stats then return true, S("Instatube stats collection is off; use /instatube_stats on") end

        local out = {}
        table.insert(out, S("--- Instatube stats ---"))
        table.insert(out, S("@1s elapsed", string.format("%.1f", (core.get_us_time() - stats.since) / 1e6)))
        table.insert(out, "")
        table.insert(
            out,
            S(
                "insert_object: @1 calls, @2 items in, @3 items back, @4 us total, @5 us avg, @6 us max",
                tostring(stats.insert_calls),
                tostring(stats.insert_items),
                tostring(stats.insert_back),
                tostring(stats.insert_us),
                stats_avg(stats.insert_calls, stats.insert_us),
                tostring(stats.insert_max_us)
            )
        )
        if stats.max_detail then
            table.insert(
                out,
                "  max: "
                    .. stats.max_detail.name
                    .. " x"
                    .. tostring(stats.max_detail.items)
                    .. " ("
                    .. stats.max_detail.ord
                    .. ", net_existed="
                    .. tostring(stats.max_detail.net_existed)
                    .. ")"
            )
        end
        for _, ord in ipairs({ "default", "cycle", "randomized" }) do
            local entry = stats.by_ordering[ord]
            if entry and entry.calls > 0 then
                table.insert(
                    out,
                    "  "
                        .. ord
                        .. ": "
                        .. tostring(entry.calls)
                        .. " calls, "
                        .. tostring(entry.us)
                        .. " us ("
                        .. stats_avg(entry.calls, entry.us)
                        .. " us avg)"
                )
            end
        end
        table.insert(out, "")
        table.insert(
            out,
            S(
                "accepted: @1 calls, @2 us avg | rejected: @3 calls, @4 us avg",
                tostring(stats.insert_accepted_calls),
                stats_avg(stats.insert_accepted_calls, stats.insert_accepted_us),
                tostring(stats.insert_rejected_calls),
                stats_avg(stats.insert_rejected_calls, stats.insert_rejected_us)
            )
        )
        local top = {}
        for name, bin in pairs(stats.by_name) do
            if bin.back > 0 then
                table.insert(top, { name = name, back = bin.back, items = bin.items, calls = bin.calls })
            end
        end
        table.sort(top, function(a, b)
            return a.back > b.back
        end)
        for i = 1, math.min(5, #top) do
            local t = top[i]
            table.insert(
                out,
                "  reject "
                    .. t.name
                    .. ": "
                    .. tostring(t.back)
                    .. " of "
                    .. tostring(t.items)
                    .. " items back ("
                    .. tostring(t.calls)
                    .. " calls)"
            )
        end
        table.insert(out, "")
        table.insert(
            out,
            S(
                "can_insert: @1 calls, @2 accepts, @3 rejects, @4 us total, @5 us avg, @6 us max",
                tostring(stats.can_insert_calls),
                tostring(stats.can_insert_accepts),
                tostring(stats.can_insert_rejects),
                tostring(stats.can_insert_us),
                stats_avg(stats.can_insert_calls, stats.can_insert_us),
                tostring(stats.can_insert_max_us)
            )
        )
        table.insert(out, "")

        local netlines = {}
        for net_id, net in pairs(stats.by_net) do
            local network = instatube.networks[net_id]
            if network then
                local buckets = 0
                for _ in pairs(network.by_item) do
                    buckets = buckets + 1
                end
                local parts = {
                    S("net @1", tostring(net_id)),
                    S("machines=@1", tostring(#network.machines)),
                    S("generic=@1", tostring(#network.generic)),
                    S("buckets=@1", tostring(buckets)),
                }
                if net.calls > 0 then
                    table.insert(
                        parts,
                        S(
                            "@1 calls, @2 us (@3 us avg, @4 us max, @5 creates)",
                            tostring(net.calls),
                            tostring(net.us),
                            stats_avg(net.calls, net.us),
                            tostring(net.max_us),
                            tostring(net.creates)
                        )
                    )
                end
                table.insert(netlines, { us = net.us, text = table.concat(parts, ", ") })
            end
        end
        table.sort(netlines, function(a, b)
            return a.us > b.us
        end)
        table.insert(out, S("networks with activity: @1", tostring(#netlines)))
        local cap = math.min(25, #netlines)
        for i = 1, cap do
            table.insert(out, "  " .. netlines[i].text)
        end
        if #netlines > cap then table.insert(out, S("... and @1 more", tostring(#netlines - cap))) end

        return true, table.concat(out, "\n")
    end,
})
