local S = core.get_translator("sbz_resources")

local active_wormholes = {}
local wormhole_open = {}
local last_wormhole_formspec = {}
local captured_formspec = {}
local captured_formname = {}
-- Players whose wormhole was opened from the inventory button (they get the "X" button)
local from_inventory = {}

---Close the wormhole window and show the sbz_ui inventory again
local function return_to_inventory(player)
    if sbz_ui and sbz_ui.form and sbz_ui.get_context then
        sbz_ui.form:show(player, sbz_ui.get_context(player))
    else
        core.close_formspec(player:get_player_name(), "sbz_resources:wormhole_ui")
    end
end

local function close_wormhole(player_name)
    wormhole_open[player_name] = nil
    captured_formspec[player_name] = nil
    captured_formname[player_name] = nil
    last_wormhole_formspec[player_name] = nil
    from_inventory[player_name] = nil
    local pos = active_wormholes[player_name]
    if pos then
        core.forceload_free_block(pos, true)
        active_wormholes[player_name] = nil
    end
end

local function get_wormhole_inv(player_name, target_pos)
    local inv_name = "wormhole_" .. player_name
    local old_pos = active_wormholes[player_name]

    if old_pos then core.forceload_free_block(old_pos, true) end

    core.forceload_block(target_pos, true)
    active_wormholes[player_name] = vector.new(target_pos)

    local inv = core.get_inventory({ type = "detached", name = inv_name })

    local function get_real_inv()
        local pos = active_wormholes[player_name]
        if not pos then return nil end
        return core.get_meta(pos):get_inventory()
    end

    local function force_resync_from_node(detached_inv, ...)
        local real_inv = get_real_inv()
        if not real_inv then return end

        local lists = { ... }
        for _, listname in ipairs(lists) do
            local size = real_inv:get_size(listname)
            detached_inv:set_size(listname, size)
            detached_inv:set_list(listname, real_inv:get_list(listname))
        end
    end

    local function force_resync_all_from_node(detached_inv)
        local real_inv = get_real_inv()
        if not real_inv then return end

        for listname in pairs(real_inv:get_lists()) do
            force_resync_from_node(detached_inv, listname)
        end
    end

    local function sync_to_node(detached_inv, ...)
        local real_inv = get_real_inv()
        if not real_inv then return end

        local lists = { ... }
        for _, listname in ipairs(lists) do
            local detached_list = detached_inv:get_list(listname)
            if detached_list and real_inv:get_size(listname) == #detached_list then
                real_inv:set_list(listname, detached_list)
            end
        end

        local pos = active_wormholes[player_name]
        if pos then
            -- NEEDED: Flags meta as dirty, forcing engine to save, stops dupe
            core.get_meta(pos):set_int("wormhole:last_sync", os.time())
        end
    end

    local function call_node_inventory_callback(callback_name, ...)
        local pos = active_wormholes[player_name]
        if not pos then return end

        local node = core.get_node_or_nil(pos)
        local def = node and core.registered_nodes[node.name]
        local callback = def and def[callback_name]
        if callback then callback(pos, ...) end
    end

    local function node_allow(callback_name, count, ...)
        if count <= 0 then return 0 end

        local pos = active_wormholes[player_name]
        if not pos then return 0 end

        local node = core.get_node_or_nil(pos)
        local def = node and core.registered_nodes[node.name]
        local callback = def and def[callback_name]
        if not callback then return count end

        local allowed = callback(pos, ...)
        if allowed == nil then return 0 end
        if allowed < 0 then return count end -- -1 means "allow, don't modify count"
        return math.min(count, allowed)
    end

    if not inv then
        inv = core.create_detached_inventory(inv_name, {
            allow_put = function(detached_inv, listname, index, stack, player)
                local real_inv = get_real_inv()
                if not real_inv or real_inv:get_size(listname) == 0 then
                    force_resync_from_node(detached_inv, listname)
                    return 0
                end

                force_resync_from_node(detached_inv, listname)

                local count = 0
                local remote_stack = real_inv:get_stack(listname, index)
                if remote_stack:is_empty() then
                    count = stack:get_count()
                elseif remote_stack:get_name() == stack:get_name() then
                    local free_space = remote_stack:get_stack_max() - remote_stack:get_count()
                    count = math.min(stack:get_count(), free_space)
                end

                return node_allow("allow_metadata_inventory_put", count, listname, index, stack, player)
            end,

            allow_take = function(detached_inv, listname, index, stack, player)
                local real_inv = get_real_inv()
                if not real_inv then return 0 end

                force_resync_from_node(detached_inv, listname)

                local remote_stack = real_inv:get_stack(listname, index)
                if remote_stack:get_name() ~= stack:get_name() then return 0 end

                local count = math.min(stack:get_count(), remote_stack:get_count())
                return node_allow("allow_metadata_inventory_take", count, listname, index, stack, player)
            end,

            allow_move = function(detached_inv, from_list, from_index, to_list, to_index, count, player)
                local real_inv = get_real_inv()
                if not real_inv then return 0 end

                force_resync_from_node(detached_inv, from_list, to_list)

                local remote_from_stack = real_inv:get_stack(from_list, from_index)
                local detached_from_stack = detached_inv:get_stack(from_list, from_index)

                if remote_from_stack:get_name() ~= detached_from_stack:get_name() then return 0 end

                count = math.min(count, remote_from_stack:get_count())
                return node_allow("allow_metadata_inventory_move", count,
                    from_list, from_index, to_list, to_index, count, player)
            end,

            on_put = function(detached_inv, listname, index, stack, player)
                sync_to_node(detached_inv, listname)
                call_node_inventory_callback("on_metadata_inventory_put", listname, index, stack, player)
                force_resync_all_from_node(detached_inv)
            end,

            on_take = function(detached_inv, listname, index, stack, player)
                sync_to_node(detached_inv, listname)
                call_node_inventory_callback("on_metadata_inventory_take", listname, index, stack, player)
                force_resync_all_from_node(detached_inv)
            end,

            on_move = function(detached_inv, from_list, from_index, to_list, to_index, count, player)
                sync_to_node(detached_inv, from_list, to_list)
                call_node_inventory_callback("on_metadata_inventory_move", from_list, from_index, to_list, to_index, count, player)
                force_resync_all_from_node(detached_inv)
            end,
        }, player_name)
    end

    local real_inv = get_real_inv()
    if real_inv then
        for listname, _ in pairs(real_inv:get_lists()) do
            force_resync_from_node(inv, listname)
        end
    end

    return inv_name
end

---Adds a square "X" button in the top-right corner of a formspec. Formspecs without a
---`size[]` element are returned unchanged (ESC still closes them).
---The button grows with the form width so it isn't tiny in wide windows. Legacy formspecs
---(no formspec_version >= 2) use different horizontal and vertical scaling, so the button is
---switched to real coordinates and placed from the legacy width to keep it square.

local function inject_close_button(formspec)
    local width = tonumber(formspec:match("%f[%w]size%[%s*([%d%.]+)%s*,"))
    if not width then return formspec end

    local version = tonumber(formspec:match("formspec_version%[%s*(%d+)%s*%]")) or 1
    local size = 0.5

    return formspec
        .. "style[wormhole_inv_close;padding=0]"
        .. string.format("button[%.2f,%.2f;%.2f,%.2f;wormhole_inv_close;X]",
            width - size, 0, size, size)
end

local function show_wormhole_formspec(player_name)
    local target_pos = active_wormholes[player_name]
    if not target_pos or not wormhole_open[player_name] then return end

    local meta = core.get_meta(target_pos)
    local formspec = meta:get_string("formspec")
    if captured_formspec[player_name] then formspec = captured_formspec[player_name] end
    if formspec == "" then return end

    local detached_name = "wormhole_" .. player_name
    local loc = "detached:" .. detached_name

    formspec = formspec:gsub("list%[context;", "list[" .. loc .. ";")
    formspec = formspec:gsub("listring%[context;", "listring[" .. loc .. ";")
    -- Technic (and others) use current_name instead of context
    formspec = formspec:gsub("list%[current_name;", "list[" .. loc .. ";")
    formspec = formspec:gsub("listring%[current_name;", "listring[" .. loc .. ";")
    formspec = formspec:gsub("list%[nodemeta:[%d%.,%-]+;", "list[" .. loc .. ";")
    formspec = formspec:gsub("listring%[nodemeta:[%d%.,%-]+;", "listring[" .. loc .. ";")

    formspec = formspec:gsub("%${(.-)}", function(key)
        return core.formspec_escape(meta:get_string(key))
    end)

    if from_inventory[player_name] then
        formspec = inject_close_button(formspec)
    end

    if formspec == last_wormhole_formspec[player_name] then return end

    last_wormhole_formspec[player_name] = formspec
    core.show_formspec(player_name, "sbz_resources:wormhole_ui", formspec)
end

local function resync_detached(player_name)
    local pos = active_wormholes[player_name]
    if not pos then return end

    local detached = core.get_inventory({ type = "detached", name = "wormhole_" .. player_name })
    if not detached then return end

    local real_inv = core.get_meta(pos):get_inventory()
    for listname, list in pairs(real_inv:get_lists()) do
        detached:set_size(listname, real_inv:get_size(listname))
        detached:set_list(listname, list)
    end
end


core.register_on_player_receive_fields(function(player, formname, fields)
    if formname == "sbz_resources:wormhole_ui" then
        local player_name = player:get_player_name()
        local target_pos = active_wormholes[player_name]

        -- The injected "X": close the wormhole and go back to the inventory
        if fields.wormhole_inv_close then
            close_wormhole(player_name)
            return_to_inventory(player)
            return
        end

        if target_pos then
            local node = core.get_node_or_nil(target_pos)
            local def = node and core.registered_nodes[node.name]
            -- Pass fields back to whichever mod originally showed this formspec
            if captured_formname[player_name] then
                for _, cb in ipairs(core.registered_on_player_receive_fields) do
                    if cb(player, captured_formname[player_name], fields) then break end
                end
            end
            if def and def.on_receive_fields then
                def.on_receive_fields(target_pos, formname, fields, player)
            end
            resync_detached(player_name)
        end

        if fields.quit then
            close_wormhole(player_name)
            return
        end

        last_wormhole_formspec[player_name] = nil
        show_wormhole_formspec(player_name)
    end
end)

-- While a player has a wormhole open, route any formspec shown to them
-- through the wormhole so its inventory lists point at the detached inventory.
local orig_show_formspec = core.show_formspec
core.show_formspec = function(player_name, formname, formspec)
    if wormhole_open[player_name]
            and formname ~= "sbz_resources:wormhole_ui"
            and formname ~= "sbz_resources:wormhole_settings" then
        captured_formspec[player_name] = formspec
        captured_formname[player_name] = formname
        last_wormhole_formspec[player_name] = nil
        show_wormhole_formspec(player_name)
        return
    end
    return orig_show_formspec(player_name, formname, formspec)
end

local refresh_timer = 0
core.register_globalstep(function(dtime)
    refresh_timer = refresh_timer + dtime
    if refresh_timer < 0.5 then return end
    refresh_timer = refresh_timer - 0.5

    for player_name in pairs(wormhole_open) do
        resync_detached(player_name)
        show_wormhole_formspec(player_name)
    end
end)

core.register_on_leaveplayer(function(player)
    close_wormhole(player:get_player_name())
end)

-- Rebuilds the item description from its custom name, link and lock state
local function update_description(item_meta)
    local name = item_meta:get_string("custom_name")
    if name == "" then name = S("Wormhole") end

    local desc = name
    local target = item_meta:get_string("target_pos")
    if target ~= "" then
        local tpos = core.deserialize(target)
        if tpos then
            desc = desc .. " (" .. S("Linked to ") .. core.pos_to_string(tpos) .. ")"
        end
    end
    if item_meta:get_string("locked") == "true" then
        desc = desc .. " [" .. S("Locked") .. "]"
    end
    item_meta:set_string("description", desc)
end

local settings_slot = {}
local pending_lock = {}
local pending_punch = {}

local function show_settings_formspec(player)
    local player_name = player:get_player_name()
    local item_meta = player:get_wielded_item():get_meta()
    local esc = core.formspec_escape

    settings_slot[player_name] = player:get_wield_index()
    pending_lock[player_name] = item_meta:get_string("locked") == "true"
    pending_punch[player_name] = item_meta:get_string("use_punch") == "true"

    local formspec = table.concat({
        "formspec_version[4]",
        "size[7,5.2]",
        "label[0.5,0.6;", esc(S("Wormhole Settings")), "]",
        "field[0.5,1.4;6,0.8;name;", esc(S("Name")), ";",
            esc(item_meta:get_string("custom_name")), "]",
        "checkbox[0.5,2.8;locked;", esc(S("Lock link (left click can't change it)")), ";",
            tostring(item_meta:get_string("locked") == "true"), "]",
        "checkbox[0.5,3.5;punch;", esc(S("Right click punches the linked node (instead of right-clicking it)")), ";",
            tostring(item_meta:get_string("use_punch") == "true"), "]",
        "button_exit[4,4.1;2.5,0.8;save;", esc(S("Save")), "]",
    })
    core.show_formspec(player_name, "sbz_resources:wormhole_settings", formspec)
end

core.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= "sbz_resources:wormhole_settings" then return end

    local player_name = player:get_player_name()
    local index = settings_slot[player_name]

    -- Checkbox values are only sent when toggled, so remember the latest state
    if fields.locked ~= nil and index then
        pending_lock[player_name] = (fields.locked == "true")
    end

    if fields.punch ~= nil and index then
        pending_punch[player_name] = (fields.punch == "true")
    end

    local saving = (fields.save or fields.key_enter_field) and index

    if fields.quit then
        settings_slot[player_name] = nil
    end

    if not saving then
        if fields.quit then
            pending_lock[player_name] = nil
            pending_punch[player_name] = nil
        end
        return
    end

    local inv = player:get_inventory()
    local stack = inv:get_stack("main", index)
    if stack:get_name() ~= "sbz_resources:wormhole" then
        core.chat_send_player(player_name, S("Wormhole not found in that slot!"))
        return
    end

    local item_meta = stack:get_meta()

    if fields.name then
        local name = fields.name:gsub("^%s+", ""):gsub("%s+$", "")
        item_meta:set_string("custom_name", name:sub(1, 64))
    end
    item_meta:set_string("locked", pending_lock[player_name] and "true" or "")
    pending_lock[player_name] = nil
    item_meta:set_string("use_punch", pending_punch[player_name] and "true" or "")
    pending_punch[player_name] = nil

    update_description(item_meta)
    inv:set_stack("main", index, stack)
end)

core.register_on_leaveplayer(function(player)
    settings_slot[player:get_player_name()] = nil
    pending_lock[player:get_player_name()] = nil
    pending_punch[player:get_player_name()] = nil
end)

---Activates a wormhole stack for a player: rightclicks the linked node and, if that
---produced a formspec, opens it through the wormhole. Returns the itemstack.
local function activate_wormhole(itemstack, user, pointed_thing)
    local pos_str = itemstack:get_meta():get_string("target_pos")
    if pos_str == "" then
        core.chat_send_player(user:get_player_name(), S("Not linked!"))
        return itemstack
    end

    local target_pos = core.deserialize(pos_str) --[[@as vector]]
    local node = sbz_api.get_or_load_node(target_pos)

    local def = core.registered_nodes[node.name]
    local player_name = user:get_player_name()

    if def and def.on_rightclick then
        local fake_pointed = { type = "node", under = target_pos, above = target_pos }
        -- Some nodes (e.g. homedecor) open their UI with show_formspec inside
        -- on_rightclick instead of storing it in meta. Capture that formspec
        -- so it can be redirected through the wormhole's detached inventory.
        captured_formspec[player_name] = nil
        captured_formname[player_name] = nil
        local orig_show = core.show_formspec
        core.show_formspec = function(pname, fname, fs)
            if pname == player_name and not captured_formspec[player_name] then
                captured_formspec[player_name] = fs
                captured_formname[player_name] = fname
                return
            end
            return orig_show(pname, fname, fs)
        end
        local ok, err = pcall(def.on_rightclick, target_pos, node, user, itemstack, fake_pointed)
        core.show_formspec = orig_show
        if not ok then
            core.log("error", "[wormholes] on_rightclick failed: " .. tostring(err))
        end
    end

    local meta = core.get_meta(target_pos)
    local formspec = meta:get_string("formspec")

    if formspec == "" then formspec = captured_formspec[player_name] or "" end

    if formspec ~= "" then
        get_wormhole_inv(player_name, target_pos)
        wormhole_open[player_name] = true
        last_wormhole_formspec[player_name] = nil
        show_wormhole_formspec(player_name)
    end

    return itemstack
end

---Links a wormhole stack to the pointed node (the left click action)
local function link_wormhole(itemstack, user, pointed_thing)
    if pointed_thing.type ~= "node" then return end

    -- Locked wormholes can't be relinked
    if itemstack:get_meta():get_string("locked") == "true" then
        core.chat_send_player(user:get_player_name(),
            S("This wormhole is locked! Sneak + left click to unlock."))
        return itemstack
    end

    local pos = pointed_thing.under
    local meta = core.get_meta(pos)
    local inv = meta:get_inventory()
    local player_name = user:get_player_name()

    if core.is_protected(pos, player_name) then
        core.record_protection_violation(pos, player_name)
        core.chat_send_player(player_name, S("You cannot link to a protected area!"))
        return itemstack
    end

    local item_meta = itemstack:get_meta()
    item_meta:set_string("target_pos", core.serialize(pos))
    update_description(item_meta)

    core.chat_send_player(player_name, S("Wormhole linked to ") .. core.pos_to_string(pos))
    return itemstack
end

---Does the linked node's left click (punch) action for a player. Returns the itemstack.
local function punch_linked_node(itemstack, user)
    local pos_str = itemstack:get_meta():get_string("target_pos")
    if pos_str == "" then
        core.chat_send_player(user:get_player_name(), S("Not linked!"))
        return itemstack
    end

    local target_pos = core.deserialize(pos_str) --[[@as vector]]
    local node = sbz_api.get_or_load_node(target_pos)
    local def = core.registered_nodes[node.name]
    local fake_pointed = { type = "node", under = target_pos, above = target_pos }

    local ok, err
    if core.punch_node then
        ok, err = pcall(core.punch_node, target_pos, user)
    elseif def and def.on_punch then
        ok, err = pcall(def.on_punch, target_pos, node, user, fake_pointed)
    else
        ok = true
    end
    if not ok then
        core.log("error", "[wormholes] punch failed: " .. tostring(err))
    end
    return itemstack
end

core.register_tool("sbz_resources:wormhole", {
    description = S("Wormhole"),
    info_extra = S("Left Click: Link, Shift + Left Click: Rename & Lock, Right Click: Rightclick linked node (or punch it, if set in settings)"),
    inventory_image = "wormhole.png",
    stack_max = 1,

    on_use = function(itemstack, user, pointed_thing)
        -- Sneak + left click: open rename/lock settings
        if user:get_player_control().sneak then
            show_settings_formspec(user)
            return itemstack
        end

        return link_wormhole(itemstack, user, pointed_thing)
    end,

    on_secondary_use = function(itemstack, user, pointed_thing)
        -- "Punch" setting: right click does the linked node's left click (on_punch)
        -- action instead of its right click action
        if itemstack:get_meta():get_string("use_punch") == "true" then
            return punch_linked_node(itemstack, user)
        end
        return activate_wormhole(itemstack, user, pointed_thing)
    end,

    on_place = function(itemstack, user, pointed_thing)
        return core.registered_tools["sbz_resources:wormhole"].on_secondary_use(itemstack, user, pointed_thing)
    end,
})


-- onto the recipe
core.register_craftitem("sbz_resources:unrefined_firmament", {
    description = S("Unrefined Firmament"),
    inventory_image = "unrefined_firmament.png",
    stack_max = 256,
})

sbz_api.recipe.register_craft({
    output = "sbz_resources:unrefined_firmament",
    type = "centrifuging",
    chance = 1,
    items = {
        "sbz_resources:dust",
    },
})

core.register_craftitem("sbz_resources:gravitational_lens", {
    description = S("Gravitational Lens"),
    inventory_image = "gravitational_lens.png",
    stack_max = 1,
})

do -- Gravitational Lens recipe scope
    local Gravitational_Lens = "sbz_resources:gravitational_lens"
    local EG = "sbz_resources:emittrium_glass"
    local GA = "sbz_asteroids:gravitational_attractor"
    local GR = "sbz_asteroids:gravitational_repulsor"
    core.register_craft({
        output = Gravitational_Lens,
        recipe = {
            { EG, EG, EG },
            { GA, EG, GR },
            { EG, EG, EG },
        },
    })
end

core.register_craftitem("sbz_resources:refined_firmament", {
    description = S("Refined Firmament"),
    inventory_image = "refined_firmament.png",
    stack_max = 256,
})

sbz_api.recipe.register_craft({
    output = "sbz_resources:refined_firmament",
    type = "blast_furnace",
    items = {
        "sbz_resources:unrefined_firmament",
        "sbz_resources:gravitational_lens",
        "",
    },
})

sbz_api.recipe.register_craft({
    output = "sbz_resources:wormhole",
    type = "blast_furnace",
    items = {
        "sbz_resources:refined_firmament 24",
        "sbz_instatube:instantinium 24",
        "sbz_resources:phlogiston_blob 24",
    },
})


--------------------------------------------------------------------------------
-- Inventory wormholes (sbz_ui)
--
-- Every wormhole in the player's main inventory or in a worn (equipped) bag gets a tab
-- button that activates it (the tooltip is just its name), unless its button was
-- disabled in the editor. One extra "Wormhole Settings" tab button opens
-- a page listing all wormholes carried. Clicking a row opens that wormhole's
-- editor: rename, lock, change the linked coordinates, and, by clicking any item or
-- node in the item browser on the side, use that item's texture as the button icon.
--
-- The icon texture is kept in the wormhole's metadata ("button_texture").
-- Needs sbz_ui with `register_button_provider`. Registered once all mods have loaded,
-- so it works whatever the load order is.
--------------------------------------------------------------------------------

core.register_on_mods_loaded(function()
    if not (sbz_ui and sbz_ui.register_button_provider and sbz_ui.register_page and rawget(_G, "flow")) then
        return
    end

    local gui = flow.widgets
    local WORMHOLE = "sbz_resources:wormhole"
    local DEFAULT_TEXTURE = "wormhole.png"
    local SETTINGS_ICON = "wormhole.png^[colorize:#4488ff:90"
    local TEXTURE_META = "button_texture"
    local MAX_TEXTURE_LENGTH = 400
    local COORD_LIMIT = 31000
    local PAGE = "wormhole_settings"
    local HIDE_META = "hide_button"

    local function wormhole_name(stack)
        local name = stack:get_meta():get_string("custom_name")
        return name ~= "" and name or S("Wormhole")
    end

    local function target_of(stack)
        local raw = stack:get_meta():get_string("target_pos")
        if raw == "" then return nil end
        local pos = core.deserialize(raw)
        return type(pos) == "table" and pos.x and pos.y and pos.z and pos or nil
    end

    local function punches_on_right_click(stack)
        return stack:get_meta():get_string("use_punch") == "true"
    end

    local function is_locked(stack)
        return stack:get_meta():get_string("locked") == "true"
    end

    ---Whether the wormhole's inventory tab button is switched off
    local function is_button_hidden(stack)
        return stack:get_meta():get_string(HIDE_META) == "true"
    end

    local function button_texture(stack)
        local texture = stack and stack:get_meta():get_string(TEXTURE_META) or ""
        return texture ~= "" and texture or DEFAULT_TEXTURE
    end

    ---Contents lists of the storage items worn in the equipment slots, as { list, key }
    local function worn_bag_lists(player)
        local result = {}
        local eq = sbz_ui.equipment
        if not (eq and eq.SLOTS and eq.slot_bag_list and eq.get_inv) or not eq.get_inv(player) then
            return result
        end
        for i = 1, eq.SLOTS do
            local list = eq.slot_bag_list(player, i)
            if list then
                result[#result + 1] = { list = list, key = "bag" .. i }
            end
        end
        return result
    end

    ---All wormholes in the main inventory and in worn bags, as
    ---{ list, slot, key, stack } (main inventory first, then bags by equipment slot)
    local function list_wormholes(player)
        local inv = player:get_inventory()
        local result = {}

        local function scan(list, key)
            for slot, stack in ipairs(inv:get_list(list) or {}) do
                if stack:get_name() == WORMHOLE then
                    result[#result + 1] = {
                        list = list,
                        slot = slot,
                        key = key .. "_" .. slot,
                        stack = stack,
                    }
                end
            end
        end

        scan("main", "main")
        for _, bag in ipairs(worn_bag_lists(player)) do
            scan(bag.list, bag.key)
        end
        return result
    end

    -- `list` and `slot` locate the wormhole being edited (nil: show the list)
    local state_of = sbz_ui.player_store.register("wormhole.settings", function()
        return {}
    end)

    ---The wormhole being edited, or nil (clearing the selection) when it moved or was dropped
    local function selected_wormhole(player)
        local state = state_of(player)
        if state.slot and state.list then
            local stack = player:get_inventory():get_stack(state.list, state.slot)
            if stack:get_name() == WORMHOLE then return state.list, state.slot, stack end
            state.slot = nil
            state.list = nil
        end
    end

    local FORM_FIELDS = { "wormhole_name", "wormhole_x", "wormhole_y", "wormhole_z" }

    local function clear_form(ctx)
        for _, key in ipairs(FORM_FIELDS) do ctx.form[key] = nil end
        ctx.form.wormhole_locked = nil
        ctx.form.wormhole_punch = nil
        ctx.form.wormhole_hide = nil
    end

    ---Apply `change(item_meta, stack)` to the selected wormhole and store it.
    ---`change` may return an error string, in which case nothing is stored.
    local function edit_selected(player, change)
        local state = state_of(player)
        local list, index, stack = selected_wormhole(player)
        if not stack then
            state.status = S("That wormhole is no longer in your inventory.")
            return false
        end

        local item_meta = stack:get_meta()
        local err = change(item_meta, stack)
        if err then
            state.status = err
            return false
        end

        update_description(item_meta)
        player:get_inventory():set_stack(list, index, stack)
        return true
    end

    ---Texture string for an item or node, used as the tab button icon
    local function item_texture(name)
        local def = core.registered_items[name]
        if not def then return nil end

        local function plain(value)
            if type(value) == "table" then value = value.name end
            return type(value) == "string" and value ~= "" and value or nil
        end

        local image = plain(def.inventory_image) or plain(def.wield_image)
        if image then return image end

        local tiles = def.tiles
        if type(tiles) ~= "table" then return nil end
        local top = plain(tiles[1])
        if not top then return nil end

        -- Plain cubes look best as the same little cube the inventory draws
        local drawtype = def.drawtype or "normal"
        if drawtype == "normal" or drawtype == "allfaces" or drawtype == "allfaces_optional" then
            local side = plain(tiles[3]) or plain(tiles[#tiles]) or top
            local function cube_safe(tex) return not tex:find("[", 1, true) end
            if cube_safe(top) and cube_safe(side) then
                local function esc(tex) return (tex:gsub("%^", "&")) end
                local cube = ("[inventorycube{%s{%s{%s"):format(esc(top), esc(side), esc(side))
                if #cube <= MAX_TEXTURE_LENGTH then return cube end
            end
        end
        return top
    end

    ---Use the clicked item's texture for the selected wormhole's button
    local function apply_item_texture(player, ctx, item_name)
        local state = state_of(player)
        local texture = item_texture(item_name)
        if not texture or #texture > MAX_TEXTURE_LENGTH then
            state.status = S("Can't use that item's texture.")
            sbz_ui.play_error(player:get_player_name())
            return true
        end

        local ok = edit_selected(player, function(item_meta)
            item_meta:set_string(TEXTURE_META, texture)
        end)
        if ok then
            sbz_ui.play_click(player:get_player_name())
            state.status = S("Icon set to @1.", sbz_ui.get_item_description(item_name):split("\n")[1])
        end
        return true
    end

    -- Clicks on the item browser change the icon while a wormhole is being edited
    local orig_on_item_click = sbz_ui.on_item_click
    function sbz_ui.on_item_click(player, ctx, clicked_item)
        local group_prefix = sbz_ui.GROUP_PREFIX
        if ctx.page == PAGE and state_of(player).slot
                and not (group_prefix and clicked_item:sub(1, #group_prefix) == group_prefix) then
            if selected_wormhole(player) and core.registered_items[clicked_item] then
                return apply_item_texture(player, ctx, clicked_item)
            end
        end
        return orig_on_item_click(player, ctx, clicked_item)
    end

    -- Settings page ---------------------------------------------------------

    local function open_wormhole(entry)
        return sbz_ui.clicking(function(player, ctx)
            local state = state_of(player)
            state.list = entry.list
            state.slot = entry.slot
            state.status = nil
            clear_form(ctx)
            return true
        end)
    end

    local function close_wormhole_editor(player, ctx)
        local state = state_of(player)
        state.list = nil
        state.slot = nil
        state.status = nil
        clear_form(ctx)
        return true
    end

    local function save_settings(player, ctx)
        local state = state_of(player)
        local player_name = player:get_player_name()

        local ok = edit_selected(player, function(item_meta, stack)
            local form = ctx.form

            local name = form.wormhole_name
            if name ~= nil then
                name = name:gsub("%c", ""):gsub("^%s+", ""):gsub("%s+$", "")
                item_meta:set_string("custom_name", name:sub(1, 64))
            end

            -- Coordinates: only touched when at least one field was edited
            if form.wormhole_x ~= nil or form.wormhole_y ~= nil or form.wormhole_z ~= nil then
                local old = target_of(stack) or vector.new(0, 0, 0)
                local function coord(value, fallback)
                    if value == nil then return fallback end
                    local n = tonumber(value)
                    if not n or n ~= n then return nil end
                    return math.floor(n + 0.5)
                end
                local x = coord(form.wormhole_x, old.x)
                local y = coord(form.wormhole_y, old.y)
                local z = coord(form.wormhole_z, old.z)
                if not (x and y and z) then
                    return S("Coordinates must be numbers.")
                end
                if math.abs(x) > COORD_LIMIT or math.abs(y) > COORD_LIMIT or math.abs(z) > COORD_LIMIT then
                    return S("Coordinates must be between -@1 and @1.", COORD_LIMIT)
                end

                local new = vector.new(x, y, z)
                if not target_of(stack) or not vector.equals(old, new) then
                    if core.is_protected(new, player_name) then
                        core.record_protection_violation(new, player_name)
                        return S("You cannot link to a protected area!")
                    end
                    item_meta:set_string("target_pos", core.serialize(new))
                end
            end
        end)

        if ok then
            -- Show the saved values in the fields again
            clear_form(ctx)
            state.status = S("Saved.")
        end
        return true
    end

    local function list_row(style, entry)
        local size = style.btn_size
        local stack = entry.stack
        local tpos = target_of(stack)
        local open = open_wormhole(entry)

        return gui.HBox {
            spacing = sbz_ui.metrics.btn_gap,
            align_v = "center",
            gui.ImageButton {
                w = size,
                h = size,
                texture_name = button_texture(stack),
                tooltip = S("Edit @1", wormhole_name(stack)),
                on_event = open,
            },
            gui.Button {
                label = wormhole_name(stack),
                h = size,
                expand = true,
                align_h = "fill",
                on_event = open,
            },
            gui.Label {
                label = tpos and core.pos_to_string(tpos) or S("Not linked"),
                min_w = 2.6,
                align_h = "left",
            },
            gui.Label {
                label = (is_locked(stack) and is_button_hidden(stack)) and (S("Locked") .. ", " .. S("Button off"))
                    or is_locked(stack) and S("Locked")
                    or is_button_hidden(stack) and S("Button off")
                    or "",
                min_w = 2.4,
                align_h = "left",
            },
        }
    end

    local function list_view(player, style)
        local wormholes = list_wormholes(player)
        local state = state_of(player)

        local rows = {}
        for i, entry in ipairs(wormholes) do
            rows[i] = list_row(style, entry)
        end

        return gui.VBox {
            spacing = 0.3,
            gui.Label { label = S("Wormholes"), align_h = "left" },
            gui.Label {
                label = S("Click a wormhole to configure it."),
                align_h = "left",
            },
            gui.ScrollableVBox {
                name = "wormhole_list",
                w = 1,
                h = 1,
                expand = true,
                spacing = sbz_ui.metrics.btn_gap,
                gui.ScrollbarOptions {
                    opts = { min = 0, max = 1000, smallstep = 10, largestep = 100, thumbsize = 1 },
                },
                (table.unpack or unpack)(rows),
            },
            gui.Label { label = state.status or "", align_h = "left" },
        }
    end

    local function edit_view(player, ctx, style, stack)
        local state = state_of(player)
        local size = style.btn_size
        local tpos = target_of(stack) or {}
        local where = state.list == "main" and S("Main inventory") or S("Equipped bag")
        local function field_default(key, fallback)
            return ctx.form[key] ~= nil and ctx.form[key] or fallback
        end
        local function coord_field(key, label, value)
            return sbz_ui.themed_field(player, {
                name = key,
                label = label,
                default = field_default(key, value ~= nil and tostring(value) or ""),
                min_w = 1.6,
                h = 0.8,
                expand = true,
                on_key_enter = function(p, c) return save_settings(p, c) end,
            })
        end

        return gui.VBox {
            spacing = 0.3,
            gui.HBox {
                spacing = 0.3,
                align_v = "center",
                gui.Button {
                    label = S("< Back"),
                    on_event = sbz_ui.clicking(close_wormhole_editor),
                },
                gui.Image { w = size, h = size, texture_name = button_texture(stack) },
                gui.Label { label = wormhole_name(stack), expand = true, align_h = "left" },
            },
            gui.Label { label = S("Location: @1", where), align_h = "left" },
            sbz_ui.themed_field(player, {
                name = "wormhole_name",
                label = S("Name"),
                default = field_default("wormhole_name", stack:get_meta():get_string("custom_name")),
                h = 0.8,
                on_key_enter = function(p, c) return save_settings(p, c) end,
            }),
            gui.HBox {
                spacing = 0.3,
                coord_field("wormhole_x", "X", tpos.x),
                coord_field("wormhole_y", "Y", tpos.y),
                coord_field("wormhole_z", "Z", tpos.z),
            },
            gui.Checkbox {
                name = "wormhole_locked",
                label = S("Lock link (left click can't change it)"),
                selected = is_locked(stack),
                align_h = "start",
                on_event = sbz_ui.clicking(function(p, c)
                    local lock = c.form.wormhole_locked and true or false
                    edit_selected(p, function(item_meta)
                        item_meta:set_string("locked", lock and "true" or "")
                    end)
                    return true
                end),
            },
            gui.Checkbox {
                name = "wormhole_punch",
                label = S("Right click punches the linked node (instead of right-clicking it)"),
                selected = punches_on_right_click(stack),
                align_h = "start",
                on_event = sbz_ui.clicking(function(p, c)
                    local enabled = c.form.wormhole_punch and true or false
                    edit_selected(p, function(item_meta)
                        item_meta:set_string("use_punch", enabled and "true" or "")
                    end)
                    return true
                end),
            },
            gui.Checkbox {
                name = "wormhole_hide",
                label = S("Disable inventory button (no tab button for this wormhole)"),
                selected = is_button_hidden(stack),
                align_h = "start",
                on_event = sbz_ui.clicking(function(p, c)
                    local hide = c.form.wormhole_hide and true or false
                    edit_selected(p, function(item_meta)
                        item_meta:set_string(HIDE_META, hide and "true" or "")
                    end)
                    return true
                end),
            },
            gui.Label {
                label = S("Click any item or node in the browser to use its texture as the icon."),
                align_h = "left",
            },
            gui.HBox {
                spacing = 0.3,
                gui.Button {
                    label = S("Save"),
                    on_event = sbz_ui.clicking(save_settings),
                },
                gui.Button {
                    label = S("Reset icon"),
                    on_event = sbz_ui.clicking(function(p)
                        local ok = edit_selected(p, function(item_meta)
                            item_meta:set_string(TEXTURE_META, "")
                        end)
                        if ok then state_of(p).status = S("Icon reset to default.") end
                        return true
                    end),
                },
            },
            gui.Label { label = state.status or "", align_h = "left" },
            gui.Spacer {},
        }
    end

    sbz_ui.register_page(PAGE, {
        build = function(player, ctx, style)
            if #list_wormholes(player) == 0 then
                return gui.Label {
                    label = S("Put a wormhole in your inventory to configure it."),
                    expand = true,
                    align_h = "center",
                    align_v = "center",
                }
            end

            local _, _, stack = selected_wormhole(player)
            if stack then
                return edit_view(player, ctx, style, stack)
            end
            return list_view(player, style)
        end,
        on_leave = function(player)
            local state = state_of(player)
            state.status = nil
            state.list = nil
            state.slot = nil
        end,
    })

    -- Tab buttons -----------------------------------------------------------

    ---Activate button of the wormhole in `slot`; the tooltip is only its name
    local function activate_button(entry)
        local list, slot, stack = entry.list, entry.slot, entry.stack
        return {
            name = "wormhole_" .. entry.key,
            texture_name = button_texture(stack),
            tooltip = wormhole_name(stack),
            on_event = function(player)
                local current = player:get_inventory():get_stack(list, slot)
                if current:get_name() ~= WORMHOLE then return false end

                if current:get_meta():get_string("use_punch") == "true" then
                    punch_linked_node(current, player)
                    return false
                end

                local player_name = player:get_player_name()
                from_inventory[player_name] = true
                activate_wormhole(current, player, { type = "nothing" })
                if not wormhole_open[player_name] then
                    from_inventory[player_name] = nil
                end
                -- No redraw: that would put the inventory back over the wormhole window
                return false
            end,
        }
    end

    ---The one button that opens the list of all wormholes
    local function settings_button()
        return {
            name = "wormhole_settings",
            texture_name = SETTINGS_ICON,
            tooltip = S("Wormhole Settings"),
            on_event = function(player, ctx)
                local state = state_of(player)
                state.list = nil
                state.slot = nil
                state.status = nil
                clear_form(ctx)
                sbz_ui.change_page(player, ctx, PAGE)
                return true
            end,
        }
    end

    sbz_ui.register_button_provider("wormholes", {
        order = sbz_ui.button_order.waypoints + 1,
        buttons = function(player)
            local buttons = {}
            local entries = list_wormholes(player)
            for _, entry in ipairs(entries) do
                -- Wormholes with their button disabled only show up in the settings page
                if not is_button_hidden(entry.stack) then
                    buttons[#buttons + 1] = activate_button(entry)
                end
            end
            -- Keep the settings button as long as any wormhole is carried, so a
            -- disabled button can always be switched back on
            if #entries > 0 then
                buttons[#buttons + 1] = settings_button()
            end
            return buttons
        end,
    })
end)
