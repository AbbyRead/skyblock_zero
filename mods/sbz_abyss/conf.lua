local S = core.get_translator("sbz_abyss")
local E = core.formspec_escape

---@param ndef NodeDef
---@param meta MetaDataRef
---@param pos vector
---@return sbz_realms.ConfDefinition[]?
local function get_conf_def(ndef, meta, pos)
    local conf_base
    if ndef.conf then return ndef.conf end
    conf_base = core.deserialize(meta:get_string("conf_def"), true) --[[@as sbz_realms.ConfDefinition[]?]]
    if conf_base then return conf_base end
    local id = sbz_realms.get_realm_id_by_pos(pos)
    if id then
        local realm_type = sbz_realms.get_realm_type_by_id(id)
        local pos2 = sbz_area_containers.get_room_pos_by_id(id).min
        if realm_type and sbz_realms.realm[realm_type] and sbz_realms.realm[realm_type].conf_def and pos == pos2 then
            return sbz_realms.realm[realm_type].conf_def
        end
    end
    return nil
end

---Read a node's configuration, with defaults filled in for unset entries.
---@param pos vector?
---@return sbz_realms.Conf? conf Nil if the node is not configurable.
function sbz_realms.get_conf(pos)
    if not pos then return end
    local meta = core.get_meta(pos)
    local ndef = core.registered_nodes[core.get_node(pos).name]
    local conf_in = core.deserialize(meta:get_string("conf"), true) or {} --[[@as sbz_realms.Conf]]
    local conf_base

    conf_base = get_conf_def(ndef, meta, pos)
    if not conf_base then return end

    local conf = {}
    for _, items in pairs(conf_base) do
        --due to the form spec we have to convert the types back to their data
        if conf_in then conf_in[items.id] = sbz_realms._string_back(items.type, conf_in[items.id]) end
        if conf_in[items.id] then
            conf[items.id] = conf_in[items.id]
        else
            conf[items.id] = items.default
        end
    end
    return conf
end

--Internal function should not be used outside of conf
---Convert a formspec string back to the entry's type; unconvertible values are returned unchanged.
---@param type_wanted sbz_realms.ConfType
---@param value any
---@return any
function sbz_realms._string_back(type_wanted, value)
    if type_wanted == type(value) then return value end
    if type_wanted == "number" and tonumber(value) then value = tonumber(value) end
    if type_wanted == "boolean" and type(value) == "string" then
        if value == "true" then
            value = true
        elseif value == "false" then
            value = false
        end
    end
    if type_wanted == "button" and type(value) == "string" then
        if value == "true" then
            value = true
        elseif value == "false" then
            value = false
        end
    end
    return value
end

local form_highth = 0.8
local form_width = 8

--Internal function should not be used outside of conf
---@param confspec sbz_realms.ConfDefinition[]
---@param conf_in sbz_realms.Conf? Stored values; converted in place.
---@return string? formspec Nil when there is nothing to show.
function sbz_realms._conf_gen_formspec(confspec, conf_in)
    local formspec = ""
    local count = 0
    for _, items in pairs(confspec) do
        local value
        if items then
            --due to the form spec we have to convert the types back to their data
            if conf_in and conf_in[items.id] then
                conf_in[items.id] = sbz_realms._string_back(items.type, conf_in[items.id])
            end
            if conf_in and conf_in[items.id] then
                value = conf_in[items.id]
            else
                value = items.default
            end
            count = count + 1
            if items.id and value ~= nil then
                if items.type == "string" then
                    formspec = formspec
                        .. string.format(
                            "label[1,%f;%s]field[%f,%f;3,%f;conf_%s;;%s]",
                            0.4 + ((count - 1) * form_highth),
                            S(items.name),
                            form_width - 3,
                            (count - 1) * form_highth,
                            form_highth,
                            items.id,
                            E(value)
                        )
                end
                if items.type == "dropdown" then
                    local i = 1
                    for k, v in ipairs(items.table) do
                        if v == value then i = k end
                    end
                    formspec = string.format(
                        "label[1,%f;%s]dropdown[%f,%f;5,%f;conf_%s;%s;%d;false]",
                        0.4 + ((count - 1) * form_highth),
                        items.name, --passes in a allready excaped string
                        form_width - 5,
                        (count - 1) * form_highth,
                        form_highth,
                        items.id,
                        table.concat(items.table, ","),
                        i
                    )
                end
                if items.type == "number" then
                    formspec = formspec
                        .. string.format(
                            "label[1,%f;%s #]field[%f,%f;3,%f;conf_%s;;%s]",
                            0.4 + ((count - 1) * form_highth),
                            S(items.name),
                            form_width - 3,
                            (count - 1) * form_highth,
                            form_highth,
                            items.id,
                            E(tostring(value))
                        )
                end
                if items.type == "boolean" then
                    formspec = formspec
                        .. string.format(
                            "checkbox[0.2,%f;conf_%s;%s;%s]",
                            0.3 + ((count - 1) * form_highth),
                            items.id,
                            S(items.name),
                            value
                        )
                end
                if items.type == "button" then
                    formspec = formspec
                        .. string.format(
                            "button_exit[0,%f;%f,0.8;button_conf_%s;%s]",
                            (count - 1) * form_highth,
                            form_width,
                            items.id,
                            S(items.name)
                        )
                end
            end
        end
    end
    if count == 0 then return end

    count = count + 1
    formspec = formspec
        .. string.format(
            "button_exit[0,%f;3,0.8;save;%s]button_exit[%f,%f;3,0.8;cancel;%s]",
            count * form_highth,
            S("Save"),
            form_width - 3,
            count * form_highth,
            S("Cancel")
        )
    count = count + 1

    formspec = string.format("formspec_version[6]size[%f,%f]", form_width, count * form_highth) .. formspec

    return formspec
end

core.register_on_player_receive_fields(function(player, formname, fields)
    if string.sub(formname, 1, 19) ~= "sbz_abyss:show_conf" then return false end
    --pass the block pos as the formname
    local x, y, z = string.sub(formname, 21):match("([^,]+),([^,]+),([^,]+)")
    local pos = vector.new(tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0)
    local meta = core.get_meta(pos)
    local ndef = core.registered_nodes[core.get_node(pos).name]
    local conf = core.deserialize(meta:get_string("conf"), true) or {} --[[@as sbz_realms.Conf]]
    local button = false

    local conf_base = get_conf_def(ndef, meta, pos)
    if not conf_base then return false end

    for k, v in pairs(fields) do
        if string.sub(k, 1, 5) == "conf_" then
            conf[string.sub(k, 6)] = v
        elseif string.sub(k, 1, 12) == "button_conf_" then
            button = true
            conf[string.sub(k, 13)] = true
        end
    end

    if fields.save == nil and fields.quit == "true" and button == false then return false end
    for k, items in pairs(conf_base) do
        if conf[items.id] then
            local tmp = sbz_realms._string_back(items.type, conf[items.id])
            if type(items.check) == "function" then
                local ret = items.check(items.id, tmp, pos)

                if ret ~= nil then conf[items.id] = ret end
            else
                conf[items.id] = tmp
            end
        end
    end

    meta:set_string("conf", core.serialize(conf))
end)

---Show the configuration formspec of a node.
---@param player PlayerRef
---@param pos vector
function sbz_realms.show_conf(player, pos)
    if not player or player.is_fake_player then return end
    local name = player:get_player_name()
    local meta = core.get_meta(pos)
    local ndef = core.registered_nodes[core.get_node(pos).name]
    local conf_in = core.deserialize(meta:get_string("conf"), true) or {} --[[@as sbz_realms.Conf]]
    local conf_base

    conf_base = get_conf_def(ndef, meta, pos)
    if not conf_base then
        core.chat_send_player(name, S("Node is not configurable"))
        return
    end

    local formspec = sbz_realms._conf_gen_formspec(conf_base, conf_in)
    if formspec == nil then
        core.chat_send_player(name, S("Node is not configurable"))
        return
    end
    core.show_formspec(
        name,
        "sbz_abyss:show_conf_" .. tostring(pos.x) .. "," .. tostring(pos.y) .. "," .. tostring(pos.z),
        formspec
    )
end

core.register_tool("sbz_abyss:conf_wand", {
    description = S("Configuration wand"),
    info_extra = S("Punch a block to configure it"),
    inventory_image = "conf_wand.png",
    stack_max = 1,
    groups = { disable_repair = 1, creative = 1, hidden_from_encyclopedia = 1 },
    ---@param user PlayerRef
    on_use = function(itemstack, user, pointed_thing)
        local keys = user:get_player_control()
        local node = pointed_thing.under
        if keys.sneak then
            local id = sbz_realms.get_realm_id_by_pos(user:get_pos())
            if not id then return end
            node = sbz_area_containers.get_room_pos_by_id(id).min
            if not node then return end
        end
        if pointed_thing.type == "node" then
            local name = user:get_player_name()
            if not sbz_realms.prefab_cache[name] then sbz_realms.prefab_cache[name] = {} end
            sbz_realms.show_conf(user, node)
        end
    end,
    ---@param user PlayerRef
    on_place = function(itemstack, user, pointed_thing)
        if pointed_thing.type == "node" then
            local name = user:get_player_name()
            if not sbz_realms.prefab_cache[name] then sbz_realms.prefab_cache[name] = {} end
            local meta = core.get_meta(pointed_thing.under)
            local keys = user:get_player_control()
            local node = core.get_node(pointed_thing.under)
            if keys.sneak then
                local conf = meta:get_string("conf")
                if conf == "" then
                    core.chat_send_player(name, S("Node does not have configuration data"))
                else
                    core.chat_send_player(name, S("Copying configuration data from node"))
                    sbz_realms.prefab_cache[name] = { node = node.name, data = meta:get_string("conf") }
                end
            else
                if sbz_realms.prefab_cache[name] and sbz_realms.prefab_cache[name].data then
                    if sbz_realms.prefab_cache[name].node == node.name then
                        meta:set_string("conf", sbz_realms.prefab_cache[name].data)
                    else
                        core.chat_send_player(name, S("Node must be the same to copy data"))
                    end
                else
                    core.chat_send_player(name, S("No configuration data in buffer"))
                end
            end
        end
    end,
})
