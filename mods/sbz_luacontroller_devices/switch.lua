-- Buttons!!

local S = core.get_translator("sbz_luacontroller_devices")

sbz_api.register_stateful("sbz_luacontroller_devices:switch", {
    description = S("Luacontroller Switch"),
    info_extra = S("Not like a network switch, its the other thing."),
    tiles = {
        "luac_switch_side.png",
        "luac_switch_side.png^[transformFY",

        "luac_switch_side.png^[transformR270",
        "luac_switch_side.png^[transformR90",

        "luac_switch_side.png",
        "luac_switch_front.png",
    },
    drawtype = "nodebox",
    selection_box = {
        type = "fixed",
        fixed = {
            { -6 / 16, -6 / 16, 0.375, 6 / 16, 6 / 16, 8 / 16 },
        },
    },
    paramtype2 = "facedir",
    paramtype = "light",
    use_texture_alpha = "clip",
    groups = {
        matter = 1,
        ui_luacs = 1,
        clicky = 1,
    },
    _luacomm_receive = function(pos, msg, from_pos)
        if msg == true then
            sbz_api.turn_on(pos)
        elseif msg == false then
            sbz_api.turn_off(pos)
        end

        if type(msg) == "string" then -- more efficient if its being spammed
            sbz_luacs.handle_subscribe(pos, msg, from_pos)
            sbz_luacs.handle_protect(pos, msg)
        end
    end,
    on_rightclick = function(pos, _, clicker)
        local meta = core.get_meta(pos)

        -- Player throwing a snowball then logging out can cause trouble
        if not clicker or not clicker.get_player_name then return end

        local clicker_name = clicker:get_player_name()
        if meta:get_int("protected") == 1 then
            if core.is_protected(pos, clicker_name) then
                core.record_protection_violation(pos, clicker_name)
                return
            end
        end

        local sub = sbz_luacs.get_subscribed(pos)
        if not sub then
            meta:set_string("infotext", S("No luacontroller is subscribed to this switch"))
            return
        end

        -- "Why not just give the luacontroller full power over this?"
        -- Because the user needs to see if something happened, even if their action gets rejected

        if sbz_api.is_on(pos) then
            sbz_api.turn_off(pos)
        else
            sbz_api.turn_on(pos)
        end
        meta:set_string("infotext", "")
        sbz_luacs.send_luacomm_message(sub, { name = clicker_name, state = sbz_api.is_on(pos) }, pos)
    end,
}, {
    light_source = 14,
    node_box = {
        type = "fixed",
        fixed = {
            { -0.3125, -0.3125, 0.375, 0.3125, 0.3125, 0.5 },
        },
    },
}, {
    node_box = {
        type = "fixed",
        fixed = {
            { -0.3125, -0.3125, 0.375, 0.3125, 0.3125, 0.5 },
            { -0.1875, -0.1875, 0.3125, 0.1875, 0.1875, 0.375 },
        },
    },
})

do -- Switch recipe scope
    local Switch = "sbz_luacontroller_devices:switch"
    local Co = "sbz_power:connector_off"
    local Lu = "sbz_resources:luanium"
    core.register_craft({
        output = Switch,
        type = "shapeless",
        recipe = { Co, Lu },
    })
end
