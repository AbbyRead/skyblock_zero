local S = core.get_translator("sbz_abyss")
local E = core.formspec_escape
local WP = core.get_worldpath()
local save_path = WP .. "/sbz_abyss_"

---@param pos vector
---@return sbz_realms.PrefabNode
local function pickup_node(pos)
    local node = core.get_node(pos)
    local tmeta = core.get_meta(pos):to_table()
    ---@type table<string, string[]> Inventory lists as itemstrings
    local inventory = {}
    for listname, list in pairs(tmeta.inventory) do
        local strings = {}
        for i, stack in ipairs(list) do
            strings[i] = stack:is_empty() and "" or stack:to_string()
        end
        inventory[listname] = strings
    end
    return { node = node, meta = { fields = tmeta.fields, inventory = inventory } }
end

---@param pos vector
---@param data sbz_realms.PrefabNode
local function place_node(pos, data)
    core.set_node(pos, data.node)
    local meta = core.get_meta(pos)
    local inv = meta:get_inventory()

    for listname, list in pairs(data.meta.inventory) do
        inv:set_list(listname, list)
    end
    for name, value in pairs(data.meta.fields) do
        meta:set_string(name, value)
    end
end

---Encode a prefab (or any buffer table) as compressed base64 text.
---@param name string Unused.
---@param data sbz_realms.PrefabBuffer
---@return string
function sbz_realms.serialize_prefab(name, data)
    local out = core.encode_base64(core.compress(core.serialize(data), "zstd", 20))
    return out
end

---Read a prefab file. Logs and returns nil if it cannot be opened or decoded.
---@param path string
---@return sbz_realms.Prefab?
function sbz_realms.load_prefab_from_file(path)
    local data_file, errmsg = io.open(path)
    if not data_file then
        -- both should be available, not one or the other.
        core.log("error", "Failed to open " .. path .. ": " .. errmsg)
        return
    end
    local data = data_file:read("*a")

    local error, user_code = pcall(core.decode_base64, data)
    if not error or user_code == nil then user_code = data end
    if type(user_code) == "string" then
        local ok, user_decom = pcall(core.decompress, user_code, "zstd")
        if ok and type(user_decom) == "string" then
            local user_data = core.deserialize(user_decom, true)
            if type(user_data) == "table" then
                if user_data.version == 1 then return user_data end
            end
        else
            -- handle invalid input: ignore, show error to player, or log
            return
        end
    end
end

---Decode text made by `serialize_prefab`.
---@param name string Player to report errors to.
---@param data string
---@param nooutput boolean? Suppress the chat messages for bad compressed data and the loading notice.
---@return sbz_realms.Prefab?
function sbz_realms.deserialize_prefab(name, data, nooutput)
    local user_code = core.decode_base64(data)
    if type(user_code) == "string" then
        local ok, user_decom = pcall(core.decompress, user_code, "zstd")
        if ok and type(user_decom) == "string" then
            local user_data = core.deserialize(user_decom, true)
            if type(user_data) == "table" then
                if user_data.version == 1 then
                    if not nooutput then core.chat_send_player(name, S("Loading prefab to buffer")) end
                    --                     sbz_realms.prefab_cache[name] = user_data
                    return user_data
                end
            end
        else
            -- handle invalid input: ignore, show error to player, or log
            if not nooutput then
                core.chat_send_player(name, S("Invalid compressed data."))
                core.close_formspec(name, "sbz_abyss:prefab_wand2")
            end
            return
        end
    end

    core.chat_send_player(name, S("Invalid data"))
end

---Clear a room interior and place a prefab in it.
---@param pos vector Minimum corner of the room, including the border.
---@param maxpos vector Maximum corner of the room.
---@param data sbz_realms.PrefabBuffer
---@param realm sbz_realms.Realm? Unused.
---@return false? ok False when the prefab does not fit or has an invalid size.
---@return string? err Set with the "too big" failure.
function sbz_realms.load_prefab(pos, maxpos, data, realm)
    core.load_area(pos, maxpos)
    local pos_min = vector.add(pos, vector.new(1, 1, 1))
    local pos_max = vector.subtract(maxpos, vector.new(1, 1, 1))
    local size = vector.add(vector.subtract(maxpos, pos), vector.new(1, 1, 1))

    for k, v in ipairs(core.find_nodes_in_area(pos_min, pos_max, { "group:sign" })) do
        core.set_node(v, { name = "air" })
        signs_lib.update_sign(v)
    end
    if data.size then
        if not data.size.x or not data.size.y or not data.size.z then return false end
        if data.size.x > size.x or data.size.y > size.y or data.size.z > size.z then
            return false, S("Prefab is too big to be placed")
        end
    end
    sbz_realms.set_area_to_air(pos_min, pos_max)
    for coord_table, entry in pairs(data.nodes or {}) do
        local np = vector.add(pos, coord_table)
        place_node(np, entry)
        if core.get_item_group(entry.node.name, "group:sign") then signs_lib.update_sign(np) end
    end
    core.fix_light(pos, maxpos)
    sbz_realms.update_map_features(pos, maxpos, realm)
end

---Capture the room interior, excluding the border.
---@param pos vector Minimum corner of the room.
---@param maxpos vector Maximum corner of the room.
---@return sbz_realms.Prefab
function sbz_realms.save_prefab(pos, maxpos)
    core.load_area(pos, maxpos)
    local save = {}
    for z = pos.z, maxpos.z do
        for y = pos.y, maxpos.y do
            for x = pos.x, maxpos.x do
                if x ~= pos.x and x ~= maxpos.x and y ~= pos.y and y ~= maxpos.y and z ~= pos.z and z ~= maxpos.z then
                    local p = vector.new(x, y, z)
                    local node = core.get_node(p)
                    if node.name ~= "air" and node.name ~= "ignore" then
                        save[vector.subtract(p, pos)] = pickup_node(p)
                    end
                end
            end
        end
    end
    local data = { version = 1, size = vector.add(vector.subtract(maxpos, pos), vector.new(1, 1, 1)), nodes = save }
    return data
end

core.register_on_player_receive_fields(function(player, formname, fields)
    local actions = sbz_realms.get_actions(player:get_pos(), player)
    if formname ~= "sbz_abyss:prefab_wand" and formname ~= "sbz_abyss:prefab_wand2" then return end
    local name = player:get_player_name()

    if type(fields.load_data) == "string" and not fields.close then
        local tmp = sbz_realms.deserialize_prefab(name, fields.load_data)
        if not tmp then return false end
        sbz_realms.prefab_cache[name] = tmp
        core.close_formspec(name, formname)
    end

    if fields.import ~= nil then
        local formspec = "formspec_version[6]size[10.5,11]field[0,1;10.5,10;load_data;;]label[3.8,0.8;"
            .. S("Put data here")
            .. "]"
            .. "button[7.5,0;3,0.8;apply;"
            .. S("Apply")
            .. "]"
        core.show_formspec(name, "sbz_abyss:prefab_wand2", formspec)
    end
    if fields.export ~= nil then
        local prefab = sbz_realms.serialize_prefab(name, sbz_realms.prefab_cache[name])
        if not prefab then return false end
        local formspec = "formspec_version[6]size[10.5,11]field[0,1;10.5,10;load_data;;"
            .. E(prefab)
            .. "]label[3.8,0.8;"
            .. S("Copy the data here")
            .. "]"
            .. "button[7.5,0;3,0.8;close;"
            .. S("Close")
            .. "]"
        core.show_formspec(name, "sbz_abyss:prefab_wand2", formspec)
    end

    if fields.buffer then
        core.chat_send_player(name, S("Loading prefab"))

        local prefab = sbz_realms.prefab_cache[name]
        if not (actions and actions.apos and prefab) then
            core.chat_send_player(name, S("No prefab loaded, or you are not inside a realm."))
            return
        end
        local ret, msg = sbz_realms.load_prefab(actions.apos.min, actions.apos.max, prefab)
        if ret == false then
            core.chat_send_player(name, S(msg or "Unknown error"))
            return
        end
    end
    core.close_formspec(name, formname)
end)

core.register_tool("sbz_abyss:prefab_wand", {
    description = S("Prefab Wand"),
    info_extra = S("Scans the realm you are in and copies it"),
    inventory_image = "prefab_wand.png",
    stack_max = 1,
    groups = { disable_repair = 1, creative = 1, hidden_from_encyclopedia = 1 },
    on_use = function(itemstack, user, pointed_thing)
        if not user or user.is_fake_player then return itemstack end
        local name = user:get_player_name()
        local id = sbz_realms.get_realm_id_by_pos(user:get_pos())
        if not id then
            core.chat_send_player(name, S("Error: tool must be used in a realm"))
            return
        end
        local realm_type = sbz_realms.get_realm_type_by_id(id)
        if not realm_type or realm_type == "" then
            core.chat_send_player(name, S("Error: tool must be used in a realm"))
            return
        end
        local apos = sbz_area_containers.get_room_pos_by_id(id)
        if not apos then return end
        local pos = apos.min
        local maxpos = apos.max
        local room_size = sbz_area_containers.get_room_size_by_id(id)
        core.chat_send_player(name, S("Saving prefab"))
        sbz_realms.prefab_cache[name] = sbz_realms.save_prefab(pos, maxpos)
    end,
    on_place = function(itemstack, user, pointed_thing)
        if not user or user.is_fake_player then return itemstack end
        local name = user:get_player_name()
        local player = core.get_player_by_name(name)
        if not player then return itemstack end
        local actions = sbz_realms.get_actions(user:get_pos(), player)
        if not actions or not actions.id then
            core.chat_send_player(name, S("Error: tool must be used in a realm"))
            return
        end
        local id = actions.id
        local realm_type = actions.realm_type
        if not realm_type or realm_type == "" then
            core.chat_send_player(name, S("Error: tool must be used in a realm"))
            return
        end
        local apos = actions.apos
        local room_size = sbz_area_containers.get_room_size_by_id(id)

        if not sbz_realms.prefab_cache[name] then sbz_realms.prefab_cache[name] = {} end
        local formspec = "formspec_version[6]size[4.5,3.2]button[0,0;4.5,0.8;buffer;"
            .. S("Place prefab in buffer")
            .. "]button[0,0.8;4.5,0.8;import;"
            .. S("Import prefab to buffer")
            .. "]button[0,1.6;4.5,0.8;export;"
            .. S("Export prefab from buffer")
            .. "]button[1,2.4;2,0.8;;"
            .. S("Cancel")
            .. "]"
        core.show_formspec(name, "sbz_abyss:prefab_wand", formspec)
    end,
})
