local viewer = dofile(core.get_modpath("flow_docs_examples") .. "/viewer.lua")

core.register_chatcommand("fd", {
    description = "Page through the code examples from flow's docs",
    params = "[<number> | <id> | <search text> | reload | list]",
    privs = {server = true},
    func = function(name, param)
        local player = core.get_player_by_name(name)
        if not player then
            return false, "Player not found."
        end
        if param:trim() == "list" then
            return true, "Wrote " .. viewer.write_index()
        end
        return viewer.open(player, param)
    end,
})

core.register_on_mods_loaded(function()
    viewer.reload()
end)
