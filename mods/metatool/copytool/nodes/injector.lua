--
-- Copy/paste handler for pipeworks:automatic_filter_injector.
--

local definition = {
    name = "filter",
    nodes = { "pipeworks:automatic_filter_injector" },
    group = "injector",
    protection_bypass_read = "interact",
}

function definition:copy(node, pos, player)
    local meta = core.get_meta(pos)
    local inv = meta:get_inventory()

    -- Read the filter inventory. Each slot is stored as a full item table
    -- (name + count + wear + meta) or "" for empty slots.
    local inv_data = {}
    for slot = 1, inv:get_size("main") do
        local stack = inv:get_stack("main", slot)
        if not stack:is_empty() then
            inv_data[slot] = stack:to_table()
        else
            inv_data[slot] = ""
        end
    end

    return {
        description = core.registered_nodes[node.name].short_description,
        inventory = inv_data,
        slotseq_mode = meta:get_int("slotseq_mode"),
        slotseq_index = meta:get_int("slotseq_index"),
        exmatch_mode = meta:get_int("exmatch_mode"),
    }
end

function definition:paste(node, pos, player, data)
    local meta = core.get_meta(pos)
    local inv = meta:get_inventory()

    -- Support old save data where index 1 was a phantom blank entry (off-by-one error).
    local offset = (type(data.inventory[1]) == "table" and next(data.inventory[1]) == nil) and 1 or 0
    for index, item in ipairs(data.inventory) do
        inv:set_stack("main", index - offset, ItemStack(item))
    end

    meta:set_int("slotseq_mode", data.slotseq_mode)
    meta:set_int("slotseq_index", data.slotseq_index)
    meta:set_int("exmatch_mode", data.exmatch_mode)

    -- Trigger the node's own formspec handler with empty fields to refresh its state.
    local nodedef = core.registered_nodes[node.name]
    nodedef.on_receive_fields(pos, "", {}, player)
end

return definition
