local S = core.get_translator("sbz_luacontroller_devices")

local range = 20
core.register_node("sbz_luacontroller_devices:node_inspector", {
    description = S("Node Inspector"),
    info_extra = S("Lets luacontrollers inspect nodes"),
    tiles = {
        "luac_gpu_bottom.png",
        "luac_gpu_bottom.png",
        "luac_node_inspector.png",
        "luac_node_inspector.png",
        "luac_node_inspector.png",
        "luac_node_inspector.png",
    },

    after_place_node = function(pos, placer)
        local meta = core.get_meta(pos)
        meta:set_string("owner", placer:get_player_name())
    end,
    groups = { matter = 1, ui_luacs = 1 },
    on_punch = function(pos, _, player, _)
        vizlib.draw_cube(pos, range + 0.5, { player = player })
    end,

    _luacomm_receive = function(pos, msg, from_pos)
        local meta = core.get_meta(pos)
        if msg == "verbose" then
            meta:set_int("verbose", 1)
        elseif msg == "noverbose" then
            meta:set_int("verbose", 0)
        end

        if not sbz_luacs.is_vector(msg) then return end

        local verbose = meta:get_int("verbose") == 1
        local inspect_pos = msg

        local owner = core.get_meta(pos):get_string("owner")

        if not sbz_luacs.is_vector(inspect_pos) then return end
        if not sbz_luacs.in_square_area(inspect_pos, pos, range) then return end
        if core.is_protected(inspect_pos, owner) then return end

        if not verbose then
            sbz_luacs.send_luacomm_message(from_pos, core.get_node(inspect_pos), pos)
        else
            sbz_luacs.send_luacomm_message(from_pos, {
                node = core.get_node(inspect_pos),
                meta = sbz_luacs.kill_itemstacks(core.get_meta(inspect_pos):to_table()), -- really hoping this won't leak sensitive information!
            }, pos)
        end
    end,
})

do
    core.register_craft({
        output = "sbz_luacontroller_devices:node_inspector",
        recipe = {
            { "sbz_resources:matter_blob", "sbz_resources:matter_blob", "sbz_resources:matter_blob" },
            { "sbz_resources:matter_blob", "sbz_resources:warp_crystal", "sbz_resources:matter_blob" },
            { "sbz_resources:matter_blob", "sbz_resources:lua_chip", "sbz_resources:matter_blob" },
        },
    })
end
