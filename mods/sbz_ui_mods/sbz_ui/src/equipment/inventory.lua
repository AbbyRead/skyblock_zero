-- Equipment inventory: the per-player detached inventory, its callbacks, and the engine events
-- (join, leave, death, respawn, step) that apply and clear the effects of worn gear.
local S = core.get_translator("sbz_ui")
local eq = sbz_ui.equipment

---Per-player session state. `dead` is true between death and respawn, when the worn gear's
---effects are already cleared.
---@type fun(player: PlayerRef|string): { dead: boolean }
local session_of = sbz_ui.player_store.register("equipment.session", function()
    return { dead = false }
end)

---Whether a slot takes the item: it must be equipment and its `can_equip` must agree.
---@param player PlayerRef
---@param listname string
---@param stack ItemStack
---@return boolean
local function slot_accepts(player, listname, stack)
    local def = eq.get_def(stack)
    local i = eq.slot_index(listname)
    if not def or not i then return false end
    if def.can_equip then
        local ok, res = pcall(def.can_equip, player, stack, { list = listname, index = i, kind = def.kind })
        if not ok then
            core.log(
                "error",
                ("[sbz_ui] equipment hook can_equip failed for %s in %s: %s"):format(stack:get_name(), listname, tostring(res))
            )
        end
        return ok and res ~= false
    end
    return true
end

---Switches a utility item on or off (state is kept in the stack's meta).
---@param player PlayerRef
---@param list string
---@return boolean redraw
local function toggle_slot(player, list)
    local inv = eq.get_inv(player)
    local i = eq.slot_index(list)
    if not inv or not i then return false end
    local stack = inv:get_stack(list, 1)
    local def = eq.get_def(stack)
    if not def or def.kind ~= "utility" or def.toggleable == false then return false end

    local info = { list = list, index = i, kind = def.kind, toggled = true }
    if eq.is_disabled(stack) then
        stack:get_meta():set_string(eq.DISABLED_KEY, "")
        inv:set_stack(list, 1, stack)
        eq.call_hook(def, "on_equip", player, stack, info)
    else
        eq.call_hook(def, "on_unequip", player, stack, info)
        stack:get_meta():set_string(eq.DISABLED_KEY, "1")
        inv:set_stack(list, 1, stack)
    end
    eq.save_equipment_metadata(player, inv)
    return true
end

-------------------------------------------------------------------------------
-- Internals shared with equipment/page.lua (not public API)
-------------------------------------------------------------------------------

eq.toggle_slot = toggle_slot

-------------------------------------------------------------------------------
-- Engine callbacks
-------------------------------------------------------------------------------

core.register_on_joinplayer(function(player)
    local player_name = player:get_player_name()
    local equipment_inv = core.create_detached_inventory(eq.inv_name(player), {
        allow_put = function(_, listname, _, stack, user)
            if not slot_accepts(user, listname, stack) then return 0 end
            return 1
        end,
        on_put = function(inv, listname, _, stack, user)
            local i = assert(eq.slot_index(listname))
            local def = eq.get_def(stack)
            if eq.is_disabled(stack) then
                -- equipping always switches the item on
                stack:get_meta():set_string(eq.DISABLED_KEY, "")
                inv:set_stack(listname, 1, stack)
            end
            -- Assign a unique id and size the contents list; contents left by
            -- an earlier equip of the same item are kept.
            eq.reconcile_slot(user, inv, i)
            eq.save_equipment_metadata(user, inv)
            if def then
                eq.call_hook(
                    def,
                    "on_equip",
                    user,
                    inv:get_stack(listname, 1),
                    { list = listname, index = i, kind = def.kind }
                )
            end
            eq.notify_changed(user)
        end,
        allow_take = function(inv, listname, _, stack, user)
            -- Pack contents into the real stack now; the engine moves it after this.
            local worn = inv:get_stack(listname, 1)
            if not eq.pack_contents(user, worn) then
                eq.notify_take_refused(user, S("Cannot take this out: its contents are too large to carry."))
                return 0
            end
            inv:set_stack(listname, 1, worn)
            return stack:get_count()
        end,
        on_take = function(inv, listname, _, stack, user)
            local i = assert(eq.slot_index(listname))
            local def = eq.get_def(stack)
            local id = eq.get_bag_id(stack)
            if id then user:get_inventory():set_size(eq.BAG_PREFIX .. id, 0) end
            -- A swap may have put a new item here without an allow_put check.
            if not inv:get_stack(listname, 1):is_empty() then eq.reconcile_slot(user, inv, i) end
            eq.save_equipment_metadata(user, inv)
            if def and not eq.is_disabled(stack) then
                eq.call_hook(def, "on_unequip", user, stack, { list = listname, index = i, kind = def.kind })
            end
            eq.notify_changed(user, i)
        end,
        allow_move = function(inv, from_list, _, to_list, _, count, user)
            local from_i, to_i = eq.slot_index(from_list), eq.slot_index(to_list)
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
            eq.save_equipment_metadata(user, inv)
            eq.notify_changed(user)
        end,
    }, player_name)

    eq.load_equipment_metadata(player, equipment_inv)
    session_of(player_name).dead = false
    eq.apply_all(player, "on_equip", "joined")
end)

core.register_on_leaveplayer(function(player)
    if not session_of(player).dead then eq.apply_all(player, "on_unequip", "left") end
    core.remove_detached_inventory(eq.inv_name(player))
end)

-- Death: effects are cleared and re-applied on respawn. Worn gear is kept
-- unless config.drop_equipment_on_death is set, which drops it (and the
-- storage contents) where the player died.
core.register_on_dieplayer(function(player)
    local player_name = player:get_player_name()
    local session = session_of(player_name)
    if session.dead or not eq.get_inv(player) then return end
    if sbz_ui.config.drop_equipment_on_death then
        local pos = player:get_pos()
        ---@cast player PlayerRef
        for _, stack in ipairs(sbz_ui.collect_equipment(player)) do
            core.item_drop(stack, player, pos)
        end
    else
        eq.apply_all(player, "on_unequip", "died")
    end
    session.dead = true
end)

core.register_on_respawnplayer(function(player)
    local player_name = player:get_player_name()
    local session = session_of(player_name)
    if not session.dead then return end
    session.dead = false
    eq.apply_all(player, "on_equip", "respawned")
end)

-- Per-step item callbacks, only run when some registered item has `on_step`.
core.register_globalstep(function(dtime)
    if not eq.has_step_hooks then return end
    for _, player in ipairs(core.get_connected_players()) do
        local inv = not session_of(player).dead and eq.get_inv(player)
        if inv then
            eq.each_slot(function(list)
                local stack = inv:get_stack(list, 1)
                local def = eq.get_def(stack)
                if def and def.on_step and not eq.is_disabled(stack) then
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
            and eq.is_bag_list(info.to_list)
            and eq.get_storage_slots(inventory:get_stack(info.from_list, info.from_index))
        then
            return 0
        end
        return info.count
    end
    local listname, stack = info.listname, info.stack
    if not listname or not stack then return 0 end
    if action == "put" and eq.is_bag_list(listname) and eq.get_storage_slots(stack) then return 0 end
    return stack:get_count()
end)
