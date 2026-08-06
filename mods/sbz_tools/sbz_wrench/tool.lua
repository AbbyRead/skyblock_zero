local S = wrench.translator

local tool_uses = tonumber(core.settings:get("wrench.tool_uses")) or 100

core.register_tool("sbz_wrench:wrench", {
    description = S("Node Preserver"),
    info_extra = S("From the mt-mods/wrench mod!"),
    inventory_image = "node_preserver.png",
    on_use = function(stack, player, pointed)
        if not player or not pointed or not pointed.under then return end
        local picked_up, err_msg = wrench.pickup_node(pointed.under, player)
        if not picked_up then
            if err_msg then
                local name = player:get_player_name()
                core.chat_send_player(name, err_msg)
            end
            return
        end
        if tool_uses > 0 then stack:add_wear(65535 / tool_uses) end
        return stack
    end,
})

do -- Node Preserver recipe scope
    local Node_Preserver = "sbz_wrench:wrench"
    local Ph = "sbz_resources:phlogiston"
    local RA = "sbz_resources:robotic_arm"
    core.register_craft({
        output = Node_Preserver,
        recipe = {
            { Ph },
            { RA },
        },
    })
end
