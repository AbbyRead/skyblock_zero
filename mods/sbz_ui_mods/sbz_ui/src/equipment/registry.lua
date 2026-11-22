-- Equipment registry: which items count as gear, their hooks, and the listeners the page layer
-- registers. See the Equipment section of API.md.

-- The other equipment files add the remaining fields of EquipmentInternals
---@type EquipmentInternals
---@diagnostic disable-next-line: missing-fields
local eq = {
    SLOTS = 4,
    SLOTS_PER_ROW = 8,
    ALL_SLOTS = "all",
    has_step_hooks = false,
}
sbz_ui.equipment = eq

local KINDS = { storage = true, utility = true }

sbz_ui.registered_equipment = {}

function sbz_ui.register_equipment(name, def)
    assert(KINDS[def.kind], "sbz_ui.register_equipment: unknown kind " .. tostring(def.kind))
    assert(def.kind ~= "storage" or def.capacity, "sbz_ui.register_equipment: storage needs `capacity`")
    if def.item then
        local item = table.copy(def.item)
        item.groups = item.groups or {}
        if def.kind == "storage" then item.groups.bagslots = def.capacity end
        core.register_tool(name, item)
    end
    sbz_ui.registered_equipment[name] = def
    if def.on_step then eq.has_step_hooks = true end
end

---Registered definition of an equipment item. Unregistered items in the
---`bagslots` group (defined by other mods) count as storage.
---@param stack ItemStack
---@return EquipmentDef?
function eq.get_def(stack)
    if stack:is_empty() then return nil end
    local def = sbz_ui.registered_equipment[stack:get_name()]
    if def then return def end
    local item = stack:get_definition()
    local slots = item and item.groups and item.groups.bagslots
    if slots then return { kind = "storage", capacity = slots } end
end

---@param stack ItemStack
---@return integer? slots Capacity, or nil if the stack is not a storage item
function eq.get_storage_slots(stack)
    local def = eq.get_def(stack)
    return def and def.kind == "storage" and def.capacity or nil
end

---Runs an item hook; errors are logged so one bad item cannot break the
---slot callbacks (and desync the inventory).
---@param def EquipmentDef?
---@param hook string
---@param player PlayerRef
---@param stack ItemStack
---@param info EquipmentInfo|number
function eq.call_hook(def, hook, player, stack, info)
    local fn = def and def[hook]
    if not fn then return end
    local ok, err = pcall(fn, player, stack, info)
    if not ok then core.log("error", "[sbz_ui] equipment hook " .. hook .. " failed: " .. tostring(err)) end
end

-- Listeners: the logic reports what happened, the page layer decides what to redraw.

---@type EquipmentChangedListener[]
local changed_listeners = {}

---@type fun(player: PlayerRef, text: string)[]
local take_refused_listeners = {}

---Registers a function called after worn gear changed. `emptied_slot` is the slot whose item left,
---`eq.ALL_SLOTS` when every slot was cleared, or nil when items were only added or moved.
---@param listener EquipmentChangedListener
function eq.register_on_changed(listener)
    changed_listeners[#changed_listeners + 1] = listener
end

---@param player PlayerRef
---@param emptied_slot integer|"all"|nil
function eq.notify_changed(player, emptied_slot)
    for _, listener in ipairs(changed_listeners) do
        listener(player, emptied_slot)
    end
end

---Registers a function called when taking a worn item out was refused; `text` is translated.
---@param listener fun(player: PlayerRef, text: string)
function eq.register_on_take_refused(listener)
    take_refused_listeners[#take_refused_listeners + 1] = listener
end

---@param player PlayerRef
---@param text string
function eq.notify_take_refused(player, text)
    for _, listener in ipairs(take_refused_listeners) do
        listener(player, text)
    end
end
