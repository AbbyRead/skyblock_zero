local asteroid_types = sbz_asteroids.asteroid_types
local asteroid_explode = sbz_asteroids.explode

local function get_nearby_player(pos)
    for _, obj in ipairs(core.get_objects_inside_radius(pos, sbz_asteroids.config.targeting.player_search_radius)) do
        if obj:is_player() then return obj end
    end
end

local asteroid_def = {
    initial_properties = {
        visual = "cube",
        visual_size = sbz_asteroids.config.entity.visual_size,
        automatic_rotate = sbz_asteroids.config.entity.automatic_rotate,
        glow = sbz_asteroids.config.entity.glow,
        selectionbox = sbz_asteroids.config.entity.selectionbox,
        physical = sbz_asteroids.config.entity.physical, -- So they enter unloaded chunks properly.
    },

    ---@param self sbz.Asteroid
    on_activate = function(self, staticdata, dtime)
        if dtime and dtime > sbz_asteroids.config.spawn.max_unloaded_time then
            self.object:remove()
            return
        end

        self.object:set_rotation(
            vector.new(
                math.random() * sbz_asteroids.config.spawn.rotation_scale.x,
                math.random() * sbz_asteroids.config.spawn.rotation_scale.y,
                math.random() * sbz_asteroids.config.spawn.rotation_scale.z
            ) * math.pi
        )

        -- Asteroid type is randomized only on initial spawn.
        -- Restored and manually summoned asteroids keep their assigned type.
        if staticdata and staticdata ~= "" then
            -- Not new, just unpack staticdata.
            self.type = staticdata
        else
            -- New entity, initialise stuff.
            local pos = self.object:get_pos()
            self.type = asteroid_types.random(pos)

            local offset_range = sbz_asteroids.config.spawn
            local offset = vector.new(
                math.random(offset_range.target_offset_min, offset_range.target_offset_max),
                math.random(offset_range.target_offset_min, offset_range.target_offset_max),
                math.random(offset_range.target_offset_min, offset_range.target_offset_max)
            )

            local target = get_nearby_player(pos)

            if not target then
                self.object:remove()
                return
            end

            self.object:set_velocity(
                sbz_asteroids.config.spawn.initial_speed * vector.normalize(target:get_pos() - pos + offset)
            )
        end

        local texture = self.type .. ".png^asteroid.png"

        self.object:set_properties({
            textures = {
                texture,
                texture,
                texture,
                texture,
                texture,
                texture,
            },
        })

        self.object:set_armor_groups({ immortal = 1 })

        local sound_config = sbz_asteroids.config.sounds.flight
        self.sound = core.sound_play({
            name = sound_config.name,
            gain = sound_config.gain,
            fade = sound_config.fade,
        }, {
            object = self.object,
            max_hear_distance = sound_config.max_hear_distance,
            loop = true,
        })

        self.waypoint = nil
        self.time_since = 100
    end,

    ---@param self sbz.Asteroid
    on_deactivate = function(self)
        if not self.type then return end

        if self.sound then core.sound_fade(self.sound, 0.1, 0) end

        if self.waypoint then sbz_api.remove_waypoint(self.waypoint) end
    end,

    ---@param self sbz.Asteroid
    get_staticdata = function(self)
        return self.type
    end,

    ---@param self sbz.Asteroid
    explode = function(self, pos)
        pos = pos or self.object:get_pos()

        asteroid_explode(pos:round(), self.type)

        local sound_config = sbz_asteroids.config.sounds.explosion
        core.sound_play({
            name = sound_config.name,
            gain = sound_config.gain,
        }, {
            pos = pos,
            max_hear_distance = sound_config.max_hear_distance,
        })

        self.object:remove()
    end,

    ---@param self sbz.Asteroid
    decelerate = function(self, dvel)
        local initvel = self.object:get_velocity()
        local velmag = initvel:length()

        if velmag <= dvel then
            self.object:set_velocity(vector.zero())
            return
        end

        self.object:add_velocity(initvel * (-dvel / velmag))
    end,

    ---@param self sbz.Asteroid
    check_node = function(self, pos, decelmul, explosionpos)
        local nodename = core.get_node(pos).name

        if nodename == "ignore" or nodename == "air" then return false end

        if core.get_item_group(nodename, "asteroid_clip") == 0 then
            local def = core.registered_nodes[nodename]

            -- Unknown nodes are solid, like in the engine.
            if not def then
                self:explode(explosionpos)
                return true
            end

            if (def.liquidtype ~= "none") or def.liquid_move_physics then
                self:decelerate(
                    (def.move_resistance or def.liquid_viscosity)
                        * sbz_asteroids.config.flight.liquid_resistance_factor
                )
                return false
            end

            if def.air_equivalent then return false end

            if not (def.walkable or def.climbable) then return false end

            if core.get_item_group(nodename, "asteroid_noclip") > 0 then return false end
        end

        -- Colliding with something, should explode.
        self:explode(explosionpos)
        return true
    end,

    ---@param self sbz.Asteroid
    on_step = function(self, dtime)
        if not self.type then return end

        local object = self.object
        local pos = object:get_pos()
        local check_radius = sbz_asteroids.config.flight.node_check_radius

        for x = -check_radius, check_radius do
            for y = -check_radius, check_radius do
                for z = -check_radius, check_radius do
                    if self:check_node(pos:offset(x, y, z), 1) then return end
                end
            end
        end

        local dpos = object:get_velocity() * dtime
        local raycast = core.raycast(pos - dpos, pos + dpos, false, true)

        for pointed in raycast do
            if pointed.type == "node" then
                if self:check_node(pointed.under, dpos:length(), pointed.above) then return end
            end
        end

        -- Trail particles. The stopping-moving bug seems to be caused by
        -- asteroids hitting unloaded chunks.
        local trail_config = sbz_asteroids.config.flight.trail
        local diag = trail_config.bounds

        core.add_particlespawner({
            time = dtime,
            amount = 1,
            pos = {
                min = pos - diag,
                max = pos + diag,
            },
            vel = {
                min = -trail_config.velocity_range * diag,
                max = trail_config.velocity_range * diag,
            },
            drag = trail_config.drag,
            glow = trail_config.glow,
            exptime = trail_config.exptime,
            size = trail_config.size,
            texture = "asteroid_trail_" .. self.type .. ".png",
            animation = {
                type = "vertical_frames",
                aspect_width = 4,
                aspect_height = 4,
                length = -1,
            },
        })

        self.time_since = (self.time_since or 0) + dtime

        if self.waypoint and self.time_since >= sbz_asteroids.config.waypoint.remove_after then
            sbz_api.remove_waypoint(self.waypoint)
            self.waypoint = nil
        end

        sbz_api.move_waypoint(self.waypoint, pos)
    end,

    ---@param self sbz.Asteroid
    show_waypoint = function(self)
        if not self.waypoint then
            self.waypoint = sbz_api.set_waypoint(self.object:get_pos(), {
                name = "",
                dist = sbz_asteroids.config.waypoint.distance,
                image = sbz_asteroids.config.waypoint.image,
            })
        end

        self.time_since = 0
    end,
}
core.register_entity("sbz_asteroids:asteroid", table.copy(asteroid_def))
core.register_entity(":sbz_meteorites:meteorite", table.copy(asteroid_def)) -- Prevent error messages in existing games due to rename
