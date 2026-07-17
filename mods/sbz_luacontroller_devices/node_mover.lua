-- can move infinitely many nodes per second
-- dont question it

local S = core.get_translator("sbz_luacontroller_devices")

local range = 20
core.register_node("sbz_luacontroller_devices:node_mover", {
    description = S("Node Mover"),
    info_extra = S("Moves stuff."),
    tiles = {
        "luac_gpu_bottom.png",
        "luac_gpu_bottom.png",
        "luac_node_mover.png",
        "luac_node_mover.png",
        "luac_node_mover.png",
        "luac_node_mover.png",
    },

    after_place_node = function(pos, placer)
        local meta = core.get_meta(pos)
        meta:set_string("owner", placer:get_player_name())
    end,
    groups = { matter = 1, ui_luacs = 1 },
    on_punch = function(pos, _, player, _)
        vizlib.draw_cube(pos, range + 0.5, { player = player })
    end,
    -- format of msg is: {[1]=from, [2]=to}
    _luacomm_receive = function(pos, msg, _)
        if type(msg) ~= "table" then return end
        if #msg ~= 2 then return end
        local pos1, pos2 = msg[1], msg[2]

        local owner = core.get_meta(pos):get_string("owner")

        if not sbz_luacs.is_vector(pos1) or not sbz_luacs.is_vector(pos2) then return end
        if not sbz_luacs.in_square_area(pos1, pos, range) or not sbz_luacs.in_square_area(pos2, pos, range) then
            return
        end

        if core.is_protected(pos1, owner) or core.is_protected(pos2, owner) then return end
        sbz_api.move_node(pos1, pos2) -- how simple! i wonder if anything is going on to make this work
    end,
})

do
    core.register_craft({
        output = "sbz_luacontroller_devices:node_mover",
        recipe = {
            { "sbz_resources:matter_blob", "sbz_resources:matter_blob", "sbz_resources:matter_blob" },
            { "sbz_resources:matter_blob", "jumpdrive:warp_device", "sbz_resources:matter_blob" },
            { "sbz_resources:matter_blob", "sbz_resources:lua_chip", "sbz_resources:matter_blob" },
        },
    })
end
