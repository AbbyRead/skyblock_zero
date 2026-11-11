local S = core.get_translator("sbz_abyss")

core.register_node("sbz_abyss:abyssal_rift", {
    ui_category = "nodes",
    description = S("Abyssal Rift"),
    tiles = {
        { name = "rift2.png" },
    },
    paramtype = "light",
    light_source = 14,
    groups = { matter = 1, container_link = 1, creative = 1, hidden_from_encyclopedia = 1 },
    drop = "",
    on_rightclick = function(pos, _, clicker)
        local meta = core.get_meta(pos)
        if meta:get_string("realm_type") == "" and meta:get_string("relm_type") ~= "" then
            meta:set_string("realm_type", meta:get_string("relm_type"))
        end
        if meta:get_string("realm_type") == "" then
            -- pick random realm
            local picked = sbz_realms.select_realm_from_pool("main")
            if picked then
                meta:set_string("realm_type", picked)
                sbz_realms.generate_realm(pos, picked)
            end
        end

        local player = core.get_player_by_name(clicker:get_player_name())
        if meta:get_int("linked") == 1 and player then
            sbz_realms.enter_realm(pos, player, meta:get_int("id"), meta:get_string("realm_type"))
        end
    end,
    on_movenode = function(oldpos, pos)
        local oldhash = core.hash_node_position(oldpos)
        for k, v in pairs(sbz_room_containers.room_container_links) do
            if v == oldhash then
                sbz_room_containers.room_container_links[k] = core.hash_node_position(pos)
                break
            end
        end
    end,
})

sbz_realms.register_aoe("sbz_abyss:abyssal_rift", function(player, nodename, nodes)
    local p = player:get_pos()
    local np = nodes[1]
    local d
    if type(np) == "table" then d = vector.distance(np, p) end
    local dis = 10
    if not d or d > dis or core.get_node(np).name ~= nodename then
        player_monoids["saturation"]:del_change(player, "sbz_realms:rift_effect")
    else
        local e = math.ceil((dis - d) ^ 10 * 20)
        player_monoids["saturation"]:add_change(player, e, "sbz_realms:rift_effect")
    end
end)

core.register_node("sbz_abyss:creative_rift", {
    ui_category = "nodes",
    description = S("Creative Rift"),
    tiles = {
        { name = "creative_rift.png" },
    },
    paramtype = "light",
    light_source = 14,
    groups = { matter = 1, container_link = 1, creative = 1, hidden_from_encyclopedia = 1 },
    drop = "",
    conf = {
        {
            type = "dropdown",
            id = "realm_type",
            name = S("Realm type"),
            default = "",
            table = sbz_realms.get_realms(),
        },
    },
    on_rightclick = function(pos, _, clicker)
        local meta = core.get_meta(pos)
        local conf = sbz_realms.get_conf(pos)
        if not conf or conf.realm_type == "" or conf.realm_type == nil then
            core.chat_send_player(
                clicker:get_player_name(),
                S("Realm type not set (you can set it with the conf wand)")
            )
            return
        end
        if meta:get_string("realm_type") == "" and meta:get_string("relm_type") ~= "" then
            meta:set_string("realm_type", meta:get_string("relm_type"))
        end
        if meta:get_string("realm_type") ~= conf.realm_type then
            sbz_realms.generate_realm(pos, conf.realm_type)
            meta:set_string("realm_type", conf.realm_type)
        end
        local player = core.get_player_by_name(clicker:get_player_name())
        if meta:get_int("linked") == 1 and player then
            meta:set_string("infotext", "Linked with room #" .. meta:get_int("id")) -- not useful
            sbz_realms.enter_realm(pos, player, meta:get_int("id"), meta:get_string("realm_type"))
        end
    end,
    on_movenode = function(oldpos, pos)
        local oldhash = core.hash_node_position(oldpos)
        for k, v in pairs(sbz_room_containers.room_container_links) do
            if v == oldhash then
                sbz_room_containers.room_container_links[k] = core.hash_node_position(pos)
                break
            end
        end
    end,
})

core.register_node("sbz_abyss:factory", {
    ui_category = "nodes",
    description = S("Factory Realm"),
    tiles = {
        { name = "factory_block.png" },
    },
    paramtype = "light",
    light_source = 14,
    groups = { matter = 1, container_link = 1, creative = 1, hidden_from_encyclopedia = 1 },
    drop = "",
    conf = {
        {
            type = "dropdown",
            id = "realm_type",
            name = S("Realm type"),
            default = "sbz_abyss_factory",
            table = sbz_realms.get_realms("factory"),
        },
    },
    on_rightclick = function(pos, _, clicker)
        local meta = core.get_meta(pos)
        local conf = sbz_realms.get_conf(pos)
        if not conf or conf.realm_type == "" or conf.realm_type == nil then
            core.chat_send_player(
                clicker:get_player_name(),
                S("Realm type not set (you can set it with the conf wand)")
            )
            return
        end
        if meta:get_string("realm_type") == "" and meta:get_string("relm_type") ~= "" then
            meta:set_string("realm_type", meta:get_string("relm_type"))
        end
        if meta:get_string("realm_type") ~= conf.realm_type then
            sbz_realms.generate_realm(pos, conf.realm_type)
            meta:set_string("realm_type", conf.realm_type)
        end
        local player = core.get_player_by_name(clicker:get_player_name())
        if meta:get_int("linked") == 1 and player then
            meta:set_string("infotext", "Linked with room #" .. meta:get_int("id"))
            sbz_realms.enter_realm(pos, player, meta:get_int("id"), meta:get_string("realm_type"))
        end
    end,
    on_movenode = function(oldpos, pos)
        local oldhash = core.hash_node_position(oldpos)
        for k, v in pairs(sbz_room_containers.room_container_links) do
            if v == oldhash then
                sbz_room_containers.room_container_links[k] = core.hash_node_position(pos)
                break
            end
        end
    end,
})
