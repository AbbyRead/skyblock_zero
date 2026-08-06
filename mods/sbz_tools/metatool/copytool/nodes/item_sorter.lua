--
-- Register item sorter for copytool
-- Copy/paste handler for pipeworks:item_sorter.
--

local S = core.get_translator("metatable")
local inv_size = 6 -- slots per sorting line

local definition = {
    name = "item_sorter",
    nodes = { "pipeworks:item_sorter" },
    group = "sorting tube",
    protection_bypass_read = "interact",
}

function definition:copy(node, pos, player)
    local meta = core.get_meta(pos)
    local inv = meta:get_inventory()

    -- Save the on/off toggle for each sorting line, keyed by texture facing direction.
    -- Key order matches tile indices: 1=top(+Y), 2=bottom(-Y), 3=east(+X), 4=west(-X), 5=south(-Z), 6=north(+Z)
    local enabled = {
        -- keys are "l#s" as in "Line # State"
        meta:get_int("l1s"),  -- top    (+Y, green)
        meta:get_int("l2s"),  -- bottom (-Y, yellow)
        meta:get_int("l3s"),  -- east   (+X, blue)
        meta:get_int("l4s"),  -- west   (-X, red)
        meta:get_int("l5s"),  -- south  (-Z, white)
        meta:get_int("l6s"),  -- north  (+Z, black)
    }

    -- Read every item filter slot across all 6 lines.
    -- Sorting tubes only care about item names, not stack counts.
    local inv_data = {}
    local itemcount = 0
    for i = 1, 6 do
        inv_data[i] = {}
        for slot = 1, inv_size do
            local stack = inv:get_stack("line" .. i, slot)
            if not stack:is_empty() then
                inv_data[i][slot] = stack:get_name()
                itemcount = itemcount + 1
            else
                inv_data[i][slot] = ""
            end
        end
    end

    -- Return filter's configuration state description and tables
    return {
        description = S("Items: @1 States: @2", itemcount, table.concat(enabled, ",")),
        enabled = enabled,
        inventory = inv_data,
    }
end

function definition:paste(node, pos, player, data)
    local meta = core.get_meta(pos)
    local inv = meta:get_inventory()

    -- Restore output direction enable state.
    for index, value in ipairs(data.enabled) do
        meta:set_int("l" .. index .. "s", value)
    end

    -- Restore filter configuration "inventories".
    for index, slots in ipairs(data.inventory) do
        for slot_idx, item in ipairs(slots) do
            inv:set_stack("line" .. index, slot_idx, ItemStack(item))
        end
    end

    -- Trigger the node's own formspec handler with empty fields so it
    -- refreshes its internal state (e.g. recalculates display).
    local nodedef = core.registered_nodes[node.name]
    nodedef.on_receive_fields(pos, "", {}, player)
end

return definition
