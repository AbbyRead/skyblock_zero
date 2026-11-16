jumpdrive.fleet = {}

local S = core.get_translator("jumpdrive")

-- check if engine is within another radius (would be moved by that engine's jump)
-- and if target areas overlap (nodes deposited by first engine block second engine's target)
-- returns true if ok, false + message otherwise
jumpdrive.fleet.check_overlaps = function(controllerPos, targetPos, engine_pos_list)
    local delta = vector.subtract(targetPos, controllerPos)

    for i = 1, #engine_pos_list do
        local pos_a = engine_pos_list[i]
        local radius_a = jumpdrive.get_radius(pos_a)

        for j = i + 1, #engine_pos_list do
            local pos_b = engine_pos_list[j]
            local radius_b = jumpdrive.get_radius(pos_b)

            -- Engine I (farther) jumps before engine j (closer).
            -- If closer engine is within farther source cube, it would be moved away
            -- before its own jump, making the stored position in the jump list stale.
            local in_source = pos_b.x >= pos_a.x - radius_a
                and pos_b.x <= pos_a.x + radius_a
                and pos_b.y >= pos_a.y - radius_a
                and pos_b.y <= pos_a.y + radius_a
                and pos_b.z >= pos_a.z - radius_a
                and pos_b.z <= pos_a.z + radius_a
            if in_source then
                return false,
                    S(
                        "Engine at @1 is within the jump cube (radius @2) of engine @3 and would be moved before its turn",
                        core.pos_to_string(pos_b),
                        radius_a,
                        core.pos_to_string(pos_a)
                    )
            end

            -- Check if target areas overlap.
            local source_a_1 = vector.subtract(pos_a, radius_a)
            local source_a_2 = vector.add(pos_a, radius_a)
            local target_a_1 = vector.add(source_a_1, delta)
            local target_a_2 = vector.add(source_a_2, delta)
            local source_b_1 = vector.subtract(pos_b, radius_b)
            local source_b_2 = vector.add(pos_b, radius_b)
            local target_b_1 = vector.add(source_b_1, delta)
            local target_b_2 = vector.add(source_b_2, delta)

            local overlap_x = target_a_1.x <= target_b_2.x and target_a_2.x >= target_b_1.x
            local overlap_y = target_a_1.y <= target_b_2.y and target_a_2.y >= target_b_1.y
            local overlap_z = target_a_1.z <= target_b_2.z and target_a_2.z >= target_b_1.z
            if overlap_x and overlap_y and overlap_z then
                return false,
                    S(
                        "Target areas of engine @1 and engine @2 overlap the first jump would fill the second engine's destination",
                        core.pos_to_string(pos_a),
                        core.pos_to_string(pos_b)
                    )
            end
        end
    end

    return true
end

-- applies the new coordinates derived from the relative position of the controller
jumpdrive.fleet.apply_coordinates = function(controllerPos, targetPos, engine_pos_list)
    -- delta between source and target
    local delta_vector = vector.subtract(targetPos, controllerPos)
    core.log("action", "[jumpdrive-fleet] delta-vector: " .. core.pos_to_string(delta_vector))

    for _, node_pos in pairs(engine_pos_list) do
        local new_pos = vector.add(node_pos, delta_vector)
        core.log("action", "[jumpdrive-fleet] calculated vector: " .. core.pos_to_string(new_pos))

        -- set destination position
        jumpdrive.set_meta_pos(node_pos, new_pos)
        -- update formspec to reflect new positions
        jumpdrive.update_formspec(core.get_meta(node_pos))
    end
end

-- sort list by distance, farthest first
jumpdrive.fleet.sort_engines = function(pos, engine_pos_list)
    table.sort(engine_pos_list, function(a, b)
        local a_distance = vector.distance(a, pos)
        local b_distance = vector.distance(b, pos)
        return a_distance > b_distance
    end)
end

-- traverses the backbone and returns a list of engines
jumpdrive.fleet.find_engines = function(pos, visited_hashes, engine_pos_list)
    -- core.hash_node_position(pos)
    visited_hashes = visited_hashes or {}
    engine_pos_list = engine_pos_list or {}

    local pos1 = vector.subtract(pos, 1)
    local pos2 = vector.add(pos, 1)

    -- load far-away areas
    local manip = core.get_voxel_manip()
    local emerged_min, emerged_max = manip:read_from_map(pos1, pos2)

    local engine_nodes = core.find_nodes_in_area(pos1, pos2, { "jumpdrive:engine" })

    for _, node_pos in pairs(engine_nodes) do
        local hash = core.hash_node_position(node_pos)

        if not visited_hashes[hash] then
            -- pos not yet visited
            visited_hashes[hash] = true
            core.log("action", "[jumpdrive-fleet] adding engine @ " .. core.pos_to_string(node_pos))
            table.insert(engine_pos_list, node_pos)

            jumpdrive.fleet.find_engines(node_pos, visited_hashes, engine_pos_list)
        end
    end

    local backbone_nodes = core.find_nodes_in_area(pos1, pos2, { "jumpdrive:backbone" })

    for _, node_pos in pairs(backbone_nodes) do
        local hash = core.hash_node_position(node_pos)

        if not visited_hashes[hash] then
            -- pos not yet visited
            visited_hashes[hash] = true

            jumpdrive.fleet.find_engines(node_pos, visited_hashes, engine_pos_list)
        end
    end

    return engine_pos_list
end
