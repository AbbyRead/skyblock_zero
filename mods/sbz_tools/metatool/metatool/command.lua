local S = core.get_translator("metatool")
metatool.chat = {}

metatool.chat.register_command = function(cmd, params, description, privs, minarg, maxarg, helpfn, mainfn)
    core.log("verbose", string.format("Metatool registering chat command /%s", cmd))
    core.register_chatcommand(cmd, {
        params = params,
        description = description,
        privs = privs,
        func = function(name, param)
            if not param or param == "" then
                return helpfn(name)
            else
                local params_iterator = string.gmatch(param, "%S+")
                local params_list = {}
                for value in params_iterator do
                    table.insert(params_list, value)
                end
                if #params_list >= minarg and #params_list <= maxarg then
                    return mainfn(name, params_list)
                else
                    core.chat_send_player(name, S("Invalid command parameters: @1", table.concat(params_list, " ")))
                end
            end
        end,
    })
end

local metatool_privileged_give = function(name, params)
    local toolname = metatool.transform_tool_name(params[1])
    local tooldef = metatool.privileged_tools[toolname]
    local count = 1
    if not tooldef then
        core.chat_send_player(name, S("Tool not available: @1", toolname))
        return
    end
    if #params > 1 then
        local given = tonumber(params[2])
        if not given or math.floor(given) ~= given or given < 1 or given > 99 then
            core.chat_send_player(name, S("Tool count must be between @1 and @2.", 1, 99))
            return
        end
        count = given
    end
    local player = core.get_player_by_name(name)
    if not player then return end
    if not core.check_player_privs(player, tooldef.privs) then
        core.chat_send_player(name, S("Tool not available: @1", toolname))
        return
    end
    local inv = player:get_inventory()
    local stack = ItemStack(string.format("%s %d", tooldef.itemname, count))
    if inv:room_for_item("main", stack) then
        inv:add_item("main", stack)
        core.chat_send_player(name, S("@1 @2 added to inventory.", count, tooldef.itemname))
        return true
    else
        core.chat_send_player(name, S("Not enough inventory space for @1.", tooldef.itemname))
        return true
    end
end

local metatool_privileged_list = function(name)
    local player = core.get_player_by_name(name)
    local available_tools = {}
    for toolname, tooldef in pairs(metatool.privileged_tools) do
        if metatool.check_privs(player, tooldef.privs) then table.insert(available_tools, toolname) end
    end
    core.chat_send_player(name, S("Available tools: @1", table.concat(available_tools, ", ")))
    return true
end

metatool.chat.register_command_give = function()
    if not core.registered_chatcommands["metatool:give"] then
        metatool.chat.register_command(
            "metatool:give",
            "[<" .. S("tool name") .. "> [<" .. S("amount") .. ">]]",
            S("Add tool to your inventory"),
            nil,
            1,
            2,
            metatool_privileged_list,
            metatool_privileged_give
        )
    end
end
