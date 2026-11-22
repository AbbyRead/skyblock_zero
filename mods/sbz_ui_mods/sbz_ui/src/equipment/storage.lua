-- Equipment storage: slot access, persistence, packing and repair of worn gear. The hooks that
-- touch the player's screen are the listeners in equipment/registry.lua.
local S = core.get_translator("sbz_ui")
local eq = sbz_ui.equipment

local META_KEY = "sbz_ui:equipment"
local DISABLED_KEY = "sbz_ui:disabled" -- stack meta: utility item switched off
local BAG_KEY = "sbz_ui:bag_id" -- stack meta: id of the contents list
local BAG_PREFIX = "sbz_ui_bag_"
local CONTENTS_KEY = "sbz_ui:bag_contents" -- stack meta: packed contents while not worn
local MAX_ITEM_STRING = 65000 -- stack serialization limit, same as sbz_wrench

-- Slot access

---@param i integer
---@return string
local function slot_list(i)
    return "equipment" .. i
end

---@param stack ItemStack
---@return string? id
local function get_bag_id(stack)
    local id = stack:get_meta():get_string(BAG_KEY)
    if id ~= "" then return id end
end

---@param listname string
---@return boolean
local function is_bag_list(listname)
    return listname:sub(1, #BAG_PREFIX) == BAG_PREFIX
end

---@param listname string
---@return integer? i Slot number, if `listname` is an equipment slot list
local function slot_index(listname)
    local n = tonumber(listname:match("^equipment(%d+)$"))
    if n and n >= 1 and n <= eq.SLOTS then return n end
end

---Calls `fn(list, i)` for every equipment slot.
---@param fn fun(list: string, i: integer)
local function each_slot(fn)
    for i = 1, eq.SLOTS do
        fn(slot_list(i), i)
    end
end

---Name of the player's detached equipment inventory.
---@param player PlayerRef
---@return string
local function inv_name(player)
    return player:get_player_name() .. "_equipment"
end

---@param player PlayerRef
---@return InvRef?
local function get_equipment_inv(player)
    return core.get_inventory { type = "detached", name = inv_name(player) }
end

---@param player PlayerRef
---@param i integer Slot number
---@return ItemStack
local function get_equipment_stack(player, i)
    return get_equipment_inv(player):get_stack(slot_list(i), 1)
end

---@param stack ItemStack
---@return boolean
local function is_disabled(stack)
    return stack:get_meta():get_string(DISABLED_KEY) == "1"
end

---Contents list name of the storage item worn in slot `i`.
---@param player PlayerRef
---@param i integer
---@return string? listname Nil if the slot holds no storage item with an id
local function slot_bag_list(player, i)
    local stack = get_equipment_stack(player, i)
    local id = eq.get_storage_slots(stack) and get_bag_id(stack)
    return id and BAG_PREFIX .. id or nil
end

---Calls an equip/unequip hook for every worn, switched-on item.
---@param player PlayerRef
---@param hook "on_equip"|"on_unequip"
---@param flag string Name of the EquipmentInfo flag to set
local function apply_all(player, hook, flag)
    local inv = get_equipment_inv(player)
    if not inv then return end
    each_slot(function(list, i)
        local stack = inv:get_stack(list, 1)
        local def = eq.get_def(stack)
        if def and not is_disabled(stack) then
            eq.call_hook(def, hook, player, stack, { list = list, index = i, kind = def.kind, [flag] = true })
        end
    end)
end

-- Persistence, packing, repair

---Give a stack to the player, dropping it at their feet if main is full.
---@param player PlayerRef
---@param stack ItemStack
local function return_to_player(player, stack)
    if stack:is_empty() then return end
    ---@cast player PlayerRef
    local left = player:get_inventory():add_item("main", stack)
    if not left:is_empty() then core.item_drop(left, player, player:get_pos()) end
end

---Gives the storage item in slot `i` an id that no other worn item uses
---(copied or cloned items get a fresh one). Returns true if the stack changed.
---@param equipment_inv InvRef
---@param player_inv InvRef
---@param i integer
---@return boolean changed
local function ensure_bag_id(equipment_inv, player_inv, i)
    local stack = equipment_inv:get_stack(slot_list(i), 1)
    if not eq.get_storage_slots(stack) then return false end
    local id = get_bag_id(stack)
    local taken = {}
    each_slot(function(list, j)
        local other = j ~= i and get_bag_id(equipment_inv:get_stack(list, 1))
        if other then taken[other] = true end
    end)
    if id and not taken[id] then return false end
    repeat
        id = string.format("%08x", math.random(0, 0x7fffffff))
    until not taken[id] and player_inv:get_size(BAG_PREFIX .. id) == 0
    stack:get_meta():set_string(BAG_KEY, id)
    equipment_inv:set_stack(slot_list(i), 1, stack)
    return true
end

---Persists the stack in each equipment slot as `{[i] = stack string}`
---(keeping wear and meta), or clears the key when all slots are empty.
---@param player PlayerRef
---@param equipment_inv InvRef The player's "<name>_equipment" detached inventory
local function save_equipment_metadata(player, equipment_inv)
    local items = {}
    each_slot(function(list, i)
        local stack = equipment_inv:get_stack(list, 1)
        if not stack:is_empty() then items[i] = stack:to_string() end
    end)
    player:get_meta():set_string(META_KEY, next(items) and core.serialize(items) or "")
end

---Removes packed contents (and the label that goes with them) from a stack.
---@param stack ItemStack
local function clear_packed(stack)
    local meta = stack:get_meta()
    meta:set_string(CONTENTS_KEY, "")
    meta:set_string("description", "")
end

---Reads packed contents from a stack.
---@param stack ItemStack
---@return string[]? items Item strings by slot ("" = empty)
local function read_packed(stack)
    local data = stack:get_meta():get_string(CONTENTS_KEY)
    if data == "" then return nil end
    local ok, items = pcall(function()
        local compressed = core.decode_base64(data)
        return compressed and core.deserialize(core.decompress(compressed, "deflate")) --[[@as string[]?]]
    end)
    if ok and type(items) == "table" then return items end
end

---Packs the contents of a worn storage item into its stack meta so they
---travel with the item. Leaves the contents list alone.
---@param player PlayerRef
---@param stack ItemStack Modified in place
---@return boolean ok False if the packed stack would be too large
local function pack_contents(player, stack)
    local id = get_bag_id(stack)
    local def = eq.get_def(stack)
    if not (id and def and def.kind == "storage") then return true end
    clear_packed(stack)

    local items, used = {}, 0
    for i, item in ipairs(player:get_inventory():get_list(BAG_PREFIX .. id) or {}) do
        items[i] = item:is_empty() and "" or item:to_string()
        if not item:is_empty() then used = used + 1 end
    end
    if used == 0 then return true end

    local meta = stack:get_meta()
    meta:set_string(CONTENTS_KEY, core.encode_base64(core.compress(core.serialize(items), "deflate")))
    local base = stack:get_definition().short_description or stack:get_definition().description
    meta:set_string("description", S("@1 with items", base or ""))
    if #stack:to_string() > MAX_ITEM_STRING then
        clear_packed(stack)
        return false
    end
    return true
end

---Repairs equipment slot `i` so its contents list matches the stored item:
---  * invalid item (unregistered): the item goes back to the player
---  * storage item without a unique id: gets one
---  * item arrived with packed contents (and has no live list): unpack them
---  * contents list size differs from the item's capacity: resize, returning
---    any overflow
---@param player PlayerRef
---@param equipment_inv InvRef
---@param i integer Slot number
---@return boolean changed True if the slot's stack was removed or modified
local function reconcile_slot(player, equipment_inv, i)
    local list = slot_list(i)
    local stack = equipment_inv:get_stack(list, 1)
    local def = eq.get_def(stack)
    local player_inv = player:get_inventory()
    local changed

    if not def and not stack:is_empty() then
        return_to_player(player, stack)
        equipment_inv:set_stack(list, 1, "")
        return true
    end
    if not def or def.kind ~= "storage" then return false end

    changed = ensure_bag_id(equipment_inv, player_inv, i)
    stack = equipment_inv:get_stack(list, 1)
    local contents = BAG_PREFIX .. assert(get_bag_id(stack))
    local slots = assert(def.capacity)

    local packed = read_packed(stack)
    if packed or stack:get_meta():get_string(CONTENTS_KEY) ~= "" then
        -- A live list wins: packed data on a worn item is a stale snapshot.
        if player_inv:get_size(contents) == 0 then
            player_inv:set_size(contents, slots)
            for si, str in pairs(packed or {}) do
                if si <= slots then
                    player_inv:set_stack(contents, si, str)
                else
                    return_to_player(player, ItemStack(str))
                end
            end
        end
        clear_packed(stack)
        equipment_inv:set_stack(list, 1, stack)
        changed = true
    end

    local size = player_inv:get_size(contents)
    if size ~= slots then
        if size ~= 0 then
            core.log(
                "warning",
                "[sbz_ui] repairing equipment slot "
                    .. i
                    .. " of "
                    .. player:get_player_name()
                    .. " (list size "
                    .. size
                    .. ", capacity "
                    .. slots
                    .. ")"
            )
        end
        for si = slots + 1, size do
            return_to_player(player, player_inv:get_stack(contents, si))
        end
        player_inv:set_size(contents, slots)
    end
    return changed
end

---Returns the contents of every bag list no worn item refers to, and removes
---those lists (left behind by crashes or removed items).
---@param player PlayerRef
---@param equipment_inv InvRef
local function sweep_orphan_bags(player, equipment_inv)
    local player_inv = player:get_inventory()
    local used = {}
    each_slot(function(list)
        local id = get_bag_id(equipment_inv:get_stack(list, 1))
        if id then used[BAG_PREFIX .. id] = true end
    end)
    for name, items in pairs(player_inv:get_lists()) do
        if is_bag_list(name) and not used[name] then
            core.log("warning", "[sbz_ui] returning orphaned storage " .. name .. " of " .. player:get_player_name())
            for _, item in ipairs(items) do
                return_to_player(player, item)
            end
            player_inv:set_size(name, 0)
        end
    end
end

---Restores equipment items into `equipment_inv` from saved metadata, then
---repairs any slot whose contents list disagrees with its item and returns
---orphaned contents.
---@param player PlayerRef
---@param equipment_inv InvRef The player's "<name>_equipment" detached inventory
local function load_equipment_metadata(player, equipment_inv)
    local raw = player:get_meta():get(META_KEY)
    -- Saved by save_equipment_metadata: slot number -> item string, empty slots absent
    local items = raw and core.deserialize(raw) --[[@as table<integer, string>?]] or {}
    each_slot(function(list, i)
        equipment_inv:set_size(list, 1)
        equipment_inv:set_stack(list, 1, items[i] or "")
    end)

    local dirty = false
    each_slot(function(_, i)
        if reconcile_slot(player, equipment_inv, i) then dirty = true end
    end)
    sweep_orphan_bags(player, equipment_inv)
    if dirty then save_equipment_metadata(player, equipment_inv) end
end

function sbz_ui.collect_equipment(player)
    local inv = get_equipment_inv(player)
    local player_inv = player:get_inventory()
    local out = {}
    if not inv then return out end
    apply_all(player, "on_unequip", "removed")
    each_slot(function(list, i)
        local stack = inv:get_stack(list, 1)
        if not stack:is_empty() then
            -- contents travel inside the item; too large to pack -> loose items below
            if pack_contents(player, stack) then
                local id = get_bag_id(stack)
                if id then player_inv:set_size(BAG_PREFIX .. id, 0) end
            end
            out[#out + 1] = stack
        end
        inv:set_stack(list, 1, "")
    end)
    for name, items in pairs(player_inv:get_lists()) do
        if is_bag_list(name) then
            for _, item in ipairs(items) do
                if not item:is_empty() then out[#out + 1] = item end
            end
            player_inv:set_size(name, 0)
        end
    end
    save_equipment_metadata(player, inv)
    eq.notify_changed(player, eq.ALL_SLOTS)
    return out
end

-------------------------------------------------------------------------------
-- Internals shared with the other equipment files (not public API)
-------------------------------------------------------------------------------

eq.DISABLED_KEY = DISABLED_KEY
eq.BAG_PREFIX = BAG_PREFIX
eq.slot_list = slot_list
eq.slot_index = slot_index
eq.each_slot = each_slot
eq.inv_name = inv_name
eq.get_inv = get_equipment_inv
eq.get_stack = get_equipment_stack
eq.is_disabled = is_disabled
eq.is_bag_list = is_bag_list
eq.get_bag_id = get_bag_id
eq.slot_bag_list = slot_bag_list
eq.apply_all = apply_all
eq.save_equipment_metadata = save_equipment_metadata
eq.load_equipment_metadata = load_equipment_metadata
eq.reconcile_slot = reconcile_slot
eq.pack_contents = pack_contents
