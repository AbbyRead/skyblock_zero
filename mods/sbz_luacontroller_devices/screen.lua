-- Copied some original digiscreen code by cheapie, at https://cheapiesystems.com/git/digiscreen/tree/init.lua
-- that is licensed under the "Unlicense" (so public domain?) at the time of this writing

-- Colors are in byte string because they get concatinated
-- Yes, core.serialize makes the data 2x longer

local S = core.get_translator("sbz_luacontroller_devices")

local max_resolution = 32
local z_fighting_tolerance = 0.001

local function remove_entity(pos)
    local entities_nearby = core.get_objects_inside_radius(pos, 0.5)
    for _, i in pairs(entities_nearby) do
        if i:get_luaentity() and i:get_luaentity().name == "sbz_luacontroller_devices:screen_entity" then i:remove() end
    end
end

local function update_display(pos)
    remove_entity(pos)

    local meta = core.get_meta(pos)
    local texture = meta:get_string("image")
    local entity = core.add_entity(pos, "sbz_luacontroller_devices:screen_entity")
    if not entity then return end

    local dir = core.fourdir_to_dir(core.get_node(pos).param2)

    entity:set_properties({ textures = { texture } })
    entity:set_yaw((dir.x ~= 0) and math.pi / 2 or 0)
    entity:set_pos(vector.add(pos, vector.multiply(dir, 0.4 - z_fighting_tolerance)))
end

core.register_entity("sbz_luacontroller_devices:screen_entity", {
    initial_properties = {
        visual = "upright_sprite",
        physical = false,
        collisionbox = { 0, 0, 0, 0, 0, 0 },
        textures = { "blank.png^[invert:a" },
        glow = 1,
    },
    on_activate = function(self)
        self.object:set_armor_groups({
            jumpdrive_movable = 1,
        })
    end,
})

---@diagnostic disable-next-line: redefined-local
local function generate_image(msg, max_resolution)
    local png_colors = {}
    local size = math.min(max_resolution, #msg)

    local i = 0
    for y = 1, size do
        for x = 1, size do
            local v = msg[y][x]
            i = i + 1
            png_colors[i] = string.char(
                bit.band(bit.rshift(v, 16), 0xff),
                bit.band(bit.rshift(v, 8), 0xff),
                bit.band(v, 0xff),
                0xff
            )
        end
    end

    return "[png:" .. core.encode_base64(core.encode_png(size, size, table.concat(png_colors), 9))
end

local function apply_image(img, pos)
    local meta = core.get_meta(pos)
    meta:set_string("image", img)
    meta:mark_as_private("image")
    update_display(pos)
end

core.register_node("sbz_luacontroller_devices:screen", {
    description = S("Screen"),
    info_extra = {
        S("Use with luacontroller."),
    },
    tiles = {
        "blank.png^[invert:a",
        "blank.png^[invert:a",
        "blank.png^[invert:a",
        "blank.png^[invert:a",
        "blank.png^[invert:a",
        "blank.png^[invert:a",
    },
    use_texture_alpha = "clip",
    drawtype = "nodebox",
    paramtype = "light",
    paramtype2 = "4dir",
    sunlight_propagates = true,
    on_construct = function(pos)
        update_display(pos)
    end,
    on_destruct = remove_entity,
    on_punch = function(pos, _, player)
        if not player then return end
        if player.is_fake_player then return end

        local meta = core.get_meta(pos)

        local subscribed = sbz_luacs.get_subscribed(pos)
        if not subscribed then return end

        local disp = core.deserialize(meta:get_string("data"))
        if type(disp) ~= "table" then return end
        local size = math.min(max_resolution, #disp)

        local eye_pos = sbz_api.get_pos_with_eye_height(player)
        local look_dir = player:get_look_dir()
        local distance = vector.distance(eye_pos, pos)
        local end_pos = vector.add(eye_pos, vector.multiply(look_dir, distance + 1))
        local ray = core.raycast(eye_pos, end_pos, true, false)
        local pointed, screen, hit_pos
        repeat
            pointed = ray:next()
            if pointed and pointed.type == "node" then
                local node = core.get_node(pointed.under)
                if node.name == "sbz_luacontroller_devices:screen" then
                    screen = pointed.under
                    hit_pos = vector.subtract(pointed.intersection_point, screen)
                end
            end
        until screen or not pointed

        if not hit_pos then return end
        local fourdir = core.fourdir_to_dir(core.get_node(screen).param2)
        if fourdir.x > 0 then
            hit_pos.x = -1 * hit_pos.z
        elseif fourdir.x < 0 then
            hit_pos.x = hit_pos.z
        elseif fourdir.z < 0 then
            hit_pos.x = -1 * hit_pos.x
        end

        hit_pos.y = -1 * hit_pos.y

        local hitpixel = {}
        hitpixel.x = math.floor((hit_pos.x + 0.5) * size) + 1
        hitpixel.y = math.floor((hit_pos.y + 0.5) * size) + 1

        if hitpixel.x < 1 or hitpixel.x > size or hitpixel.y < 1 or hitpixel.y > size then return end
        local message = {
            x = hitpixel.x,
            y = hitpixel.y,
            player = player:get_player_name(),
        }

        sbz_luacs.send_luacomm_message(subscribed, message, pos)
    end,
    node_box = {
        type = "fixed",
        fixed = { -0.5, -0.5, 0.4, 0.5, 0.5, 0.5 },
    },
    on_rotate = function(pos, ...)
        local ret = screwdriver.rotate_simple(pos, ...)
        core.after(0, update_display, pos)
        return ret
    end,
    groups = { matter = 3, ui_luacs = 1 },
    _luacomm_receive = function(pos, msg, from_pos)
        sbz_luacs.handle_subscribe(pos, msg, from_pos)

        if type(msg) ~= "table" then return end
        if #msg == 0 then return end

        for y = 1, #msg do
            if type(msg[y]) ~= "table" then return end
            if #msg[y] ~= #msg then return end
            for x = 1, #msg do
                if type(msg[y][x]) ~= "number" then return end
                if core.is_nan(msg[y][x]) or math.floor(msg[y][x]) ~= msg[y][x] then return end
            end
        end

        -- core.handle_async(generate_image, apply_image, msg, max_resolution, pos)

        apply_image(generate_image(msg, max_resolution), pos) -- was intended to run async but it might actually not be worth it
        -- can trivially be made async if needed
    end,
})

core.register_lbm({
    name = "sbz_luacontroller_devices:screen_respawn",
    label = S("Respawn screen entities"),
    nodenames = { "sbz_luacontroller_devices:screen" },
    run_at_every_load = true,
    action = update_display,
})

do
    core.register_craft({
        output = "sbz_luacontroller_devices:screen",
        recipe = {
            { "unifieddyes:colorium_blob", "sbz_resources:lua_chip", "sbz_power:powered_lamp_off" },
            { "unifieddyes:colorium_blob", "sbz_resources:lua_chip", "sbz_power:powered_lamp_off" },
            { "unifieddyes:colorium_blob", "sbz_resources:lua_chip", "sbz_power:powered_lamp_off" },
        },
    })
end
