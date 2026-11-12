local S = core.get_translator("sbz_base")
---@type table<string, boolean> Player name -> true when the HUD is disabled.
sbz_api.disabled_areas_hud = {}

core.register_chatcommand("toggle_areas_hud", {
    description = S(
        "Enables/Disables the areas hud. (Those are the areas that you see in your HUD when you enter a protected area.)"
    ),

    func = function(name)
        sbz_api.disabled_areas_hud[name] = not sbz_api.disabled_areas_hud[name]
        local status = sbz_api.disabled_areas_hud[name]
        if not status then
            return true, S("Enabled the area HUD.")
        else
            return true, S("Disabled the area HUD.")
        end
    end,
})
