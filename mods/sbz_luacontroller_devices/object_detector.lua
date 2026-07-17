local S = core.get_translator("sbz_luacontroller_devices")

local radius = 20

core.register_node("sbz_luacontroller_devices:object_detector", {
    description = S("Object Detector"),
    info_extra = (S("Has a radius of %s nodes, and can detect players too. Use with luacontroller.")):format(radius),

    tiles = {
        "luac_object_detector.png",
    },
    groups = {
        matter = 1,
        ui_luacs = 1,
    },

    -- sounds = sbz_api.sounds.machine(),
    _luacomm_receive = function(pos, msg, from_pos)
        local settings = {
            inventories = true,
            properties = true,
        }

        if type(msg) == "table" then
            if type(msg.inventories) == "boolean" then settings.inventories = msg.inventories end
            if type(msg.properties) == "boolean" then settings.properties = msg.properties end
        end

        local result = {}
        for _, player in ipairs(core.get_connected_players()) do
            local player_pos = player:get_pos()
            if vector.distance(player_pos, pos) <= radius then
                result[#result + 1] = {
                    is_player = player:is_player(), -- i think this might just be true sometimes
                    name = player:get_player_name(),

                    camera = {
                        dir = player:get_look_dir(),
                        pitch = player:get_look_vertical(),
                        yaw = player:get_look_horizontal(),
                        fov = player:get_fov(),
                    },
                    control = player:get_player_control(),
                    physics = player:get_physics_override(),

                    inv = settings.inventories and sbz_luacs.kill_itemstacks(player:get_inventory():get_lists()),
                    wield_index = player:get_wield_index(),
                    wielded_item = player:get_wielded_item():to_table(),

                    nametag = player:get_nametag_attributes(),
                    pos = player_pos,
                    props = settings.properties and player:get_properties(),
                    hp = player:get_hp(),
                    armor_groups = player:get_armor_groups(),
                    velocity = player:get_velocity(),
                }
            end
        end

        for obj in core.objects_inside_radius(pos, radius) do
            if obj:is_valid() and obj:get_luaentity() then
                result[#result + 1] = {
                    is_player = obj:is_player(),

                    nametag = obj:get_nametag_attributes(),
                    pos = obj:get_pos(),
                    props = settings.properties and obj:get_properties(),
                    hp = obj:get_hp(),
                    armor_groups = obj:get_armor_groups(),
                    velocity = obj:get_velocity(),

                    -- luaentity only
                    acceleration = obj:get_acceleration(),
                    rotation = obj:get_rotation(),
                    yaw = obj:get_yaw(),
                    texture_mod = obj:get_texture_mod(),
                    name = obj:get_luaentity().name,
                }
            end
        end
        sbz_luacs.send_luacomm_message(from_pos, result, pos)
    end,
    on_punch = function(pos, _, player)
        vizlib.draw_cube(pos, radius + 0.5, { player = player })
        core.get_meta(pos):set_string("infotext", S("Object Detector"))
    end,
})

do
    local Object_Detector = "sbz_luacontroller_devices:object_detector"
    local Lu = "sbz_resources:luanium"
    local MR = "sbz_meteorites:meteorite_radar"
    core.register_craft({
        output = Object_Detector,
        recipe = {
            { Lu, Lu, Lu },
            { Lu, MR, Lu },
            { Lu, Lu, Lu },
        },
    })
end
