local S = core.get_translator("drawers")

-- Drawer state lives in node meta only, keyed by (pos, slot). Functions here
-- never touch entities or node_visuals; callers refresh after a change.

---@class drawers.SlotState
---@field name string Item name, "" when empty
---@field count integer
---@field max_count integer
---@field base_stack_max integer
---@field stack_max_factor integer

local slots = {}
drawers.slots = slots

---@param pos vector
---@return integer? Slot count (1, 2 or 4), nil if not a drawer
function slots.type(pos)
    local node = core.get_node_or_nil(pos)
    if not node then return nil end
    local n = core.get_item_group(node.name, "drawer")
    if n <= 0 then return nil end
    return n
end

---@param pos vector
---@param slot integer
---@return string? Meta key suffix, nil if no such slot
function slots.suffix(pos, slot)
    local n = slots.type(pos)
    if not n or slot < 1 or slot > n then return nil end
    if n == 1 then return "" end
    return tostring(slot)
end

---@param visualid string|integer
---@return integer
function slots.slot_of(visualid)
    if visualid == "" then return 1 end
    return tonumber(visualid) or 1
end

---@param pos vector
---@return fun(): integer?
function slots.each(pos)
    local n = slots.type(pos) or 0
    local i = 0
    return function()
        i = i + 1
        if i <= n then return i end
    end
end

---@param pos vector
---@param slot integer
---@return drawers.SlotState?
function slots.read(pos, slot)
    local vid = slots.suffix(pos, slot)
    if not vid then return nil end
    local meta = core.get_meta(pos)
    return {
        name = meta:get_string("name" .. vid),
        count = meta:get_int("count" .. vid),
        max_count = meta:get_int("max_count" .. vid),
        base_stack_max = meta:get_int("base_stack_max" .. vid),
        stack_max_factor = meta:get_int("stack_max_factor" .. vid),
    }
end

---@param pos vector
---@param slot integer
---@param st drawers.SlotState
function slots.write(pos, slot, st)
    local vid = slots.suffix(pos, slot)
    if not vid then return end
    local meta = core.get_meta(pos)
    meta:set_int("count" .. vid, st.count)
    meta:set_string("name" .. vid, st.name)
    meta:set_int("max_count" .. vid, st.max_count)
    meta:set_int("base_stack_max" .. vid, st.base_stack_max)
    meta:set_int("stack_max_factor" .. vid, st.stack_max_factor)
end

-- Clears `st.name` when empty. Stored text has no trailing newlines.
---@param pos vector
---@param slot integer
---@param st drawers.SlotState
---@return string infotext
function slots.update_infotext(pos, slot, st)
    local vid = slots.suffix(pos, slot)
    if not vid then return "" end
    local meta = core.get_meta(pos)

    local description = ""
    local def = core.registered_items[st.name]
    if def then
        description = def.short_description or def.description or ""
    end

    if st.count <= 0 then
        st.name = ""
        meta:set_string("name" .. vid, st.name)
        description = S("Empty")
    end

    local infotext = drawers.gen_info_text(description, st.count, st.stack_max_factor, st.base_stack_max)
    meta:set_string("entity_infotext" .. vid, infotext)
    return infotext
end

---@param pos vector
---@param slot integer
---@param stack ItemStack
---@return integer Number of items that fit
function slots.can_insert(pos, slot, stack)
    local st = slots.read(pos, slot)
    if not st then return 0 end
    if stack:get_name() == "" or stack:get_count() <= 0 then return 0 end

    -- items with metadata are rejected
    if #stack:get_meta():get_keys() > 0 then return 0 end

    if st.name == "" and stack:get_stack_max() ~= 1 then
        -- cap at the would-be capacity so compressed stacks split across slots
        return math.min(stack:get_count(), stack:get_stack_max() * math.max(st.stack_max_factor, 1))
    end

    if st.name ~= stack:get_name() then return 0 end

    if (st.count + stack:get_count()) <= st.max_count then return stack:get_count() end
    return st.max_count - st.count
end

-- Mutates and returns `stack`; `ItemStack("")` when fully consumed.
---@param pos vector
---@param slot integer
---@param stack ItemStack
---@param insert_all boolean false inserts a single item
---@return ItemStack leftover
---@return integer inserted Items moved into the slot
function slots.try_insert(pos, slot, stack, insert_all)
    local insert_count = slots.can_insert(pos, slot, stack)
    if insert_count == 0 then return stack, 0 end

    if not insert_all then insert_count = 1 end

    local st = slots.read(pos, slot) --[[@as drawers.SlotState]]

    if st.name == "" then
        st.count = 0
        st.name = stack:get_name()
        st.max_count = stack:get_stack_max() * st.stack_max_factor
        st.base_stack_max = stack:get_stack_max()
    end

    st.count = st.count + insert_count
    slots.update_infotext(pos, slot, st)
    slots.write(pos, slot, st)

    stack:take_item(insert_count)
    if stack:get_count() == 0 then return ItemStack(""), insert_count end
    return stack, insert_count
end

---@param pos vector
---@param slot integer
---@param count integer
---@return ItemStack? taken nil when the slot is empty
function slots.take_items(pos, slot, count)
    local st = slots.read(pos, slot)
    if not st or st.count <= 0 then return nil end

    if count > st.count then count = st.count end

    local stack = ItemStack(st.name)
    stack:set_count(count)

    st.count = st.count - count
    slots.update_infotext(pos, slot, st)
    slots.write(pos, slot, st)

    return stack
end

---@param pos vector
---@param slot integer
---@return ItemStack?
function slots.take_stack(pos, slot)
    local st = slots.read(pos, slot)
    if not st then return nil end
    return slots.take_items(pos, slot, ItemStack(st.name):get_stack_max())
end

---@param pos vector Drawer node
---@param stack ItemStack
function slots.drop_stack(pos, stack)
    if stack:get_count() > stack:get_stack_max() then
        core.log("warning", "[drawers] Dropping item stack with higher count than allowed")
    end
    local drop_pos = core.find_node_near(pos, 1, { "air" }, false) or vector.offset(pos, 0, 1, 0)
    core.item_drop(stack, nil, drop_pos)
end

-- Drop stacks until the count fits `st.max_count`; mutates `st`.
---@param pos vector
---@param st drawers.SlotState
local function drop_overload(pos, st)
    while st.count > st.max_count do
        local remove_count = st.count - st.max_count
        if remove_count > st.base_stack_max then remove_count = st.base_stack_max end
        st.count = st.count - remove_count
        local stack = ItemStack(st.name)
        stack:set_count(remove_count)
        slots.drop_stack(pos, stack)
    end
end

-- Applies to every slot of the node. `factor` may be fractional; it is used
-- as is during the call and truncated by `set_int` when stored.
---@param pos vector
---@param factor number
---@return integer[] changed Slots that were rewritten
function slots.set_stack_max_factor(pos, factor)
    local changed = {}
    for slot in slots.each(pos) do
        local st = slots.read(pos, slot) --[[@as drawers.SlotState]]
        st.stack_max_factor = factor
        st.max_count = factor * st.base_stack_max

        drop_overload(pos, st)
        slots.update_infotext(pos, slot, st)
        slots.write(pos, slot, st)
        changed[#changed + 1] = slot
    end
    return changed
end

---@param pos vector
function slots.play_insert_sound(pos)
    core.sound_play("gen_slide_brippy_in", {
        pos = pos,
        max_hear_distance = 6,
        gain = 2.0,
    })
end

---@param pos vector
function slots.play_take_sound(pos)
    core.sound_play("gen_slide_brippy_out", {
        pos = pos,
        max_hear_distance = 6,
        gain = 2.0,
    })
end

return slots
