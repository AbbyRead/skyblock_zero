local S = core.get_translator("sbz_multiblocks")

sbz_api.multiblocks = {}
local multiblocks = sbz_api.multiblocks

function multiblocks.register_multiblock(def) end

-- validate and link
--[[
schem format:
{
    data = {[pos] = name|function},
    categories = {
        [name] = {
            [name] = true,
            [name2] = true,
        }
    },
    limits = {
        [name] = { min = , max = }
    },
    item_input = <name>,
    item_output = <name>,
    power_input = <name>,
}

returns:
{
    success = false,
    errmsg = "poo poo"
}
OR
{
    success = true,

    item_input = <pos>|nil,
    item_output = <pos>|nil,
    power_port = <pos>,
}
]]
-- I mean, i'm not going to rotate it with those weird angles am i
-- ok it's the easiest way
local h = core.hash_node_position
function multiblocks.rotate_schematic(schem, dir)
    local angles = vector.dir_to_rotation(dir)
    local newdata = {}
    for k, v in pairs(schem.data) do
        -- yup simple
        newdata[h(vector.rotate(core.get_position_from_hash(k), angles))] = v
    end
    schem.data = newdata
    return schem
end

-- Links between the nodes of a multiblock are stored as offsets from the node
-- holding them (<key>_offset), not as positions, so a multiblock moved together
-- with its meta (camps) keeps working. Links saved as positions (<key>) are
-- converted when first read, if they still point at the right kind of node.
local link_groups = {
    controller_pos = "multiblock_controller",
    controller_positions = "multiblock_controller",
    power_port = "multiblock_power_port",
    item_output = "multiblock_item_output",
    fluid_input = "fluid_pipe_stores",
    fluid_output = "fluid_pipe_stores",
}

-- meta can be a NodeMetaRef or the table from after_dig_node
local function meta_get(meta, key)
    if type(meta) == "table" then return (meta.fields or {})[key] or "" end
    return meta:get_string(key)
end

local function is_group(target, group)
    local node = sbz_api.get_node_force(target)
    return node ~= nil and core.get_item_group(node.name, group) > 0
end

function multiblocks.set_link(pos, meta, key, target)
    meta:set_string(key, "")
    meta:set_string(key .. "_offset", target and vector.to_string(vector.subtract(target, pos)) or "")
end

function multiblocks.get_link(pos, meta, key)
    local offset = vector.from_string(meta_get(meta, key .. "_offset"))
    if offset then return vector.add(pos, offset) end
    local target = vector.from_string(meta_get(meta, key))
    if not target then return end
    if not is_group(target, link_groups[key]) then target = nil end
    if type(meta) ~= "table" then multiblocks.set_link(pos, meta, key, target) end
    return target
end

-- controllers sharing a wallsharing node
function multiblocks.set_links(pos, meta, key, targets)
    local offsets = {}
    for _, target in ipairs(targets) do
        offsets[#offsets + 1] = vector.subtract(target, pos)
    end
    meta:set_string(key, "")
    meta:set_string(key .. "_offset", core.serialize(offsets))
end

function multiblocks.get_links(pos, meta, key)
    local offsets = core.deserialize(meta_get(meta, key .. "_offset"))
    local targets = {}
    if offsets then
        for _, offset in ipairs(offsets) do
            targets[#targets + 1] = vector.add(pos, offset)
        end
        return targets
    end
    local legacy = core.deserialize(meta_get(meta, key))
    if not legacy then return targets end
    for _, target in ipairs(legacy) do
        if is_group(target, link_groups[key]) then targets[#targets + 1] = vector.new(target) end
    end
    if type(meta) ~= "table" then multiblocks.set_links(pos, meta, key, targets) end
    return targets
end

-- the controller a part belongs to, if it is still there
function multiblocks.get_controller(pos, meta)
    local target = multiblocks.get_link(pos, meta, "controller_pos")
    if target and is_group(target, "multiblock_controller") then return target end
end

local uh = core.get_position_from_hash
local h = core.hash_node_position
function multiblocks.form_multiblock(pos, schem)
    local schemdata = schem.data
    local returns = {
        success = true,
    }

    local limits = {}
    local category_funcs = {} -- cache them cuz why not :D

    for hpos, node_match in pairs(schemdata) do
        local ipos = vector.add(pos, uh(hpos))
        local node = sbz_api.get_node_force(ipos)
        if not node then
            return {
                success = false,
                errmsg = S(
                    "Congratulations! You got a very rare error, are you proud of yourself... for trying to form a multiblock in un-generated terrain/world border hoping it would crash the game"
                ),
            }
        end
        if schem.categories[node_match] then
            if category_funcs[node_match] then
                node_match = category_funcs[node_match]
            else
                local old_node_match = node_match
                category_funcs[node_match] = function(pos_, node_)
                    return schem.categories[old_node_match][node_.name]
                end
                node_match = category_funcs[node_match]
            end
        end

        local matches = false
        if type(node_match) == "string" then
            matches = node_match == node.name
        elseif type(node_match) == "function" then
            matches = node_match(ipos, node)
        end
        if not matches then
            local error_specifics = "??"
            if type(node_match) == "string" then
                error_specifics = S("At the position: ")
                    .. vector.to_string(ipos)
                    .. ' there should have been a node with technical name of "'
                    .. node_match
                    .. '", but you placed "'
                    .. node.name
                    .. '" instead'
            else
                error_specifics = S("At the position: ")
                    .. vector.to_string(ipos)
                    .. " you got something wrong. Read the manual for instructions on how to build the multiblock."
            end
            return {
                success = false,
                errmsg = [[Multiblock not complete! ]] .. error_specifics,
            }
        end
        if node.name == schem.item_input then returns.item_input = ipos end
        if node.name == schem.item_output then returns.item_output = ipos end
        if node.name == schem.power_port then returns.power_port = ipos end
        if schem.limits[node.name] then limits[node.name] = (limits[node.name] or 0) + 1 end
        -- if it can't wallshare check if its occupied
        if core.get_item_group(node.name, "wallsharing") ~= 1 then
            local meta = core.get_meta(ipos)
            local controller_pos = multiblocks.get_controller(ipos, meta)
            if controller_pos and core.hash_node_position(controller_pos) ~= core.hash_node_position(pos) then
                return {
                    success = false,
                    errmsg = S("Cannot wallshare with ")
                        .. node.name
                        .. ", other controller is at "
                        .. vector.to_string(controller_pos)
                        .. ", problematic position: "
                        .. vector.to_string(ipos),
                }
            end
        end
    end

    -- great... now lets check the limits
    for name, limit in pairs(schem.limits) do
        if (limits[name] or 0) < limit.min then
            return {
                success = false,
                errmsg = S("You have to have at least ") .. limit.min .. " node(s) of " .. name,
            }
        elseif (limits[name] or 0) > limit.max then
            return {
                success = false,
                errmsg = S("You can only have ") .. limit.max .. " node(s) of " .. name,
            }
        end
    end
    -- now... actually link it
    for hpos in pairs(schemdata) do
        local ipos = vector.add(pos, uh(hpos))
        local node = sbz_api.get_node_force(ipos) or {}
        local meta = core.get_meta(ipos)
        if core.get_item_group(node.name, "wallsharing") == 1 then
            local controller_positions = multiblocks.get_links(ipos, meta, "controller_positions")
            local linked = false
            for _, v in ipairs(controller_positions) do
                if h(v) == h(pos) then linked = true end
            end
            if not linked then controller_positions[#controller_positions + 1] = pos end
            multiblocks.set_links(ipos, meta, "controller_positions", controller_positions)
        else
            multiblocks.set_link(ipos, meta, "controller_pos", pos)
        end
    end
    return returns
end

function multiblocks.break_multiblock(pos, schem)
    for hpos in pairs(schem.data) do
        local ipos = vector.add(pos, uh(hpos))
        local node = sbz_api.get_node_force(ipos) or {}
        local meta = core.get_meta(ipos)
        if core.get_item_group(node.name, "wallsharing") == 1 then
            local controller_positions = multiblocks.get_links(ipos, meta, "controller_positions")
            for k = #controller_positions, 1, -1 do
                if h(controller_positions[k]) == h(pos) then table.remove(controller_positions, k) end
            end
            multiblocks.set_links(ipos, meta, "controller_positions", controller_positions)
        else
            local controller_pos = multiblocks.get_link(ipos, meta, "controller_pos")
            if controller_pos and vector.equals(controller_pos, pos) then
                multiblocks.set_link(ipos, meta, "controller_pos", nil)
            end
        end
        -- if core.get_item_group(node.name, "multiblock_controller") == 1 then
        --     core.registered_nodes[node.name].on_multiblock_break(pos, meta)
        -- end
    end
end

function multiblocks.after_dig(pos, oldnode, oldmeta, digger)
    local controller_positions = multiblocks.get_links(pos, oldmeta, "controller_positions")
    local controller_pos = multiblocks.get_link(pos, oldmeta, "controller_pos")
    if #controller_positions > 0 then
        for _, cpos in pairs(controller_positions) do
            local cnode = sbz_api.get_node_force(cpos)

            if cnode then
                local cdef = core.registered_nodes[cnode.name]
                if cdef.get_schematic then
                    local schem = cdef.get_schematic(cpos, oldmeta)
                    multiblocks.break_multiblock(cpos, schem)
                end
            end
        end
    elseif controller_pos then
        local cnode = sbz_api.get_node_force(controller_pos)
        if cnode then
            local cdef = core.registered_nodes[cnode.name]
            if cdef.get_schematic then
                local schem = cdef.get_schematic(controller_pos, oldmeta)
                multiblocks.break_multiblock(controller_pos, schem)
            end
        end
    end
end

function multiblocks.after_dig_controller(name)
    return function(pos, oldnode, oldmeta, digger)
        local def = core.registered_nodes[name]
        local schem = def.get_schematic(pos, oldmeta, oldnode)
        multiblocks.break_multiblock(pos, schem)
    end
end

-- Links are stored as offsets, so a multiblock moved together with its meta
-- (camps) keeps working. Breaking it here would wipe the links on every part,
-- so a move deliberately leaves them alone.
function multiblocks.before_movenode(from_pos, to_pos) end

local mp = core.get_modpath(core.get_current_modname())

dofile(mp .. "/visuals.lua")
dofile(mp .. "/blast_furnace.lua")
dofile(mp .. "/blast_furnace_recipes.lua")
dofile(mp .. "/large_liquid_storage.lua")
dofile(mp .. "/giga_crusher.lua")
dofile(mp .. "/fissile_salt_reactor.lua")

core.register_chatcommand("build_multiblock", {
    description = S("Build out a multiblock controller's build plan"),
    privs = {
        ["server"] = true,
    },
    params = '<pos | "here">',
    func = function(name, param)
        local player = core.get_player_by_name(name)
        if not player then return false end
        local pos = vector.from_string(param)
        if pos == nil then pos = player:get_pos() end
        local node = core.get_node(pos)
        local nodename = node.name
        local reg = core.registered_nodes[nodename]
        if reg.get_schematic then
            local schem = reg.get_schematic(pos)
            local data = schem.data
            local uh = core.get_position_from_hash
            for k, v in pairs(schem.data) do
                local node_pos = uh(k)
                local node_name = v
                if not core.registered_nodes[node_name] then node_name = schem.categories[node_name].default end
                core.set_node(vector.add(node_pos, pos), { name = node_name })
            end
            return true, S("Done (But this doesn't guarantee a valid multiblock.)")
        else
            return false, S("That node isn't a multiblock controller")
        end
    end,
})
