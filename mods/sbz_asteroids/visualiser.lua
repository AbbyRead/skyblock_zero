local S = core.get_translator("sbz_asteroids")
local config = sbz_asteroids.config.radar

---@class sbz.RadarScan
---@field players string[]
---@field asteroids sbz.Asteroid[]
---@field attractors vector[]
---@field repulsors vector[]

---@param radar_pos vector
---@return sbz.RadarScan
local function scan(radar_pos)
    local result = { players = {}, asteroids = {}, attractors = {}, repulsors = {} }

    for _, obj in ipairs(core.get_objects_inside_radius(radar_pos, config.scan_radius)) do
        if obj:is_player() then
            table.insert(result.players, obj:get_player_name())
        else
            local asteroid = sbz_asteroids.get_asteroid(obj)
            local entity = obj:get_luaentity() --[[@as sbz.AttractorEntity?]]

            if asteroid then
                table.insert(result.asteroids, asteroid)
            elseif entity and entity.name == "sbz_asteroids:gravitational_attractor_entity" then
                table.insert(entity.type < 0 and result.repulsors or result.attractors, vector.round(obj:get_pos()))
            end
        end
    end

    return result
end

---Simulate the flight of a asteroid and show it to the players.
---@param asteroid sbz.Asteroid
---@param scan_result sbz.RadarScan
local function show_trajectory(asteroid, scan_result)
    local pos = asteroid.object:get_pos()
    local vel = asteroid.object:get_velocity()
    local steps = sbz_api.server_optimizations and config.trail_steps_optimised or config.trail_steps

    for _ = 1, steps do
        pos = pos + vel * config.trail_step_time

        for _, attractor in ipairs(scan_result.attractors) do
            vel = vel + config.field_strength * sbz_asteroids.get_attraction(pos, attractor)
        end
        for _, repulsor in ipairs(scan_result.repulsors) do
            vel = vel - config.field_strength * sbz_asteroids.get_attraction(pos, repulsor)
        end

        local def = core.registered_nodes[core.get_node(vector.round(pos)).name]
        local collides = def ~= nil and def.walkable == true

        for _, player in ipairs(scan_result.players) do
            core.add_particle({
                pos = pos,
                expiration_time = 1,
                size = collides and 50 or 10,
                texture = "visualiser_trail.png",
                animation = { type = "vertical_frames", aspect_width = 8, aspect_height = 8, length = 0.2 },
                glow = 14,
                playername = player,
            })
        end

        if collides then break end
    end
end

sbz_api.register_machine("sbz_asteroids:asteroid_radar", {
    disallow_pipeworks = true,
    description = S("Asteroid Radar"),
    info_extra = S(
        "Detects if asteroids are nearby. Uses @1Cj if there aren't, uses @2Cj if there are.",
        config.idle_power,
        config.alert_power
    ),
    drawtype = "mesh",
    paramtype = "light",
    mesh = "asteroid_radar.obj",
    tiles = { "asteroid_radar.png" },
    collision_box = {
        type = "fixed",
        fixed = { -0.5, -0.5, -0.5, 0.5, 0.25, 0.5 },
    },
    selection_box = {
        type = "fixed",
        fixed = { -0.5, -0.5, -0.5, 0.5, 0.25, 0.5 },
    },
    groups = { matter = 1 },
    power_needed = config.alert_power,
    on_construct = function(pos)
        core.sound_play({ name = "machine_build" }, { pos = pos })
    end,
    action = function(radar_pos)
        local scan_result = scan(radar_pos)

        if #scan_result.asteroids == 0 then return config.idle_power end

        core.add_particle({
            pos = radar_pos + vector.new(0, 1.5, 0),
            expiration_time = 1,
            size = 10,
            texture = "antenna.png",
            animation = { type = "vertical_frames", aspect_width = 18, aspect_height = 18, length = 0.5 },
            glow = 14,
        })

        core.sound_play({ name = config.alarm.name, gain = config.alarm.gain }, {
            pos = radar_pos,
            max_hear_distance = config.alarm.max_hear_distance,
        })

        for _, asteroid in ipairs(scan_result.asteroids) do
            -- Legacy asteroid entities have no waypoint support.
            if asteroid.show_waypoint then asteroid:show_waypoint() end
            show_trajectory(asteroid, scan_result)
        end

        return config.alert_power
    end,
})

do -- Asteroid Radar recipe
    local TA = "sbz_chem:titanium_alloy_ingot"
    local RM = "sbz_resources:reinforced_matter"
    local PC = "sbz_resources:prediction_circuit"

    core.register_craft({
        output = "sbz_asteroids:asteroid_radar",
        recipe = {
            { "", TA, "" },
            { "", TA, "" },
            { RM, PC, RM },
        },
    })
end
