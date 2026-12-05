local S = core.get_translator("sbz_bio")

local hash = core.hash_node_position
local touched_nodes = {}

local habitat_max_size = 4096 * 4

local stack = {}

-- stylua: ignore
local wallmounted_to_dir = {
    [0] = {  0,  1,  0 },
    [1] = {  0, -1,  0 },
    [2] = {  1,  0,  0 },
    [3] = { -1,  0,  0 },
    [4] = {  0,  0,  1 },
    [5] = {  0,  0, -1 },
}
local neighbor_dirs = {
    vector.new(0, 0, 1),
    vector.new(0, 0, -1),
    vector.new(0, 1, 0),
    vector.new(0, -1, 0),
    vector.new(1, 0, 0),
    vector.new(-1, 0, 0),
}

-- Assembles and returns the habitat data using the optimized logical search tree.
function sbz_api.assemble_habitat(start_pos)
    return sbz_api.assemble_habitat_tree(start_pos)
end

-- Fallback naive flood-fill habitat assembly implementation.
function sbz_api.assemble_habitat_naive(start_pos, seen)
    seen = seen or {}

    local index = 0

    index = index + 1
    stack[index] = start_pos

    seen[hash(start_pos)] = true

    local size = 0
    local storage = 0
    local demand = 0
    local power_generated = 0
    local plants = {}
    local co2_sources = {}
    local pos, node, name, def, to_add, cpos, hcpos
    sbz_api.vm_begin()

    local IG = core.get_item_group
    local get_node = sbz_api.get_or_load_node

    while index > 0 and size < habitat_max_size do
        pos = stack[index]
        index = index - 1

        node = get_node(pos)
        name = node.name

        if IG(name, "plant") > 0 then
            local d = IG(name, "needs_co2")
            local under = vector.subtract(pos, vector.new(0, 1, 0))
            local soil = IG(get_node(under).name, "soil")
            d = math.ceil(d * math.max(1, soil))
            table.insert(plants, { pos, node, d })
            demand = demand + d
            local def = core.registered_nodes[name]
            if def.power_per_co2 then power_generated = power_generated + math.floor(def.power_per_co2 * d) end
        elseif IG(name, "co2_source") > 0 then
            table.insert(co2_sources, { pos, node })
        end

        def = core.registered_nodes[name]
        if def then
            if
                (
                    name == "air"
                    or pos == start_pos
                    or def.walkable == false
                    or def.collision_box ~= nil
                    or def.node_box ~= nil
                ) and (IG(name, "habitat_solid") <= 0)
            then
                for i = 0, 5 do
                    to_add = wallmounted_to_dir[i]
                    cpos = {
                        x = pos.x + to_add[1],
                        y = pos.y + to_add[2],
                        z = pos.z + to_add[3],
                    }
                    hcpos = hash(cpos)
                    if not seen[hcpos] then
                        seen[hcpos] = true
                        index = index + 1
                        stack[index] = cpos
                    end
                end
                size = size + 1
                storage = storage + 1
            end
            if def.store_co2 then storage = storage + def.store_co2 end
        end
        if name == "sbz_bio:habitat_regulator" and pos ~= start_pos then return end
    end
    sbz_api.vm_abort()

    if index > 0 then return end

    return {
        plants = plants,
        co2_sources = co2_sources,
        size = size - 1,
        demand = demand,
        storage = storage,
        power_generated = power_generated,
    }
end

-- Maps position hashes to root metadata for the logical search tree rooted at the habitat regulator.
local habitat_roots = {}

-- Maps position hashes to nodes within the logical search tree.
local habitat_nodes = {}

-- Marks a node position as changed, queuing it for re-evaluation in the logical search tree.
function sbz_api.mark_habitat_node_changed(pos, ...)
    local habitat_node = habitat_nodes[hash(pos)]
    if habitat_node and not habitat_node.changed then
        habitat_node.changed = true
        habitat_node.root.changes[#habitat_node.root.changes + 1] = pos
    end
end

-- Automatically register change tracking callbacks on all nodes when mods load.
core.register_on_mods_loaded(function()
    for name, def in pairs(core.registered_nodes) do
        local redef = {}

        if def.on_construct then
            -- assert() guarantees to LuaLS that orig_on_construct is definitely a function
            local orig_on_construct = assert(def.on_construct)
            redef.on_construct = function(pos)
                orig_on_construct(pos)
                sbz_api.mark_habitat_node_changed(pos)
            end
        else
            redef.on_construct = sbz_api.mark_habitat_node_changed
        end

        if def.on_destruct then
            local orig_on_destruct = assert(def.on_destruct)
            redef.on_destruct = function(pos)
                orig_on_destruct(pos)
                sbz_api.mark_habitat_node_changed(pos)
            end
        else
            redef.on_destruct = sbz_api.mark_habitat_node_changed
        end

        core.override_item(name, redef, {})
    end
end)

-- Handle node movement via mesecons pistons/MVPS by updating the logical search tree.
mesecon.register_on_mvps_move(function(moved_nodes)
    for i = 1, #moved_nodes do
        local moved_node = moved_nodes[i]
        local holdpos = hash(moved_node.oldpos)
        local old_node = habitat_nodes[holdpos]
        if old_node and not old_node.changed then
            old_node.changed = true
            old_node.root.changes[#old_node.root.changes + 1] = moved_node.oldpos
        end
        if habitat_roots[holdpos] then sbz_api.assemble_habitat_tree(moved_node.oldpos, true) end
        local new_node = habitat_nodes[hash(moved_node.pos)]
        if new_node and not new_node.changed then
            new_node.changed = true
            new_node.root.changes[#old_node.root.changes + 1] = moved_node.pos
        end
    end
end)

-- Assembles or updates the logical flood-fill / parent-child search tree rooted at the habitat regulator.
function sbz_api.assemble_habitat_tree(start_pos, destroy)
    local hstart_pos = hash(start_pos)

    local root = habitat_roots[hstart_pos]
    if not destroy then
        if not root then
            root = {
                changes = {},
                stack = {},
                seen = {}, -- Hash reflection of the stack
                plants = {},
                co2_sources = {},
                size = 0,
                storage = 0,
            }
            habitat_roots[hstart_pos] = root
        end
        if habitat_nodes[hstart_pos] and habitat_nodes[hstart_pos].root ~= root then
            return -- We were placed inside another habitat; nothing to calculate, this habitat is invalid
        end
        if not habitat_nodes[hstart_pos] then
            root.size = root.size + 1
            root.storage = root.storage + 1
            habitat_nodes[hstart_pos] = {
                root = root,
                conduct = true,
                storage = 0,
                parent_pos = start_pos,
            }
        end
        if not root.seen[hstart_pos] then
            root.stack[#root.stack + 1] = start_pos
            root.seen[hstart_pos] = true
        end
    else
        if not root then return end
        local root_node = habitat_nodes[hstart_pos]
        if root_node and root_node.root == root then
            if not root_node.changed then
                root_node.changed = true
                root.changes[#root.changes + 1] = start_pos
            end
        end
        habitat_roots[hstart_pos] = nil
    end

    sbz_api.vm_begin()

    local invalid = false
    local IG = core.get_item_group
    local get_node = sbz_api.get_or_load_node
    local function get_habitat_node_type(pos)
        local conduct = false
        local storage = 0
        local array_name = nil

        local node = get_node(pos)
        local name = node.name

        if IG(name, "plant") > 0 then
            array_name = "plants"
        elseif IG(name, "co2_source") > 0 then
            array_name = "co2_sources"
        end
        local def = core.registered_nodes[name]
        if def then
            if
                (
                    name == "air"
                    or IG(name, "habitat_conducts") > 0
                    or pos == start_pos
                    or def.walkable == false
                    or def.collision_box ~= nil
                    or def.node_box ~= nil
                ) and (IG(name, "habitat_solid") <= 0)
            then
                conduct = true
            end
            if def.store_co2 then storage = def.store_co2 end
            if name == "sbz_bio:habitat_regulator" and pos ~= start_pos then invalid = true end
        end
        return conduct, storage, array_name
    end

    local invalidation_ops = 0

    -- Invalidate all modified nodes in the logical search tree.
    while #root.changes > 0 and invalidation_ops < habitat_max_size * 2 and not invalid do
        invalidation_ops = invalidation_ops + 1
        local pos = root.changes[#root.changes]
        local hpos = hash(pos)

        local habitat_node = habitat_nodes[hpos]
        if not habitat_node or habitat_node.root ~= root then
            assert(false, "If a habitat node is in root.changes, it must be part of that habitat")
        end

        root.changes[#root.changes] = nil
        habitat_node.changed = false

        local parent_node = habitat_nodes[hash(habitat_node.parent_pos)]
        local conduct, storage, array_name = get_habitat_node_type(pos)
        if habitat_node.conduct ~= conduct or not parent_node or not parent_node.conduct or destroy then
            -- The habitat node has changed its conductivity OR its parent has gone missing; we need to fully recalculate it and its children
            habitat_nodes[hpos] = nil
            storage = 0
            array_name = nil

            -- Habitat node was conductive, remove size/storage contribution
            if habitat_node.conduct then
                root.size = root.size - 1
                root.storage = root.storage - 1
            end
            -- Mark neighbors as needing validation
            for _, dir in ipairs(neighbor_dirs) do
                local cpos = vector.add(pos, dir)
                local hcpos = hash(cpos)
                local neighbor_node = habitat_nodes[hcpos]
                if neighbor_node and not neighbor_node.changed then
                    neighbor_node.changed = true
                    neighbor_node.root.changes[#root.changes + 1] = cpos
                end
            end
        else
            -- Habitat node was marked changed, but did not change its conductivity; mark it as a possible DFS root
            if habitat_node.conduct and not root.seen[hpos] then
                root.stack[#root.stack + 1] = pos
                root.seen[hpos] = true
            end
        end
        -- Storage contribution changed
        if habitat_node.storage ~= storage then
            root.storage = root.storage - habitat_node.storage + storage
            habitat_node.storage = storage
        end
        if array_name ~= habitat_node.array_name then
            -- Remove the node from the plants/co2_sources array by swapping with the last item
            if habitat_node.array_name then
                local array = root[habitat_node.array_name]
                if habitat_node.array_idx ~= #array then
                    assert(habitat_node.array_idx, "idx is nonnull")
                    assert(habitat_node.array_idx ~= 0, "idx is nonzero")
                    assert(vector.equals(array[habitat_node.array_idx], pos), "Array is same")
                    assert(habitat_nodes[hash(array[#array])], "Last exists")
                    assert(habitat_nodes[hash(array[#array])].array_idx == #array, "Last is same")
                    habitat_nodes[hash(array[#array])].array_idx = habitat_node.array_idx
                    array[habitat_node.array_idx] = array[#array]
                end
                array[#array] = nil
            end
            -- Add the node as the last item in the plants/co2_sources array
            if array_name then
                local array = root[array_name]
                habitat_node.array_idx = #array + 1
                array[habitat_node.array_idx] = pos
            end
            habitat_node.array_name = array_name
        end
    end

    local validation_ops = 0

    -- Revalidate and expand the logical search tree from queued stack positions.
    while #root.stack > 0 and root.size < habitat_max_size and validation_ops < habitat_max_size * 2 and not invalid do
        validation_ops = validation_ops + 1
        local parent_pos = root.stack[#root.stack]
        local h_parent_pos = hash(parent_pos)
        root.stack[#root.stack] = nil
        root.seen[h_parent_pos] = nil

        -- Habitat node is conductive, and part of same habitat -> create children and add them to the stack
        local parent_node = habitat_nodes[h_parent_pos]
        if parent_node and parent_node.root == root and parent_node.conduct then
            for _, dir in ipairs(neighbor_dirs) do
                local pos = vector.add(parent_pos, dir)
                local hpos = hash(pos)
                local existing_node = habitat_nodes[hpos]
                if existing_node then
                    if existing_node.root ~= root then
                        -- We are touching a different habitat's nodes
                        -- re-add to stack, so we process this next time again
                        root.stack[#root.stack + 1] = parent_pos
                        root.seen[h_parent_pos] = true
                        invalid = true
                        break
                    end
                else
                    -- No existing habitat_node; create a new one
                    local conduct, storage, array_name = get_habitat_node_type(pos)
                    local array_idx = nil
                    if conduct then
                        root.size = root.size + 1
                        root.storage = root.storage + 1
                    end
                    if storage ~= 0 then root.storage = root.storage + storage end
                    if array_name then
                        local array = root[array_name]
                        assert(array, array_name)
                        array_idx = #array + 1
                        array[array_idx] = pos
                    end
                    habitat_nodes[hpos] = {
                        root = root,
                        conduct = conduct,
                        storage = storage,
                        array_name = array_name,
                        array_idx = array_idx,
                        parent_pos = parent_pos,
                    }
                    -- Add to stack, so we try to create its children next time
                    if conduct and not root.seen[hpos] then
                        root.seen[hpos] = true
                        root.stack[#root.stack + 1] = pos
                    end
                end
            end
        end
    end

    sbz_api.vm_abort()

    if invalid or root.size >= habitat_max_size then
        -- Any leftover nodes along the "boundary" which extends into the "void" are in root.stack
        -- When those nodes are invalidated, we would decrease root.size, which would trigger processing more of that boundary
        -- Hence we don't need to throw away root.stack when we find that the size is too large
        return
    end

    -- Collect plants and CO2 sources within the validated logical search tree.
    local demand = 0
    local power_generated = 0
    local plants = {}
    local co2_sources = {}

    for _, pos in ipairs(root.plants) do
        local node = get_node(pos)
        local name = node.name
        local def = core.registered_nodes[name]

        if IG(name, "plant") > 0 then
            local d = IG(name, "needs_co2")
            local under = vector.subtract(pos, vector.new(0, 1, 0))
            local soil = IG(get_node(under).name, "soil")
            d = math.ceil(d * math.max(1, soil))
            table.insert(plants, { pos, node, d })
            demand = demand + d
            if def.power_per_co2 then power_generated = power_generated + math.floor(def.power_per_co2 * d) end
        else
            sbz_api.mark_habitat_node_changed(pos)
        end
    end
    for _, pos in ipairs(root.co2_sources) do
        local node = get_node(pos)
        table.insert(co2_sources, { pos, node })
    end

    return {
        plants = plants,
        co2_sources = co2_sources,
        size = root.size - 1,
        demand = demand,
        storage = root.storage,
        power_generated = power_generated,
    }
end

-- Executes periodic habitat simulation ticks for growth, CO2 regulation, and power generation.
function sbz_api.habitat_tick(start_pos, meta, stage)
    local time = os.time()
    local lag_timer = sbz_api.clock_ms()
    local habitat = sbz_api.assemble_habitat(start_pos)
    if not habitat then
        core.add_particlespawner({
            amount = 20,
            time = 1,
            collisiondetection = true,
            texture = "star.png^[colorize:red",
            glow = 14,
            pos = start_pos,
            attract = {
                kind = "point",
                origin = start_pos,
                strength = -2,
            },
            radius = (math.sqrt(2) + 0.1) / 2,
        })
        meta:set_string(
            "infotext",
            ([[
Habitat unenclosed or too large (max size is %s nodes) or there are multiple habitat regulators in the same habitat.
Make sure the habitat is fully sealed. And make sure things like slabs or non-airtight power wires aren't in the walls.
]]):format(habitat_max_size)
        )
        return
    end
    if sbz_api.accelerated_habitats then stage = 0 end

    local co2 = 0
    local co2_supply_temp = 0
    local co2_supply = 0
    local atm_co2 = meta:get_int("atmospheric_co2")
    if atm_co2 < habitat.storage then
        for _, v in ipairs(habitat.co2_sources) do
            local pos, node = unpack(v)
            if stage == PcgRandom(hash(pos)):next(0, 9) or sbz_api.accelerated_habitats then
                co2 = co2 + core.registered_nodes[node.name].co2_action(pos, node, atm_co2 + co2, habitat.storage)
            end
            touched_nodes[hash(pos)] = time
        end
        co2_supply_temp = meta:get_int("co2_supply_temp") + co2
        co2_supply = meta:get_int("co2_supply")
    end
    if stage == 0 then
        co2_supply = co2_supply_temp
        meta:set_int("co2_supply", co2_supply)
        meta:set_int("co2_supply_temp", 0)
    else
        meta:set_int("co2_supply_temp", co2_supply_temp)
    end

    co2 = co2 + meta:get_int("atmospheric_co2")
    for _, v in ipairs(habitat.plants) do
        local pos, node, demand = unpack(v)
        local under = vector.subtract(pos, vector.new(0, 1, 0))
        local soil = core.get_item_group((sbz_api.get_or_load_node(under) or { name = "" }).name, "soil")

        if (stage == PcgRandom(hash(pos)):next(0, 9)) or sbz_api.accelerated_habitats then
            if co2 - demand >= 0 then
                co2 = co2 - demand
                local growth_tick = core.registered_nodes[node.name].growth_tick or function(...) end
                if growth_tick(pos, node) then touched_nodes[hash(pos)] = time end
            else
                co2 = 0
                break
            end
        end
    end
    co2 = math.min(co2, habitat.storage)
    meta:set_int("atmospheric_co2", co2)

    meta:set_string(
        "infotext",
        table.concat({
            "CO₂ supply: ",
            math.max(co2_supply, co2_supply_temp),
            "\nCO₂ demand: ",
            habitat.demand,
            "\nHabitat CO₂: ",
            co2 .. "/" .. habitat.storage,
            "\nHabitat size: ",
            habitat.size,
            habitat.power_generated > 0 and ("\nPower Generated: " .. sbz_api.format_power(habitat.power_generated))
                or "",
            "\nHabitat lag: " .. math.floor((sbz_api.clock_ms() - lag_timer)) .. "ms",
        })
    )
    return habitat.power_generated
end

sbz_api.register_machine("sbz_bio:habitat_regulator", {
    description = S("Habitat Regulator"),
    sounds = sbz_audio.machine(),
    tiles = { "habitat_regulator.png" },
    groups = { matter = 1, ui_bio = 1 },
    control_action_raw = true,
    after_place_node = function(pos, user)
        unlock_achievement(user:get_player_name(), "qid_growing_plants")
    end,
    action = function(pos, node, meta, supply, demand)
        if demand + 20 > supply then
            meta:set_string("infotext", S("Not enough power, needs: 20"))
        else
            local count = meta:get_int("count") + 1
            local power_generated = sbz_api.habitat_tick(pos, meta, count % 10) or 0
            if count >= 10 then
                meta:set_int("count", 0)
            else
                meta:set_int("count", count)
            end
            return 20 - power_generated
        end
        return 20
    end,
    on_destruct = function(pos)
        sbz_api.assemble_habitat_tree(pos, true)
    end,
})

core.register_node("sbz_bio:co2_compactor", {
    ui_category = "machines",
    description = S("CO2 Compactor"),
    sounds = sbz_audio.matter(),
    info_extra = S("Stores 30 CO₂. Habitat regulator doesn't consider it a wall, but it can be passed through"),
    groups = { matter = 2, explody = 8 },
    walkable = false,
    drawtype = "glasslike", -- this is so that when you are inside the node, it looks OK
    store_co2 = 30,
    tiles = { "co2_compactor.png" },
    paramtype = "light",
})

do -- CO2 Compactor recipe scope
    local CO2_Compactor = "sbz_bio:co2_compactor"
    local Cl = "sbz_bio:cleargrass"
    local MB = "sbz_resources:matter_blob"
    local Ra = "sbz_bio:razorgrass"
    local Ai = "sbz_bio:airlock"
    core.register_craft({
        output = CO2_Compactor,
        recipe = {
            { Cl, MB, Ra },
            { MB, Ai, MB },
            { Cl, MB, Ra },
        },
    })
end

do -- Habitat Regulator recipe scope
    local Habitat_Regulator = "sbz_bio:habitat_regulator"
    local SS = "sbz_power:switching_station"
    local Mo = "sbz_bio:moss"
    core.register_craft({
        type = "shapeless",
        output = Habitat_Regulator,
        recipe = { SS, Mo },
    })
end

core.register_abm({
    interval = 10,
    chance = 20,
    nodenames = { "group:plant" },
    action = function(pos, node)
        local touched = touched_nodes[hash(pos)]
        local time = os.time()
        if not touched or time - touched >= 60 then
            local wilt = core.registered_nodes[node.name].wilt or function(...) end
            wilt(pos, node)
            touched_nodes[hash(pos)] = time
        end
    end,
})
