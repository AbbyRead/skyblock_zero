local S = core.get_translator("sbz_sub_blocks")

local textures = sbz_sub_blocks.textures
local set_textures = textures.set_textures

local STEP_SIZE = 8

-- Registers an alternate "_leveled" variant of the full node using the
-- engine's built-in leveled nodebox drawtype.
function sbz_sub_blocks.register_leveled_node(name, def, reg_def)
    local leveled_def = table.copy(def)
    for k, v in pairs({
        description = leveled_def.description .. S(" - Leveled"),
        drawtype = "nodebox",
        paramtype = "light",
        paramtype2 = "leveled",
        sunlight_propagates = true,
        use_texture_alpha = "clip",
        is_ground_content = false,
        node_box = {
            type = "leveled",
            fixed = { -0.5, -0.5, -0.5, 0.5, 0.5, 0.5 },
        },
        tiles = set_textures(leveled_def.tiles, reg_def.align),
    }) do
        leveled_def[k] = v
    end
    core.register_node(name .. "_leveled", leveled_def)
end

local function modify_node(pos, steps_to_add, side_offset, control)
    local node = core.get_node(pos)
    if not node then return end

    local node_def = core.registered_nodes[node.name]
    if not node_def then return end

    local is_full = (node_def._layered_node ~= nil)
    local is_layer = (node_def.paramtype2 == "leveled" and node_def._full_node ~= nil)

    if not is_full and not is_layer then return end

    if control.zoom then
        core.remove_node(pos)
        return
    end

    -- Add any overflow onto a new layer node
    -- This block requires side_offset, which is only provided during placement (on_place).
    if is_full and steps_to_add > 0 and side_offset then
        local layer_name = node_def._layered_node
        local layer_def = core.registered_nodes[layer_name]
        if not layer_def then return end

        local max_level = layer_def.leveled or 64
        local target_pos = vector.add(pos, side_offset)
        local target_node = core.get_node(target_pos)
        if not target_node then return end

        if target_node.name == "air" then
            local new_level = math.min(math.round(steps_to_add * STEP_SIZE), max_level)
            if new_level > 0 then core.place_node(target_pos, { name = layer_name, param2 = new_level }) end
        elseif target_node.name == layer_name then
            local new_level = math.round(target_node.param2 + steps_to_add * STEP_SIZE)
            if new_level >= max_level then
                core.swap_node(target_pos, { name = node.name }) -- node.name = the full node
            else
                core.swap_node(target_pos, { name = layer_name, param2 = new_level })
            end
        end
        -- Anything else (another full node, solid stone, etc.) blocks it.  Do nothing.
        return
    end

    local layer_name = is_full and node_def._layered_node or node.name
    local full_name = is_layer and node_def._full_node or node.name
    local layer_def = core.registered_nodes[layer_name]

    local max_level = (layer_def and layer_def.leveled) or 64
    local current_level = is_full and max_level or node.param2
    local new_level = math.round(current_level + steps_to_add * STEP_SIZE)

    if new_level >= max_level then
        core.swap_node(pos, { name = full_name })
    elseif new_level <= 0 then
        core.remove_node(pos)
    else
        core.swap_node(pos, { name = layer_name, param2 = new_level })
    end
end

core.register_craftitem("sbz_sub_blocks:leveled_node_tool", {
    description = S("Leveled Node Tool"),
    info_extra = {
        S("Placing: Increase level by 1"),
        S("Breaking: Decrease level by 1"),
        S("Shift+<any action>: Multiply the increase/decrease by 5"),
        S("Aux+<any action>: Mountain making mode, and multiplies by 5, radius is changed by shift"),
        S("Zoom+<any action>: Resets the level"),
    },
    groups = {
        ui_decor = 1,
        not_in_creative_inventory = 1, --[[ !!UNUSED!!]]
    },
    inventory_image = "scepter_of_esus.png",
    range = 10,
    liquids_pointable = true,

    ---@param user core.PlayerRef
    on_place = function(itemstack, user, pointed_thing)
        if not user or not user:is_player() then return itemstack end
        if pointed_thing.type ~= "node" then return itemstack end

        local center_pos = pointed_thing.under
        -- direction of the face that was clicked, e.g. (0,1,0) for a top face
        local side_offset = vector.subtract(pointed_thing.above, pointed_thing.under)
        local control = user:get_player_control()

        local base_steps = 1
        local radius = 1

        if control.aux1 then
            base_steps = base_steps * 2
            radius = control.sneak and 30 or 5
        elseif control.sneak then
            base_steps = base_steps * 2
        end

        if radius == 1 then
            modify_node(center_pos, base_steps, side_offset, control)
        else
            local min_pos = vector.subtract(center_pos, radius)
            local max_pos = vector.add(center_pos, radius)
            local y = center_pos.y

            for x = min_pos.x, max_pos.x do
                for z = min_pos.z, max_pos.z do
                    local target_pos = vector.new(x, y, z)
                    local distance = vector.distance(center_pos, target_pos)

                    if distance <= radius then
                        local falloff = math.max(0, math.abs(base_steps) - distance)
                        local final_steps = (base_steps > 0) and falloff or -falloff

                        if final_steps ~= 0 then modify_node(target_pos, final_steps, side_offset, control) end
                    end
                end
            end
        end

        return itemstack
    end,

    ---@param user core.PlayerRef
    on_use = function(itemstack, user, pointed_thing)
        if not user or not user:is_player() then return itemstack end
        if pointed_thing.type ~= "node" then return itemstack end

        local center_pos = pointed_thing.under
        local control = user:get_player_control()

        local base_steps = -1
        local radius = 1

        if control.aux1 then
            base_steps = base_steps * 2
            radius = control.sneak and 30 or 5
        elseif control.sneak then
            base_steps = base_steps * 2
        end

        if radius == 1 then
            modify_node(center_pos, base_steps, nil, control)
        else
            local min_pos = vector.subtract(center_pos, radius)
            local max_pos = vector.add(center_pos, radius)
            local y = center_pos.y

            for x = min_pos.x, max_pos.x do
                for z = min_pos.z, max_pos.z do
                    local target_pos = vector.new(x, y, z)
                    local distance = vector.distance(center_pos, target_pos)

                    if distance <= radius then
                        local falloff = math.max(0, math.abs(base_steps) - distance)
                        local final_steps = (base_steps > 0) and falloff or -falloff

                        if final_steps ~= 0 then modify_node(target_pos, final_steps, nil, control) end
                    end
                end
            end
        end

        return itemstack
    end,

    stack_max = 1,
})
