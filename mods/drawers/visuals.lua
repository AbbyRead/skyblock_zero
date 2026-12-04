local slots = drawers.slots

local LEGACY_ENTITY = "drawers:visual"

-- Drawer fronts are recessed, so visuals sit closer than a full cube face.
local DEPTH = 0.45

-- Layout per drawer type: cells of 0.4374 separated by a 0.0126 gap.
local LAYOUTS = {
    [1] = { dir = "row", pad = 0, gap = 0, size = { x = 0.8748, y = 0.8748 } },
    [2] = { dir = "column", pad = 0, gap = 0.0126, size = { x = 0.8748, y = 0.8874 } },
    [4] = { dir = "grid", cols = 2, pad = 0, gap = 0.0126, size = { x = 0.8874, y = 0.8874 } },
}

-- Icon size as a fraction of its cell.
local ICON_SCALE = 0.6859

-- Trailing newlines keep the infotext clear of the hover cursor.
local INFOTEXT_PAD = "\n\n\n\n\n"

---@param pos vector
---@return table[] entries One pointable entry per slot
local function items(pos)
    local list = {}
    for slot in slots.each(pos) do
        local st = slots.read(pos, slot) --[[@as drawers.SlotState]]
        local meta = core.get_meta(pos)
        local entry = {
            pointable = true,
            scale = ICON_SCALE,
            infotext = meta:get_string("entity_infotext" .. slots.suffix(pos, slot)) .. INFOTEXT_PAD,
        }
        if st.name ~= "" then entry.item = st.name end
        list[slot] = entry
    end
    return list
end

---@param pos vector
---@param slot integer
---@param clicker PlayerRef
local function on_rightclick(pos, slot, clicker)
    local player_name = clicker:get_player_name()
    if core.is_protected(pos, player_name) then
        core.record_protection_violation(pos, player_name)
        return
    end

    local st = slots.read(pos, slot)
    if not st then return end

    local sneak = clicker:get_player_control().sneak
    local changed = false

    if st.name ~= "" and clicker:get_wielded_item():get_name() == "" and not sneak then
        -- bare hand: insert everything from the main inventory
        local inv = clicker:get_inventory()
        for i = 1, inv:get_size("main") do
            local leftover, inserted = slots.try_insert(pos, slot, inv:get_stack("main", i), true)
            if inserted > 0 then changed = true end
            inv:set_stack("main", i, leftover)
        end
    else
        local leftover, inserted = slots.try_insert(pos, slot, clicker:get_wielded_item(), not sneak)
        if inserted > 0 then changed = true end
        clicker:set_wielded_item(leftover)
    end

    if changed then
        slots.play_insert_sound(pos)
        node_visuals.refresh(pos)
    end
end

---@param pos vector
---@param slot integer
---@param puncher PlayerRef
local function on_punch(pos, slot, puncher)
    if not slots.type(pos) then return end

    local player_name = puncher:get_player_name()
    if core.is_protected(pos, player_name) then
        core.record_protection_violation(pos, player_name)
        return
    end

    local st = slots.read(pos, slot)
    if not st then return end

    local inv = puncher:get_inventory()
    if inv == nil then return end

    local add_stack = not puncher:get_player_control().sneak
    local space_checker = ItemStack(st.name)
    if add_stack then space_checker:set_count(space_checker:get_stack_max()) end
    if not inv:room_for_item("main", space_checker) then return end

    local stack
    if add_stack then
        stack = slots.take_stack(pos, slot)
    else
        stack = slots.take_items(pos, slot, 1)
    end

    if stack ~= nil then
        inv:add_item("main", stack)
        slots.play_take_sound(pos)
        node_visuals.refresh(pos)
    end
end

-- Call right after `core.register_node` for each drawer node.
---@param nodename string
function drawers.register_visuals(nodename)
    local n = core.get_item_group(nodename, "drawer")
    local layout = LAYOUTS[n]
    assert(layout, "[drawers] no visual layout for " .. nodename)

    node_visuals.register(nodename, {
        face = "front",
        max = n,
        depth = DEPTH,
        layout = layout,
        items = items,
        on_punch = on_punch,
        on_rightclick = on_rightclick,
    })
end

-- Old saved visuals are orphaned once the node_visuals entities take over.
core.register_entity(LEGACY_ENTITY, {
    initial_properties = { visual = "sprite", textures = { "blank.png" }, pointable = false },
    on_activate = function(self)
        self.object:remove()
    end,
})

core.register_lbm({
    name = "drawers:restore_visual",
    nodenames = { "group:drawer" },
    run_at_every_load = true,
    action = function(pos)
        local meta = core.get_meta(pos)
        -- create drawer upgrade inventory
        meta:get_inventory():set_size("upgrades", 5)
        -- set the formspec
        meta:set_string("formspec", drawers.drawer_formspec)
    end,
})
