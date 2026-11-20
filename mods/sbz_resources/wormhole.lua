local S = core.get_translator("sbz_resources")

local active_wormholes = {}
local wormhole_open = {}
local last_wormhole_formspec = {}
local captured_formspec = {}
local captured_formname = {}

local function close_wormhole(player_name)
    wormhole_open[player_name] = nil
    captured_formspec[player_name] = nil
    captured_formname[player_name] = nil
    last_wormhole_formspec[player_name] = nil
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

local function show_settings_formspec(player)
    local player_name = player:get_player_name()
    local item_meta = player:get_wielded_item():get_meta()
    local esc = core.formspec_escape

    settings_slot[player_name] = player:get_wield_index()
    pending_lock[player_name] = item_meta:get_string("locked") == "true"

    local formspec = table.concat({
        "formspec_version[4]",
        "size[7,4.4]",
        "label[0.5,0.6;", esc(S("Wormhole Settings")), "]",
        "field[0.5,1.4;6,0.8;name;", esc(S("Name")), ";",
            esc(item_meta:get_string("custom_name")), "]",
        "checkbox[0.5,2.8;locked;", esc(S("Lock link (left click can't change it)")), ";",
            tostring(item_meta:get_string("locked") == "true"), "]",
        "button_exit[4,3.3;2.5,0.8;save;", esc(S("Save")), "]",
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

    local saving = (fields.save or fields.key_enter_field) and index

    if fields.quit then
        settings_slot[player_name] = nil
    end

    if not saving then
        if fields.quit then pending_lock[player_name] = nil end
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

    update_description(item_meta)
    inv:set_stack("main", index, stack)
end)

core.register_on_leaveplayer(function(player)
    settings_slot[player:get_player_name()] = nil
    pending_lock[player:get_player_name()] = nil
end)

core.register_tool("sbz_resources:wormhole", {
    description = S("Wormhole"),
    info_extra = S("Left Click: Link, Shift + Left Click: Rename & Lock, Right Click: Rightclick linked node"),
    inventory_image = "wormhole.png",
    stack_max = 1,

    on_use = function(itemstack, user, pointed_thing)
        -- Sneak + left click: open rename/lock settings
        if user:get_player_control().sneak then
            show_settings_formspec(user)
            return itemstack
        end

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
    end,

    on_secondary_use = function(itemstack, user, pointed_thing)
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
    local GA = "sbz_meteorites:gravitational_attractor"
    local GR = "sbz_meteorites:gravitational_repulsor"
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
