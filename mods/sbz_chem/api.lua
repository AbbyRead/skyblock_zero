local PEBBLES_PER_GRAVEL = 8

local GRAVEL_OF_PEBBLES = {
    ["sbz_resources:pebbles"] = "sbz_resources:gravel",
    ["sbz_resources:enhanced_pebbles"] = "sbz_resources:enhanced_gravel",
}

local PEBBLES_GRAVEL_INFO = {}
for pebble_name, gravel_name in pairs(GRAVEL_OF_PEBBLES) do
    local max_stack = ItemStack(pebble_name):get_stack_max()
    PEBBLES_GRAVEL_INFO[pebble_name] = {
        gravel_name = gravel_name,
        max_stack = max_stack,
        gravel_per_full_stack = math.floor(max_stack / PEBBLES_PER_GRAVEL),
    }
end

---@param inv InvRef
---@param list_name? string
function _sbz_chem.try_consolidate_pebbles(inv, list_name)
    list_name = list_name or "dst"
    local list = inv:get_list(list_name) or {}
    local counts_by_pebble = {}

    for _, stack in ipairs(list) do
        local name = stack:get_name()
        if PEBBLES_GRAVEL_INFO[name] and not stack:is_empty() then
            counts_by_pebble[name] = (counts_by_pebble[name] or 0) + stack:get_count()
        end
    end

    for pebble_name, total_count in pairs(counts_by_pebble) do
        local info = PEBBLES_GRAVEL_INFO[pebble_name]
        local full_stacks = math.floor(total_count / info.max_stack)
        local pebbles_to_convert = full_stacks * info.max_stack

        -- Require at least one full stack AND additional pebbles beyond that
        -- Note: This is so that AFIs can still extract full pebbles stacks... sometimes.  It
        --       would require setting "Exact: On" with a stack of 256 pebbles in the AFI spec
        --       and for the centrifuge spin to end with just one stack of 256 pebbles first.
        --       Or maybe it depends on the machine priority per tick or something, idk.
        if full_stacks >= 1 and total_count > pebbles_to_convert then
            local gravel_gain = full_stacks * info.gravel_per_full_stack
            if gravel_gain >= 1 and gravel_gain == math.floor(gravel_gain) then
                local gravel_stack = ItemStack(info.gravel_name .. " " .. tostring(gravel_gain))
                local to_remove = ItemStack(pebble_name .. " " .. tostring(pebbles_to_convert))

                if inv:room_for_item(list_name, gravel_stack) then
                    inv:remove_item(list_name, to_remove)
                    inv:add_item(list_name, gravel_stack)
                end
            end
        end
    end
end

_sbz_chem.PEBBLES_PER_GRAVEL = PEBBLES_PER_GRAVEL
_sbz_chem.GRAVEL_OF_PEBBLES = GRAVEL_OF_PEBBLES
