local S = core.get_translator("sbz_ui")

-- Equipment: worn gear in a per-player detached inventory. See the Equipment section of API.md.
local EQUIPMENT_SLOTS = 4
local STORAGE_SLOTS_PER_ROW = 8
local META_KEY = "sbz_ui:equipment"
local DISABLED_KEY = "sbz_ui:disabled" -- stack meta: utility item switched off
local BAG_KEY = "sbz_ui:bag_id" -- stack meta: id of the contents list
local BAG_PREFIX = "sbz_ui_bag_"
local CONTENTS_KEY = "sbz_ui:bag_contents" -- stack meta: packed contents while not worn
local MAX_ITEM_STRING = 65000 -- stack serialization limit, same as sbz_wrench
local KINDS = { storage = true, utility = true }

---@type table<string, EquipmentDef>
sbz_ui.registered_equipment = {}
local has_step_hooks = false

---Players between death and respawn, whose effects are already cleared.
---@type table<string, boolean>
local dead = {}

-------------------------------------------------------------------------------
-- Registry
-------------------------------------------------------------------------------

---Declares an item as equipment. With `def.item` the item is registered as a tool as well; otherwise it must already be registered elsewhere. Storage items get the `bagslots` group so other code can read their capacity.
---@param name string
---@param def EquipmentDef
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
    if def.on_step then has_step_hooks = true end
end

-------------------------------------------------------------------------------
-- Helpers
-------------------------------------------------------------------------------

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

---@param id string
---@return string
local function bag_list(id)
    return BAG_PREFIX .. id
end

---@param listname string
---@return boolean
local function is_bag_list(listname)
    return listname:sub(1, #BAG_PREFIX) == BAG_PREFIX
end

---@param i integer
---@return string
local function storinator_page(i)
    return "storinator" .. i
end

---@param listname string
---@return integer? i Slot number, if `listname` is an equipment slot list
local function slot_index(listname)
    local n = tonumber(listname:match("^equipment(%d+)$"))
    if n and n >= 1 and n <= EQUIPMENT_SLOTS then return n end
end

---Calls `fn(list, i)` for every equipment slot.
---@param fn fun(list: string, i: integer)
local function each_slot(fn)
    for i = 1, EQUIPMENT_SLOTS do
        fn(slot_list(i), i)
    end
end

---@param player PlayerRef
---@return string
local function inv_name(player)
    return player:get_player_name() .. "_equipment"
end

---@param player PlayerRef
---@return InvRef?
local function get_equipment_inv(player)
    return core.get_inventory({ type = "detached", name = inv_name(player) })
end

---@param player PlayerRef
---@param i integer Slot number
---@return ItemStack
local function get_equipment_stack(player, i)
    return get_equipment_inv(player):get_stack(slot_list(i), 1)
end

---Registered definition of an equipment item. Unregistered items in the
---`bagslots` group (defined by other mods) count as storage.
---@param stack ItemStack
---@return EquipmentDef?
local function equipment_def(stack)
    if stack:is_empty() then return nil end
    local def = sbz_ui.registered_equipment[stack:get_name()]
    if def then return def end
    local item = stack:get_definition()
    local slots = item and item.groups and item.groups.bagslots
    if slots then return { kind = "storage", capacity = slots } end
end

---@param stack ItemStack
---@return integer? slots Capacity, or nil if the stack is not a storage item
local function get_storage_slots(stack)
    local def = equipment_def(stack)
    return def and def.kind == "storage" and def.capacity or nil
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
    local id = get_storage_slots(stack) and get_bag_id(stack)
    return id and bag_list(id) or nil
end

---Runs an item hook; errors are logged so one bad item cannot break the
---slot callbacks (and desync the inventory).
---@param def EquipmentDef?
---@param hook string
---@param player PlayerRef
---@param stack ItemStack
---@param info EquipmentInfo|number
local function call_hook(def, hook, player, stack, info)
    local fn = def and def[hook]
    if not fn then return end
    local ok, err = pcall(fn, player, stack, info)
    if not ok then core.log("error", "[sbz_ui] equipment hook " .. hook .. " failed: " .. tostring(err)) end
end

---Whether a slot takes the item: it must be equipment and its `can_equip` must agree.
---@param player PlayerRef
---@param listname string
---@param stack ItemStack
---@return boolean
local function slot_accepts(player, listname, stack)
    local def = equipment_def(stack)
    local i = slot_index(listname)
    if not def or not i then return false end
    if def.can_equip then
        local ok, res = pcall(def.can_equip, player, stack, { list = listname, index = i, kind = def.kind })
        return ok and res ~= false
    end
    return true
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
        local def = equipment_def(stack)
        if def and not is_disabled(stack) then
            call_hook(def, hook, player, stack, { list = list, index = i, kind = def.kind, [flag] = true })
        end
    end)
end

---Give a stack to the player, dropping it at their feet if main is full.
---@param player PlayerRef
---@param stack ItemStack
local function return_to_player(player, stack)
    if stack:is_empty() then return end
    ---@cast player PlayerRef
    local left = player:get_inventory():add_item("main", stack)
    if not left:is_empty() then core.item_drop(left, player, player:get_pos()) end
end

-- Slot storage: persistence, packing, repair

---Gives the storage item in slot `i` an id that no other worn item uses
---(copied or cloned items get a fresh one). Returns true if the stack changed.
---@param equipment_inv InvRef
---@param player_inv InvRef
---@param i integer
---@return boolean changed
local function ensure_bag_id(equipment_inv, player_inv, i)
    local stack = equipment_inv:get_stack(slot_list(i), 1)
    if not get_storage_slots(stack) then return false end
    local id = get_bag_id(stack)
    local taken = {}
    each_slot(function(list, j)
        local other = j ~= i and get_bag_id(equipment_inv:get_stack(list, 1))
        if other then taken[other] = true end
    end)
    if id and not taken[id] then return false end
    repeat
        id = string.format("%08x", math.random(0, 0x7fffffff))
    until not taken[id] and player_inv:get_size(bag_list(id)) == 0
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
    local def = equipment_def(stack)
    if not (id and def and def.kind == "storage") then return true end
    clear_packed(stack)

    local items, used = {}, 0
    for i, item in ipairs(player:get_inventory():get_list(bag_list(id)) or {}) do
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
    local def = equipment_def(stack)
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
    local contents = bag_list(assert(get_bag_id(stack)))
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
        if id then used[bag_list(id)] = true end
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

---Removes every worn item (running `on_unequip` with `removed`) and returns the stacks, each carrying its packed contents. For death handling and for other mods (bones, ...) that need the gear, which is invisible to code scanning the player's own inventory lists.
---@param player PlayerRef
---@return ItemStack[]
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
                if id then player_inv:set_size(bag_list(id), 0) end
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
    local ctx = sbz_ui.get_context(player)
    if ctx.page == "equipment" or ctx.page:find("^storinator%d$") then sbz_ui.set_page(player, "equipment") end
    return out
end

---Redraw the Equipment page if the player is looking at it, so slot buttons
---match their slot contents.
---@param player PlayerRef
local function refresh_equipment_page(player)
    local ctx = sbz_ui.get_context(player)
    if ctx.page == "equipment" then sbz_ui.refresh(player) end
end

---Switches a utility item on or off (state is kept in the stack's meta).
---@param player PlayerRef
---@param list string
---@return boolean redraw
local function toggle_slot(player, list)
    local inv = get_equipment_inv(player)
    local i = slot_index(list)
    if not inv or not i then return false end
    local stack = inv:get_stack(list, 1)
    local def = equipment_def(stack)
    if not def or def.kind ~= "utility" or def.toggleable == false then return false end

    local info = { list = list, index = i, kind = def.kind, toggled = true }
    if is_disabled(stack) then
        stack:get_meta():set_string(DISABLED_KEY, "")
        inv:set_stack(list, 1, stack)
        call_hook(def, "on_equip", player, stack, info)
    else
        call_hook(def, "on_unequip", player, stack, info)
        stack:get_meta():set_string(DISABLED_KEY, "1")
        inv:set_stack(list, 1, stack)
    end
    save_equipment_metadata(player, inv)
    return true
end

-------------------------------------------------------------------------------
-- Internals shared with equipment_page.lua (not public API)
-------------------------------------------------------------------------------

sbz_ui.equipment = {
    SLOTS = EQUIPMENT_SLOTS,
    SLOTS_PER_ROW = STORAGE_SLOTS_PER_ROW,
    BAG_PREFIX = BAG_PREFIX,
    slot_list = slot_list,
    storinator_page = storinator_page,
    inv_name = inv_name,
    get_stack = get_equipment_stack,
    get_def = equipment_def,
    get_storage_slots = get_storage_slots,
    is_disabled = is_disabled,
    slot_bag_list = slot_bag_list,
    toggle_slot = toggle_slot,
}

-------------------------------------------------------------------------------
-- Engine callbacks
-------------------------------------------------------------------------------

core.register_on_joinplayer(function(player)
    local player_name = player:get_player_name()
    local equipment_inv = core.create_detached_inventory(inv_name(player), {
        allow_put = function(_, listname, _, stack, user)
            if not slot_accepts(user, listname, stack) then return 0 end
            return 1
        end,
        on_put = function(inv, listname, _, stack, user)
            local i = assert(slot_index(listname))
            local def = equipment_def(stack)
            if is_disabled(stack) then
                -- equipping always switches the item on
                stack:get_meta():set_string(DISABLED_KEY, "")
                inv:set_stack(listname, 1, stack)
            end
            -- Assign a unique id and size the contents list; contents left by
            -- an earlier equip of the same item are kept.
            reconcile_slot(user, inv, i)
            save_equipment_metadata(user, inv)
            if def then
                call_hook(
                    def,
                    "on_equip",
                    user,
                    inv:get_stack(listname, 1),
                    { list = listname, index = i, kind = def.kind }
                )
            end
            refresh_equipment_page(user)
        end,
        allow_take = function(inv, listname, _, stack, user)
            -- Pack contents into the real stack now; the engine moves it after this.
            local worn = inv:get_stack(listname, 1)
            if not pack_contents(user, worn) then
                sbz_ui.show_error(user, S("Cannot take this out: its contents are too large to carry."))
                sbz_ui.refresh(user)
                return 0
            end
            inv:set_stack(listname, 1, worn)
            return stack:get_count()
        end,
        on_take = function(inv, listname, _, stack, user)
            local i = assert(slot_index(listname))
            local def = equipment_def(stack)
            local id = get_bag_id(stack)
            if id then user:get_inventory():set_size(bag_list(id), 0) end
            -- A swap may have put a new item here without an allow_put check.
            if not inv:get_stack(listname, 1):is_empty() then reconcile_slot(user, inv, i) end
            save_equipment_metadata(user, inv)
            if def and not is_disabled(stack) then
                call_hook(def, "on_unequip", user, stack, { list = listname, index = i, kind = def.kind })
            end
            local ctx = sbz_ui.get_context(user)
            if ctx.page == storinator_page(i) then
                sbz_ui.set_page(user, "equipment")
            else
                refresh_equipment_page(user)
            end
        end,
        allow_move = function(inv, from_list, _, to_list, _, count, user)
            local from_i, to_i = slot_index(from_list), slot_index(to_list)
            if not from_i or not to_i or from_i == to_i then return 0 end

            -- Each slot must accept the item it receives (swaps go both ways).
            if not slot_accepts(user, to_list, inv:get_stack(from_list, 1)) then return 0 end
            local swapped = inv:get_stack(to_list, 1)
            if not swapped:is_empty() and not slot_accepts(user, from_list, swapped) then return 0 end
            return count
        end,
        on_move = function(inv, _, _, _, _, _, user)
            -- Contents are keyed by item id, so they follow their item and
            -- items stay worn: no hooks, no list changes.
            save_equipment_metadata(user, inv)
            refresh_equipment_page(user)
        end,
    }, player_name)

    load_equipment_metadata(player, equipment_inv)
    dead[player_name] = nil
    apply_all(player, "on_equip", "joined")
end)

core.register_on_leaveplayer(function(player)
    if not dead[player:get_player_name()] then apply_all(player, "on_unequip", "left") end
    dead[player:get_player_name()] = nil
    core.remove_detached_inventory(inv_name(player))
end)

-- Death: effects are cleared and re-applied on respawn. Worn gear is kept
-- unless "sbz_ui_drop_equipment_on_death" is set, which drops it (and the
-- storage contents) where the player died.
core.register_on_dieplayer(function(player)
    local player_name = player:get_player_name()
    if dead[player_name] or not get_equipment_inv(player) then return end
    if core.settings:get_bool("sbz_ui_drop_equipment_on_death", false) then
        local pos = player:get_pos()
        ---@cast player PlayerRef
        for _, stack in ipairs(sbz_ui.collect_equipment(player)) do
            core.item_drop(stack, player, pos)
        end
    else
        apply_all(player, "on_unequip", "died")
    end
    dead[player_name] = true
end)

core.register_on_respawnplayer(function(player)
    local player_name = player:get_player_name()
    if not dead[player_name] then return end
    dead[player_name] = nil
    apply_all(player, "on_equip", "respawned")
end)

-- Per-step item callbacks, only run when some registered item has `on_step`.
core.register_globalstep(function(dtime)
    if not has_step_hooks then return end
    for _, player in ipairs(core.get_connected_players()) do
        local inv = not dead[player:get_player_name()] and get_equipment_inv(player)
        if inv then
            each_slot(function(list)
                local stack = inv:get_stack(list, 1)
                local def = equipment_def(stack)
                if def and def.on_step and not is_disabled(stack) then
                    local ok, err = pcall(def.on_step, player, stack, dtime)
                    if not ok then core.log("error", "[sbz_ui] equipment on_step failed: " .. tostring(err)) end
                end
            end)
        end
    end
end)

---@param player PlayerRef
---@param action "move"|"put"|"take"
---@param inventory InvRef
---@param info PlayerInventoryActionInfo
core.register_allow_player_inventory_action(function(player, action, inventory, info)
    if action == "move" then
        -- block moving a storinator into any storinator contents list
        if
            info.to_list
            and info.from_list
            and info.from_index
            and is_bag_list(info.to_list)
            and get_storage_slots(inventory:get_stack(info.from_list, info.from_index))
        then
            return 0
        end
        return info.count
    end
    local listname, stack = info.listname, info.stack
    if not listname or not stack then return 0 end
    if action == "put" and is_bag_list(listname) and get_storage_slots(stack) then return 0 end
    return stack:get_count()
end)

-------------------------------------------------------------------------------
-- Portable Storinators
-------------------------------------------------------------------------------

sbz_ui.register_equipment("sbz_ui:portable_storinator_1row", {
    kind = "storage",
    capacity = STORAGE_SLOTS_PER_ROW * 1,
    item = {
        ui_category = { "wearables", "storage" },
        description = S("Storinator Clutch"),
        inventory_image = "portable_storinator_small.png",
    },
})

sbz_ui.register_equipment("sbz_ui:portable_storinator_2row", {
    kind = "storage",
    capacity = STORAGE_SLOTS_PER_ROW * 2,
    item = {
        ui_category = { "wearables", "storage" },
        description = S("Storinator Backpack"),
        inventory_image = "portable_storinator_medium.png",
    },
})

sbz_ui.register_equipment("sbz_ui:portable_storinator_3row", {
    kind = "storage",
    capacity = STORAGE_SLOTS_PER_ROW * 3,
    item = {
        ui_category = { "wearables", "storage" },
        description = S("Storinator Rucksack"),
        inventory_image = "portable_storinator_large.png",
    },
})

do -- Portable Storinator recipes scope
    local Sr = "sbz_resources:storinator"
    local Rp = "sbz_bio:rope"

    local Storinator_Clutch = "sbz_ui:portable_storinator_1row"
    core.register_craft({
        output = Storinator_Clutch,
        recipe = {
            { Rp },
            { Sr },
        },
    })

    local Storinator_Backpack = "sbz_ui:portable_storinator_2row"
    core.register_craft({
        output = Storinator_Backpack,
        recipe = {
            { Rp, Rp },
            { Sr, Sr },
        },
    })

    local Storinator_Rucksack = "sbz_ui:portable_storinator_3row"
    core.register_craft({
        output = Storinator_Rucksack,
        recipe = {
            { Rp, Sr, Sr },
            { Rp, Sr, Sr },
            { "", Sr, Sr },
        },
    })
end
