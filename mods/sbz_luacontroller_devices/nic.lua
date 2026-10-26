local S = core.get_translator("sbz_luacontroller_devices")

---@type core.HTTPApiTable
local http = ...

-- i rewrote it so it no longer uses code from digistuff
-- but the thing that directly inspired this is at https://github.com/mt-mods/digistuff/blob/master/nic.lua for those curious

local settings = core.settings
local is_priv_locked = settings:get_bool("sbz_nic_priv_locked", true)

-- formerly known as nic
core.register_node("sbz_luacontroller_devices:nic", {
    description = S("HTTP Interface Controller"),
    info_extra = {
        S("Allows the luacontroller to make HTTP requests."),
        "<Server setting> Priv Locked: " .. (is_priv_locked and "yes" or "no"),
    },

    groups = { cracky = 3, matter = 1, ui_luacs = 1 },
    -- sounds = sbz_api.sounds.machine(),
    is_ground_content = false,
    tiles = {
        "luac_http_top.png",
        "luac_http_bottom.png",
        "luac_http_side.png",
        "luac_http_side.png",
        "luac_http_side.png",
        "luac_http_side.png",
    },
    drawtype = "nodebox",
    node_box = {
        type = "fixed",
        fixed = {
            { -0.5, -0.5, -0.5, 0.5, -0.3125, 0.5 },
            { -0.4375, -0.5, 0.3125, -0.3125, 0.4375, 0.4375 },
            { -0.4375, -0.5, -0.4375, -0.3125, 0.4375, -0.3125 },
            { 0.3125, -0.5, -0.4375, 0.4375, 0.4375, -0.3125 },
            { 0.3125, -0.5, 0.3125, 0.4375, 0.4375, 0.4375 },
            { -0.5, 0.3125, 0.25, -0.25, 0.5, 0.5 },
            { 0.25, 0.3125, 0.25, 0.5, 0.5, 0.5 },
            { 0.25, 0.3125, -0.5, 0.5, 0.5, -0.25 },
            { -0.5, 0.3125, -0.5, -0.25, 0.5, -0.25 },
        },
    },
    paramtype = "light",
    sunlight_propagates = true,

    ---@param placer core.PlayerRef
    after_place_node = function(pos, placer, stack, pointed)
        if is_priv_locked then -- not perfect priv locking but whatever im sure it wont matter
            if core.check_player_privs(placer, "nic_user") == false then
                core.remove_node(pos)
                core.chat_send_player(placer:get_player_name(), S("You don't have the @1 priv!", "nic_user"))
            end
        end
    end,

    _luacomm_receive = function(pos, msg, from_pos)
        if type(msg) ~= "table" then return end
        if type(msg.url) ~= "string" then return end
        msg.method = msg.method or "GET"
        if type(msg.method) ~= "string" then return end
        if
            msg.method ~= "GET"
            and msg.method ~= "HEAD"
            and msg.method ~= "POST"
            and msg.method ~= "PUT"
            and msg.method ~= "PATCH"
            and msg.method ~= "DELETE"
        then
            return
        end
        if msg.data ~= nil and (type(msg.data) ~= "table" and type(msg.data) ~= "string") then return end

        http.fetch({
            url = msg.url,
            method = msg.method,
            data = msg.data,
            -- user_agent = "", -- Keep the default luanti one
            extra_headers = msg.extra_headers,
        }, function(response)
            sbz_luacs.send_luacomm_message(from_pos, response, pos)
        end)
    end,
})

do -- NIC recipe scope
    local NIC = "sbz_luacontroller_devices:nic"
    local WC = "sbz_resources:warp_crystal"
    local Ch = "sbz_resources:lua_chip"
    local LM = "sbz_resources:luanium_memory"
    core.register_craft({
        output = NIC,
        recipe = {
            { WC, WC, WC },
            { Ch, Ch, Ch },
            { LM, LM, LM },
        },
    })
end

-- Only exists when the HTTP API is available, like the node itself.
core.register_alias("sbz_logic_devices:nic", "sbz_luacontroller_devices:nic")
