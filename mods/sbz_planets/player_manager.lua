local S = core.get_translator("sbz_planets")

local area = vector.new(80, 80, 80)
local timer = 0
local timer_max = 2

core.register_globalstep(function(dtime)
    timer = timer + dtime
    if timer >= timer_max then
        timer = 0
        local players = core.get_connected_players()
        for _, v in pairs(players) do
            local pos = v:get_pos()
            local planets = sbz_api.planets.area:get_areas_in_area(pos - area, pos + area, true, true, true)

            local _, planet = next(planets)
            if planet then -- Translates to: If the amount of planets that the player is inside of isn't zero
                local data = assert(
                    core.deserialize(planet.data) --[[@as sbz_planets.Data?]],
                    "Something went horribly wrong"
                )
                local type = data[1]
                local type_def = sbz_api.planets.types[type]
                if type_def.light and not sbz_api.forced_light[v:get_player_name()] then
                    player_monoids.light:add_change(v, type_def.light / 14, "sbz_planets:light")
                end

                if type_def.invert_chance then -- Anticolorium planets! yey
                    local should_invert = data[2] % type_def.invert_chance == 0
                    if should_invert then player_monoids.saturation:add_change(v, -1, "sbz_planets:saturation") end
                    unlock_achievement(v:get_player_name(), "qid_secret_anticolorium_planets")
                end
            else
                if not sbz_api.forced_light[v:get_player_name()] then player_monoids.light:del_change(v, "sbz_planets:light") end
                player_monoids.saturation:del_change(v, "sbz_planets:saturation")
            end
        end
    end
end)
