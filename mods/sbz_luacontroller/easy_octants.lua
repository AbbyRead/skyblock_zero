easy_octants = {}

function easy_octants.combine_shapes(shape_a_name, facedir_a, shape_b_name, facedir_b)
    -- Look up the internal integer indices for the provided string names
    local idx_a = sbz_sub_blocks.octants.SHAPE_INDEX_BY_NAME[shape_a_name]
    local idx_b = sbz_sub_blocks.octants.SHAPE_INDEX_BY_NAME[shape_b_name]

    assert(idx_a and idx_b, "Invalid shape name provided.")

    -- Run the heavy bitwise combination function
    local new_mask, match_data = sbz_sub_blocks.combine_shapes_by_index(idx_a, facedir_a, idx_b, facedir_b)
    assert(new_mask and match_data and match_data[1], "Shapes cannot be combined in these rotations.")

    local result = match_data[1]
    return sbz_sub_blocks.octants.SHAPE_STRINGS[result.shape_index], result.facedir_bits
end

function easy_octants.add_clump(shape_name, facedir, clump_id)
    local idx = sbz_sub_blocks.octants.SHAPE_INDEX_BY_NAME[shape_name]

    assert(idx, "Invalid shape name.")
    assert(clump_id >= 0 and clump_id <= 7, "Clump ID must be between 0 and 7.")

    local new_mask, match_data = sbz_sub_blocks.add_clump_to_shape(idx, facedir, clump_id)
    assert(new_mask and match_data and match_data[1], "Clump already exists or combination is invalid.")

    local result = match_data[1]
    return sbz_sub_blocks.octants.SHAPE_STRINGS[result.shape_index], result.facedir_bits
end

function easy_octants.get_clump_id(x, y, z)
    -- Sanitize inputs to ensure they are strictly 0 or 1
    x = (x == 1) and 1 or 0
    y = (y == 1) and 1 or 0
    z = (z == 1) and 1 or 0

    -- Recreate the binary offset: x is the 4s place, y is the 2s place, z is the 1s place
    local binary_val = (x * 4) + (y * 2) + z
    return sbz_sub_blocks.octants.CLUMP_IDS_BY_BINARY_XYZ_OFFSETS[binary_val]
end

function easy_octants.shape_from_clump_ids_present(clump_ids)
    local octant_mask = 0
    for i = 1, #clump_ids do
        octant_mask = octant_mask + (2 ^ clump_ids[i])
    end

    local matches = sbz_sub_blocks.get_shape_data(octant_mask)
    assert(matches and matches[1], "No shape matches the given clump IDs.")

    local res = matches[1]
    return sbz_sub_blocks.octants.SHAPE_STRINGS[res.shape_index], res.facedir_bits
end

function easy_octants.shape_from_clump_booleans(booleans)
    local octant_mask = 0
    if booleans[1] then octant_mask = octant_mask + 128 end -- c7
    if booleans[2] then octant_mask = octant_mask + 64  end -- c6
    if booleans[3] then octant_mask = octant_mask + 32  end -- c5
    if booleans[4] then octant_mask = octant_mask + 16  end -- c4
    if booleans[5] then octant_mask = octant_mask + 8   end -- c3
    if booleans[6] then octant_mask = octant_mask + 4   end -- c2
    if booleans[7] then octant_mask = octant_mask + 2   end -- c1
    if booleans[8] then octant_mask = octant_mask + 1   end -- c0

    local matches = sbz_sub_blocks.get_shape_data(octant_mask)
    assert(matches and matches[1], "No shape matches the given clump booleans.")

    local res = matches[1]
    return sbz_sub_blocks.octants.SHAPE_STRINGS[res.shape_index], res.facedir_bits
end

function easy_octants.get_xyz(clump_id)
    local offset = sbz_sub_blocks.octants.BINARY_XYZ_OFFSETS_BY_CLUMP_IDS[clump_id]
    assert(offset, "Invalid clump ID.")

    -- Decompose the binary offset (0-7) using simple math.
    -- x is the 4s place, y is the 2s place, z is the 1s place.
    local x = math.floor(offset / 4)
    local y = math.floor(offset / 2) % 2
    local z = offset % 2

    return x, y, z
end
