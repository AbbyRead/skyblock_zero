--
-- Copy/paste handler for pipeworks:autocrafter.
--

local definition = {
    name = "autocrafter",
    nodes = { "pipeworks:autocrafter" },
    group = "autocrafter",
    protection_bypass_read = "interact",
}

function definition:copy(node, pos, player)
    local meta = core.get_meta(pos)
    local inv = meta:get_inventory()

    -- Read the 3x3 recipe grid; store only item names (counts are irrelevant for a recipe).
    local recipe = {}
    for slot = 1, inv:get_size("recipe") do
        local stack = inv:get_stack("recipe", slot)
        table.insert(recipe, stack:get_name())
    end

    return {
        description = core.registered_nodes[node.name].short_description,
        recipe = recipe,
        enabled = meta:get_int("enabled"),
        maxpow = meta:get_int("maxpow"),
        reserved_slots = meta:get_string("reserved_slots"),
    }
end

function definition:paste(node, pos, player, data)
    local meta = core.get_meta(pos)
    local inv = meta:get_inventory()

    -- Restore recipe slots. The autocrafter validates its recipe internally when an
    -- item is added or removed, so we track the last non-empty slot written so we can
    -- trigger that validation callback after restoring everything.
    local trigger_stack, trigger_index
    for index, itemname in ipairs(data.recipe) do
        local stack = ItemStack(itemname)
        if itemname ~= "" then
            stack:set_count(1)
            trigger_stack = stack
            trigger_index = index
        else
            stack:set_count(0)
        end
        inv:set_stack("recipe", index, stack)
    end

    meta:set_string("reserved_slots", data.reserved_slots)
    meta:set_int("maxpow", data.maxpow)

    local nodedef = core.registered_nodes[node.name]

    -- Trigger recipe validation through the node's inventory callbacks.
    -- If any recipe slot is filled, simulate a put; otherwise simulate a take
    -- from the output slot. Either way the autocrafter recalculates its recipe.
    if trigger_stack then
        nodedef.allow_metadata_inventory_put(pos, "recipe", trigger_index, trigger_stack, player)
    else
        nodedef.allow_metadata_inventory_take(pos, "output", 1, inv:get_stack("output", 1), player)
    end

    -- Toggle the enabled state. The field name is the opposite of the target state:
    -- send "on" to turn it off, "off" to turn it on (the node handler inverts it).
    nodedef.on_receive_fields(pos, "", { [data.enabled == 0 and "on" or "off"] = "1" }, player)
end

return definition
