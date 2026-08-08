local S = core.get_translator("sbz_abyss")
local E = core.formspec_escape

core.register_tool("sbz_abyss:delete_wand", {
    description = S("Delete Wand"),
    info_extra = S("Punch a container to delete it"),
    inventory_image = "delete_wand.png",
    stack_max = 1,
    groups = { disable_repair = 1, not_in_creative_inventory = 1 },
    on_use = function(itemstack, user, pointed_thing)
        if not user or user.is_fake_player then return itemstack end
        local name = user:get_player_name()
        if pointed_thing.type == "node" then
            local meta = core.get_meta(pointed_thing.under)
            if meta:get_int("linked") ~= 1 then
                core.chat_send_player(name, S("Error: not a valid realm"))
                return
            end
            local id = meta:get_int("id")
            if id ~= nil then
                core.chat_send_player(name, S("Deleting realm #") .. tostring(id))
                sbz_realms.reset_realm(id)
            end
        end
    end,
})
