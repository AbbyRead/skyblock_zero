local S = core.get_translator("sbz_luacontroller_devices")

local max = 50 * 1024
core.register_node("sbz_luacontroller_devices:formspec_screen", {
    description = S("Formspec Screen"),
    info_extra = (S("Max formspec size: %skb")):format(max / 1024),
    tiles = {
        "luac_formspec_screen.png",
        "luac_formspec_screen_back.png",
        "luac_formspec_screen_side.png",
        "luac_formspec_screen_side.png",
        "luac_formspec_screen_side.png",
        "luac_formspec_screen_side.png",
    },
    drawtype = "nodebox",
    node_box = {
        type = "fixed",
        fixed = { -0.5, -8 / 16, -0.5, 0.5, -3 / 16, 0.5 },
    },
    paramtype2 = "wallmounted",
    paramtype = "light",
    light_source = 5,
    groups = {
        matter = 1,
        ui_luacs = 1,
        public = 1,
    },
    _luacomm_receive = function(pos, msg, from_pos)
        if type(msg) ~= "string" then return end
        if #msg > max then return end
        if sbz_luacs.handle_subscribe(pos, msg, from_pos) then return end
        if sbz_luacs.handle_protect(pos, msg) then return end

        core.get_meta(pos):set_string("formspec", msg)
    end,
    on_receive_fields = function(pos, _, fields, sender)
        local meta = core.get_meta(pos)
        local sender_name = sender:get_player_name()

        if meta:get_int("protected") == 1 and core.is_protected(pos, sender_name) then
            core.record_protection_violation(pos, sender_name)
            return
        end

        local subscribed = sbz_luacs.get_subscribed(pos)
        if not subscribed then return end

        fields.sender = sender_name

        sbz_luacs.send_luacomm_message(subscribed, fields, pos)
    end,
})

do
    local Formspec_Screen = "sbz_luacontroller_devices:formspec_screen"
    local Lu = "sbz_resources:luanium"
    local MB = "sbz_resources:matter_blob"
    local MM = "sbz_resources:luanium_memory"
    core.register_craft({
        output = Formspec_Screen,
        recipe = {
            { "", Lu, "" },
            { Lu, MB, Lu },
            { "", MM, "" },
        },
    })
end
