-- Actual point at which most of the logic triggers to build shapes and add recipes.

local S = sbz_sub_blocks.S

local shapes = sbz_sub_blocks.shapes
local rotation = sbz_sub_blocks.rotation
local textures = sbz_sub_blocks.textures
local crafting = sbz_sub_blocks.crafting
local octants = sbz_sub_blocks.octants

-- shapes.lua: NODE_BOXES, SHAPE_LIST, OLD_SHAPE_NAMES, SHAPE_HUMAN_NAMES
-- rotation.lua: placement_and_rotation
-- textures.lua: set_textures, COLOR_PARAMTYPE2, default_align, expand_tiles, apply_shape_tiles
local NODE_BOXES = shapes.NODE_BOXES
local SHAPE_LIST = shapes.SHAPE_LIST
local OLD_SHAPE_NAMES = shapes.OLD_SHAPE_NAMES
local SHAPE_HUMAN_NAMES = shapes.SHAPE_HUMAN_NAMES
local placement_and_rotation = rotation.placement_and_rotation
local set_textures = textures.set_textures
local COLOR_PARAMTYPE2 = textures.COLOR_PARAMTYPE2
local default_align = textures.default_align
local expand_tiles = textures.expand_tiles
local apply_shape_tiles = textures.apply_shape_tiles

-- Keys that are safe to copy to sub-blocks.
-- Any key not present in this dictionary will be stripped when cut into sub-blocks.
local SAFE_KEYS = {
    description = true,
    drawtype = true,
    paramtype = true,
    paramtype2 = true,
    place_param2 = true,
    sunlight_propagates = true,
    use_texture_alpha = true,
    is_ground_content = true,
    node_placement_prediction = true,
    tiles = true,
    overlay_tiles = true,
    special_tiles = true,
    inner_tiles = true,
    sounds = true,
    groups = true,
    drop = true,
    walkable = true,
    pointable = true,
    diggable = true,
    buildable_to = true,
    climbable = true,
    light_source = true,
    info_extra = true,
    damage_per_second = true,
    post_effect_color = true,
}

-- Node groups that are safe to copy over to sub-blocks.
-- Machine, cable, pipe, and container groups are intentionally omitted.
local SAFE_GROUPS = {
    -- Standard Mining / Digging capabilities
    cracky = true,
    choppy = true,
    crumbly = true,
    snappy = true,
    oddly_breakable_by_hand = true,
    dig_immediate = true,
    unbreakable = true,
    level = true,
    handy = true,
    pickaxey = true,

    -- Primary SBZ Material Classifications
    matter = true,
    antimatter = true,
    strange = true,
    charged = true,

    -- Physical / Visual / Decor properties
    flammable = true,
    explody = true,
    slippery = true,
    transparent = true,
    moss_growable = true,
    ud_param2_colorable = true,
    falling_node = true,
    float = true,

    -- Hazards & Environment
    radioactive = true,
    weak_radioactive = true,
    cold = true,
    gravity = true,
    antigravity = true,

    -- Material Types
    sand = true,
    soil = true,
    plant = true,
    ore = true,
    silktouch = true,
    burn = true,
}

--- Filter `def_copy` to retain only whitelisted keys and whitelisted groups.
local function filter_safe_attributes(def_copy)
    -- Strip top-level keys not in SAFE_KEYS
    for key in pairs(def_copy) do
        if not SAFE_KEYS[key] then def_copy[key] = nil end
    end

    -- Strip groups not in SAFE_GROUPS
    if def_copy.groups then
        local safe_groups = {}
        for group, val in pairs(def_copy.groups) do
            if SAFE_GROUPS[group] then safe_groups[group] = val end
        end
        def_copy.groups = safe_groups
    end
end

local function shared_on_rotate(pos, node, user, mode, new_param2)
    return pipeworks.on_rotate(pos, node, user, mode, new_param2)
end

-- Raycasts from the player's eyes to find the exact point/face clicked,
-- since `pointed_thing` alone doesn't carry the intersection details we need.
local function raycast_pointed_node(placer)
    if not placer or not placer:is_player() then return nil end
    local eye_height = placer:get_properties().eye_height or 1.625
    local start_pos = vector.offset(placer:get_pos(), 0, eye_height, 0)
    local look_dir = placer:get_look_dir()
    local end_pos = vector.add(start_pos, vector.multiply(look_dir, 10))

    -- objects=false (only care about nodes), liquids=false (skip liquid drawtypes up front)
    for p in core.raycast(start_pos, end_pos, false, false) do
        if p.type == "node" then
            local node = core.get_node(p.under)
            local def = core.registered_nodes[node.name]

            -- Skip anything explicitly non-pointable, or unknown nodes
            if def and def.pointable ~= false then return p end
        end
    end
end

local function shared_on_place(itemstack, placer, pointed_thing)
    if pointed_thing.type ~= "node" then return itemstack end

    local item_name = itemstack:get_name()
    local shape_info = sbz_sub_blocks._shape_info[item_name]
    if not shape_info then return itemstack end

    -- Fake players (like the Deployer) can't provide raycast intersection data,
    -- so skip smart rotation/merging and just pick randomly.
    if placer.is_fake_player then
        local param2 = itemstack.param2 or 0
        -- Respect color data in case unplaced items hold color data in the future
        -- Note: Counter-intuitively to its name, strip_param2_color:
        -- "Removes everything BUT the color information from the given param2 value." --Luanti Lua API
        -- "Luanti's API is perfectly thought out in every way, and I have no problems with it."" --AbbyRead
        local color_bits = core.strip_param2_color(param2, itemstack:get_definition().paramtype2)
        if color_bits ~= nil then
            param2 = color_bits + math.random(0, 23)
        else
            param2 = math.random(0, 23)
        end
        if not core.is_creative_enabled(placer:get_player_name()) then itemstack:take_item(1) end
        return core.item_place_node(itemstack, placer, pointed_thing, param2)
    end

    local shape = shape_info.shape
    local base_name = shape_info.base

    local raycast_pointed = raycast_pointed_node(placer)
    if not raycast_pointed then
        local def = core.registered_nodes[item_name]
        local sound = def and def.sounds and def.sounds.place_failed
        if sound then core.sound_play(sound, { pos = placer:get_pos(), gain = 1.0, max_hear_distance = 8 }) end
        return itemstack
    end

    -- Placing clumps inside an existing sub-block shape fills in the empty octant at the click location.
    -- Other shapes will require more complicated logic to be successfully merged.
    local try_merge = (shape == "clump") and octants.try_merge_clump or octants.try_merge_shape

    local merged = try_merge(itemstack, placer, base_name, raycast_pointed)

    -- Retry against the neighbor: it sees the same face from the opposite side,
    -- so under/above swap and the normal flips.
    if not merged and raycast_pointed.intersection_point then
        local fallback_pointed = table.copy(raycast_pointed)
        fallback_pointed.under = raycast_pointed.above
        fallback_pointed.above = raycast_pointed.under
        fallback_pointed.intersection_normal = vector.multiply(raycast_pointed.intersection_normal, -1)
        fallback_pointed.original_pointed = raycast_pointed

        merged = try_merge(itemstack, placer, base_name, fallback_pointed, true)
    end

    if merged then return merged end

    -- Check for success by seeing if expected node now occupies target position
    local under_node = core.get_node(raycast_pointed.under)
    local under_def = core.registered_nodes[under_node.name]
    local expected_pos = (under_def and under_def.buildable_to) and raycast_pointed.under or raycast_pointed.above

    local result =
        placement_and_rotation(itemstack, placer, raycast_pointed, shape_info.rotation_offset, shape_info.facing_mode)
    local placed_ok = result and core.get_node(expected_pos).name == item_name
    if not placed_ok then
        if result then
            local def = core.registered_nodes[item_name]
            local sound = def and def.sounds and def.sounds.place_failed
            if sound then core.sound_play(sound, { pos = expected_pos, gain = 1.0, max_hear_distance = 8 }, true) end
        end
        return itemstack
    end

    local def = core.registered_nodes[item_name]
    local sound = def and def.sounds and def.sounds.place
    if sound then core.sound_play(sound, { pos = expected_pos, gain = 1.0, max_hear_distance = 8 }) end

    return result
end

-- Aliases resolve before LBMs run, so register the old names to get the LBM to actually trigger
local P_Y, P_Z = 2, 3
local FACEDIR_ROTATE = sbz_sub_blocks.facedir_axis_rotation

local function convert_old_param2(param2)
    local facedir = param2 % 32 -- low 5 bits: facedir (0-23); color bits ignored
    local extra = param2 - facedir
    facedir = FACEDIR_ROTATE[facedir][P_Y]
    facedir = FACEDIR_ROTATE[facedir][P_Z]
    return extra + facedir
end

local function register_legacy_shape_lbm(legacy_name, shape_node_name, needs_rotation_fix)
    local modname = core.get_current_modname()
    local safe_id = legacy_name:gsub("[^%w_]", "_")

    core.register_lbm({
        label = "Convert " .. legacy_name .. " to " .. shape_node_name,
        name = modname .. ":convert_legacy_" .. safe_id,
        nodenames = { legacy_name },
        action = function(pos, node)
            local param2 = node.param2
            if needs_rotation_fix then param2 = convert_old_param2(param2) end
            core.swap_node(pos, { name = shape_node_name, param2 = param2 })
        end,
    })
end

local function register_legacy_alias(name, shape, def_copy, shape_node_name)
    local old_shape = OLD_SHAPE_NAMES[shape]
    if not old_shape then return end

    local legacy_name = name .. "_" .. old_shape
    local legacy_def = table.copy(def_copy)
    legacy_def.description = ""
    legacy_def.drop = shape_node_name
    legacy_def.groups = table.copy(def_copy.groups)
    legacy_def._doc_items_create_entry = false

    core.register_node(legacy_name, legacy_def)

    -- half_stair -> chevron looks rotated, so undo for that combination only.
    local needs_rotation_fix = shape == "chevron" and old_shape == "half_stair"
    register_legacy_shape_lbm(legacy_name, shape_node_name, needs_rotation_fix)
end

-- Register a shape's sub-block node (box, groups, textures, rotation) plus its legacy alias.
local function register_shape_node(name, def, reg_def, shape, is_machine_base, has_color, inner_tiles)
    local def_copy = table.copy(def)
    if is_machine_base then filter_safe_attributes(def_copy) end

    def_copy.groups = def_copy.groups or {}
    def_copy.groups[shape] = 1
    def_copy.groups.cnc = 1 -- lets already-cut sub-blocks go back into the CNC
    def_copy.groups.sub_block = 1
    def_copy.tiles = expand_tiles(reg_def.tiles or def_copy.tiles)

    -- Recipes built around this shape (the back-crafting recipes) are
    -- secondary/utility recipes, not a node's "main" recipe -- push them
    -- to the bottom of the Recipe tab's alternates list.
    def_copy.ui_sort_recipe = 21

    local node_box = {
        type = "fixed",
        fixed = assert(NODE_BOXES[shape], "no node box defined for shape " .. tostring(shape)),
    }

    -- Resolve this shape's rotation offset and corner style once
    local shape_offset = reg_def.rotation_offsets[shape]
    if shape_offset == nil then shape_offset = sbz_sub_blocks.default_rotation_offsets[shape] or 0 end
    local rotation_offset = reg_def.rotation_offset + shape_offset

    local corner_style = reg_def.corner_style_shapes[shape]
    if corner_style == nil then corner_style = sbz_sub_blocks.default_corner_style[shape] end

    -- Set placement rotation style based on shape, delegated to rotation.lua
    local facing_mode = rotation.resolve_facing_mode(shape, corner_style)
    local shape_mods = unifieddyes.def({
        description = def_copy.description .. " " .. SHAPE_HUMAN_NAMES[shape],
        drawtype = "nodebox",
        paramtype = "light",
        paramtype2 = has_color and "colorfacedir" or "facedir",
        param2 = 0,
        sunlight_propagates = true,
        use_texture_alpha = "clip",
        is_ground_content = false,
        node_placement_prediction = "",

        on_rotate = shared_on_rotate,
        on_place = shared_on_place,

        node_box = node_box,
        tiles = set_textures(def_copy.tiles, reg_def.align),
    })
    for k, v_mod in pairs(shape_mods) do
        def_copy[k] = v_mod
    end

    -- Strip the inherited place_param2 so it doesn't break stair/slab rotation overrides
    if def_copy.paramtype2 == "colorfacedir" or def_copy.paramtype2 == "facedir" then def_copy.place_param2 = nil end

    apply_shape_tiles(def_copy, reg_def, shape, reg_def.tex, inner_tiles)

    local shape_node_name = name .. "_" .. shape -- full block's name with a shape suffix
    core.register_node(shape_node_name, def_copy)

    -- Stash shape metadata so on_place can look it up instead of
    -- re-deriving it from the node name.
    sbz_sub_blocks._shape_info[shape_node_name] = {
        base = name,
        shape = shape,
        rotation_offset = rotation_offset,
        corner_style = corner_style,
        facing_mode = facing_mode,
    }

    register_legacy_alias(name, shape, def_copy, shape_node_name)
end

-- Places a sub-block shape directly at `pos` with an explicit facedir, skipping
-- raycast/click-geometry/octant-merge logic. For non-player placers.
-- Returns true on success, or false + reason on failure. Does NOT check protection
-- or consume the itemstack. That's the caller's responsibility.
function sbz_sub_blocks.place_shape_direct(pos, item_name, facedir_bits, color_bits)
    local shape_info = sbz_sub_blocks._shape_info[item_name]
    if not shape_info then return false, "not a registered sub-block shape" end

    facedir_bits = facedir_bits or 0
    if facedir_bits ~= math.floor(facedir_bits) or facedir_bits < 0 or facedir_bits > 23 then
        return false, "facedir_bits must be an integer 0-23"
    end

    local target_node = core.get_node(pos)
    local target_def = core.registered_nodes[target_node.name]
    if not (target_def and target_def.buildable_to) then return false, "target position isn't buildable_to" end

    core.set_node(pos, { name = item_name, param2 = facedir_bits + (color_bits or 0) })

    local def = core.registered_nodes[item_name]
    local sound = def and def.sounds and def.sounds.place
    if sound then core.sound_play(sound, { pos = pos, gain = 1.0, max_hear_distance = 8 }) end

    return true
end

local function migrate_inventory(inv)
    for listname in pairs(inv:get_lists()) do
        local list = inv:get_list(listname)

        for i, stack in ipairs(list) do
            local name = stack:get_name()

            for new_shape, old_shape in pairs(OLD_SHAPE_NAMES) do
                local old_suffix = "_" .. old_shape

                if name:sub(-#old_suffix) == old_suffix then
                    stack:set_name(name:sub(1, -#old_suffix - 1) .. "_" .. new_shape)
                    inv:set_stack(listname, i, stack)
                    break
                end
            end
        end
    end
end

core.register_on_joinplayer(function(player)
    migrate_inventory(player:get_inventory())
end)

-- Mark the original full node as cuttable, so the CNC machine picks it up
local function add_cnc_metadata(name, def, reg_def)
    local info_extra = {}
    if type(def.info_extra) == "table" then
        for i, line in ipairs(def.info_extra) do
            info_extra[i] = line
        end
    elseif type(def.info_extra) == "string" then
        info_extra[1] = def.info_extra
    end
    info_extra[#info_extra + 1] = S("This node can be cut using the CNC machine.")

    local groups = def.groups
    groups.cnc = 1
    groups.cnc_leveled = reg_def.leveled and 1 or 0

    core.override_item(name, { info_extra = info_extra, groups = groups })
end

local function normalize_reg_def(def, reg_def)
    reg_def = reg_def or {}
    if reg_def == "leveled" then reg_def = { leveled = true } end
    if reg_def.align == nil then reg_def.align = default_align(def) end
    reg_def.rotation_offset = reg_def.rotation_offset or 0
    reg_def.rotation_offsets = reg_def.rotation_offsets or {}
    reg_def.corner_style_shapes = reg_def.corner_style_shapes or {}

    return reg_def
end

function sbz_sub_blocks.register(name, reg_def)
    local def = assert(core.registered_nodes[name])
    reg_def = normalize_reg_def(def, reg_def)

    local inner_tiles = def.inner_tiles
    local has_color = COLOR_PARAMTYPE2[def.paramtype2] or false
    local is_machine_base = def.groups and def.groups.sbz_machine == 1

    -- First pass: register each shape's sub-block node.
    for _, shape in ipairs(SHAPE_LIST) do
        register_shape_node(name, def, reg_def, shape, is_machine_base, has_color, inner_tiles)
    end

    -- Register recipes for back-crafting sub-blocks to full blocks.
    crafting.register_backcrafts_for_node(name, SHAPE_LIST)

    if reg_def.leveled == true then sbz_sub_blocks.register_leveled_node(name, def, reg_def) end

    add_cnc_metadata(name, def, reg_def)
end
