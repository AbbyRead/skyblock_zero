local S = core.get_translator("sbz_luacontroller_devices")

sbz_api._luacomm_message_bus_store = {}
core.register_node("sbz_luacontroller_devices:message_bus", {
    description = S("Message Bus"),
    info_extra = {
        S("Allows the luacontroller to send messages on a bus."),
    },

    groups = { cracky = 3, matter = 1, ui_luacs = 1 },
    tiles = {
        "luac_gpu_bottom.png",
        "luac_gpu_bottom.png",
        "message_bus.png",
        "message_bus.png",
        "message_bus.png",
        "message_bus.png",
    },
    _luacomm_receive = function(pos, msg, from_pos)
        if type(msg) ~= "table" then
            return
        end

        if type(msg.channel) ~= "string" then
            return
        end

        local channel = msg.channel
        local permissions = nil

        -- Private channel format:
        -- @user1%user2#user3:channel_name
        local access, private_channel = channel:match("^([^:]+):(.+)$")

        if access and private_channel then
            channel = private_channel
            permissions = {}

            for permission, username in access:gmatch("([@%%#])([^@%%#]+)") do
                username = username:match("^%s*(.-)%s*$")

                if username ~= "" then
                    permissions[username] = permissions[username] or {
                        read = false,
                        write = false,
                    }

                    if permission == "@" then
                        permissions[username].read = true
                        permissions[username].write = true
                    elseif permission == "%" then
                        permissions[username].read = true
                    elseif permission == "#" then
                        permissions[username].write = true
                    end
                end
            end
        end

        local sender = core.get_meta(from_pos):get_string("owner")

        -- Channels without ":" are public.
        -- Private channels require the sender to be listed.
        local can_read = true
        local can_write = true

        if permissions then
            local user_permissions = permissions[sender]

            if not user_permissions then
                return
            end

            can_read = user_permissions.read
            can_write = user_permissions.write
        end

        if msg.type == "read" then
            if not can_read then
                return
            end

            sbz_luacs.send_luacomm_message(
                from_pos,
                sbz_api._luacomm_message_bus_store[channel],
                pos
            )

        elseif msg.type == "write" then
            if not can_write then
                return
            end

            sbz_api._luacomm_message_bus_store[channel] = {
                from_pos = from_pos,
                from = sender,
                data = msg.data,
            }
        end
    end
})

do -- MB recipe scope
    local MB = "sbz_luacontroller_devices:nic"
    local WC = "sbz_resources:warp_crystal"
    local Ch = "sbz_resources:lua_chip"
    local LM = "sbz_resources:luanium_memory"
    core.register_craft({
        output = MB,
        recipe = {
            { LM, WC, LM },
            { Ch, Ch, Ch },
            { LM, LM, LM },
        },
    })
end
