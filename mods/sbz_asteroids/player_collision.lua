--- Checking player collision is more efficient than having every asteroid
--- check for nearby players.
local function asteroid_player_collision()
    for _, ref in pairs(core.get_connected_players()) do
        for obj in core.objects_inside_radius(ref:get_pos(), sbz_asteroids.config.player_collision.radius) do
            local lt = obj:get_luaentity()

            if lt and (lt.name == "sbz_asteroids:asteroid" or lt.name == "sbz_meteorites:meteorite") then
                ---@cast lt sbz.Asteroid
                lt:explode()
            end
        end
    end
end

core.register_globalstep(asteroid_player_collision)
