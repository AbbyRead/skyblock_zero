local BLUE = "#0080ffff"

core.register_on_mods_loaded(function()
    for name, def in pairs(core.registered_items) do
        local mod = def.mod_origin
        if def.description and def.description ~= "" and mod and mod ~= "??" then
            local display_name = sbz_api.modname[mod]
            core.override_item(name, {
                description = def.description .. "\n" ..
                    core.colorize(BLUE, display_name),
            })
            if not display_name then
                core.log("warn", "[where_from] Mod " .. mod .. " does not have a display name.")
            end
        end
    end
end)