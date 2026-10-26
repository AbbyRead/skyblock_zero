local S = core.get_translator("drawers")
local fs_version = "formspec_version[7]"

-- Used for Drawer Controller's GUI
function drawers.inventory_list(posy)
    local hotbar_row_posy = posy + 1.25
    local list_fs = "list[current_player;main;0.5,"
        .. posy
        .. ";8,1;]"
        .. "list[current_player;main;0.5,"
        .. hotbar_row_posy
        .. ";8,3;8]"
    return fs_version .. list_fs
end

function drawers.gen_info_text(basename, count, factor, stack_max)
    local maxCount = stack_max * factor
    local percent = count / maxCount * 100
    -- round the number (float -> int)
    percent = math.floor(percent + 0.5)

    if count == 0 then
        return S("@1 (@2% full)", basename, tostring(percent))
    else
        return S("@1 @2 (@3% full)", tostring(count), basename, tostring(percent))
    end
end

-- Kept for API compatibility; the logic lives in node_visuals.
function drawers.get_inv_image(name)
    return node_visuals.get_inventory_image(name)
end

function drawers.update_drawer_upgrades(pos)
    local node = core.get_node(pos)
    local ndef = core.registered_nodes[node.name]
    local drawerType = ndef.groups.drawer

    -- default number of slots/stacks
    local stackMaxFactor = ndef.drawer_stack_max_factor

    -- storage percent with all upgrades
    local storagePercent = 100

    -- get info of all upgrades
    local inventory = core.get_meta(pos):get_inventory():get_list("upgrades") or {}
    for _, itemStack in pairs(inventory) do
        local iname = itemStack:get_name()
        local idef = core.registered_items[iname]
        local addPercent = idef.groups.drawer_upgrade or 0

        storagePercent = storagePercent + addPercent
    end

    -- i.e.: 150% / 100 => 1.50
    stackMaxFactor = math.floor(stackMaxFactor * (storagePercent / 100))
    -- calculate stack_max factor for a single drawer
    stackMaxFactor = stackMaxFactor / drawerType

    -- set the new stack max factor in all visuals
    local drawer_visuals = drawers.drawer_visuals[core.hash_node_position(pos)]
    if not drawer_visuals then return end

    for _, visual in pairs(drawer_visuals) do
        visual:setStackMaxFactor(stackMaxFactor)
    end
end

-- Helper mostly for randomizing position of drops around the node when it's dug
function drawers.randomize_pos(pos)
    local rndpos = table.copy(pos)
    local x = math.random(-50, 50) * 0.01
    local z = math.random(-50, 50) * 0.01
    rndpos.x = rndpos.x + x
    rndpos.y = rndpos.y + 0.25
    rndpos.z = rndpos.z + z
    return rndpos
end

function drawers.node_tiles_front_other(front, other)
    return { other, other, other, other, other, front }
end
