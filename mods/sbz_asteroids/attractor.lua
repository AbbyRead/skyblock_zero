local S = core.get_translator("sbz_asteroids")
local config = sbz_asteroids.config.attractor

local ATTRACTOR = "sbz_asteroids:gravitational_attractor"
local REPULSOR = "sbz_asteroids:gravitational_repulsor"
local ENTITY = "sbz_asteroids:gravitational_attractor_entity"
local EFFECT_ID = "sbz_asteroids:attracted"

playereffects.register_effect_type("attracted", "Attracted", "fx_attracted.png", {
    "speed",
    "gravity",
}, function(player)
    unlock_achievement(player:get_player_name(), "qid_secret_attracted")
    player_monoids.gravity:add_change(player, 0, EFFECT_ID)
    player_monoids.speed:add_change(player, 0, EFFECT_ID)
end, function(_, player)
    player_monoids.gravity:del_change(player, EFFECT_ID)
    player_monoids.speed:del_change(player, EFFECT_ID)
end, false, true)

---@param from vector
---@param to vector
---@return vector
local function get_attraction(from, to)
    local dir = to - from
    local length = vector.length(dir)
    if length == 0 then return vector.zero() end

    return vector.normalize(dir) * length ^ -2
end

---@param obj ObjectRef
---@return number? magnitude Nil if the object is unaffected.
local function get_magnitude(obj)
    if obj:is_player() then
        if playereffects.has_effect_type(obj:get_player_name(), "immune") then return nil end

        local wielded = obj:get_wielded_item()
        if wielded:is_empty() then return nil end

        local attraction = (wielded:get_definition().groups or {}).attraction
        if not attraction then return nil end

        playereffects.apply_effect_type("attracted", config.effect_duration, obj)
        return attraction * wielded:get_count()
    end

    if sbz_asteroids.get_asteroid(obj) then return config.default_magnitude end
end

---@param pos vector Attractor position.
---@param obj ObjectRef Attracted object.
---@param sign 1|-1
local function spawn_attraction_particles(pos, obj, sign)
    local obj_pos = obj:get_pos()

    core.add_particlespawner({
        time = 1,
        amount = math.floor(vector.distance(pos, obj_pos) / 2),
        exptime = 2,
        size = { min = 2, max = 4 },
        drag = 3,
        pos = { min = pos, max = obj_pos },
        texture = "asteroid_trail_emitter.png"
            .. (sign < 0 and "^[colorize:#ffcccc:alpha" or "^[colorize:#888888:alpha"),
        animation = { type = "vertical_frames", aspect_width = 4, aspect_height = 4, length = -1 },
        glow = 7,
        attract = {
            kind = "line",
            origin = vector.zero(),
            origin_attached = obj,
            direction = pos - obj_pos,
            strength = 3,
            die_on_contact = false,
        },
    })
end

---@param pos vector Attractor position.
---@param dtime number
---@param sign 1|-1
---@param show_particles? boolean
local function attract(pos, dtime, sign, show_particles)
    for _, obj in ipairs(core.get_objects_inside_radius(pos, config.radius)) do
        local magnitude = get_magnitude(obj)

        if magnitude then
            obj:add_velocity(sign * dtime * get_attraction(obj:get_pos(), pos) * magnitude)
            if show_particles then spawn_attraction_particles(pos, obj, sign) end
        end
    end
end

sbz_asteroids.get_attraction = get_attraction
sbz_asteroids.attract = attract

---@deprecated
sbz_api.get_attraction = get_attraction -- backward compatibility alias
---@deprecated
sbz_api.attract_asteroids = attract -- backward compatibility alias

core.register_entity(ENTITY, {
    initial_properties = {
        visual = "cube",
        visual_size = { x = 0.5, y = 0.5 },
        automatic_rotate = 0.2,
        glow = 14,
        physical = false,
        pointable = false,
    },

    ---@param self sbz.AttractorEntity
    on_activate = function(self)
        local node_name = core.get_node(vector.round(self.object:get_pos())).name

        -- Asteroid explosions would otherwise knock it back and kill it.
        self.object:set_armor_groups({ no_move = 1 })

        if node_name == ATTRACTOR then
            self.type = 1
        elseif node_name == REPULSOR then
            self.type = -1
        else
            self.object:remove()
            return
        end

        local texture = self.type < 0 and "neutronium.png^[invert:rgb" or "neutronium.png"
        self.object:set_properties({ textures = { texture, texture, texture, texture, texture, texture } })
        self.object:set_rotation(vector.new(math.random() * 2, math.random(), math.random() * 2) * math.pi)
        self.particle_timer = 0
    end,

    ---@param self sbz.AttractorEntity
    on_step = function(self, dtime)
        local pos = self.object:get_pos()
        local node_name = core.get_node(vector.round(pos)).name

        if node_name ~= ATTRACTOR and node_name ~= REPULSOR then
            self.object:remove()
            return
        end

        self.particle_timer = (self.particle_timer or 0) + dtime
        local show_particles = self.particle_timer > config.particle_interval
        if show_particles then self.particle_timer = 0 end

        attract(pos, dtime, self.type, show_particles)
    end,
})

-- Replace objects saved under the pre-rename name with current ones.
core.register_entity(":sbz_meteorites:gravitational_attractor_entity", {
    initial_properties = { physical = false, pointable = false, static_save = false },

    on_activate = function(self)
        local pos = vector.round(self.object:get_pos())
        self.object:remove()

        core.after(0, function()
            local node_name = core.get_node(pos).name
            if node_name ~= ATTRACTOR and node_name ~= REPULSOR then return end

            for _, obj in ipairs(core.get_objects_inside_radius(pos, 0.5)) do
                local entity = obj:get_luaentity()
                if entity and entity.name == ENTITY then return end
            end

            core.add_entity(pos, ENTITY)
        end)
    end,
})

---@param name string
---@param description string
---@param texture string
---@param invert boolean
---@param groups table<string, number>
local function register_field_node(name, description, texture, invert, groups)
    local image = texture
        .. "^(([combine:32x32:8,8=neutronium.png)"
        .. (invert and "^[invert:rgb" or "")
        .. "^[resize:16x16)"

    core.register_node(name, {
        ui_category = "machines",
        description = description,
        drawtype = "glasslike",
        tiles = { texture },
        inventory_image = image,
        wield_image = image,
        paramtype = "light",
        sunlight_propagates = true,
        light_source = 7,
        groups = groups,
        on_construct = function(pos)
            core.add_entity(pos, ENTITY)
        end,
        sounds = sbz_audio.glass(),
    })
end

register_field_node(
    ATTRACTOR,
    S("Gravitational Attractor"),
    "gravitational_attractor.png",
    false,
    { gravity = 100, matter = 1, cracky = 3, charged = 1, attraction = 512 }
)

register_field_node(
    REPULSOR,
    S("Gravitational Repulsor"),
    "gravitational_repulsor.png",
    true,
    { antigravity = 1, antimatter = 1, cracky = 3, charged = 1, attraction = -512 }
)

do -- Gravitational Attractor and Repulsor recipes
    local MB = "sbz_resources:matter_blob"
    local AB = "sbz_resources:antimatter_blob"
    local Ne = "sbz_asteroids:neutronium"
    local AN = "sbz_asteroids:antineutronium"

    core.register_craft({
        output = ATTRACTOR,
        recipe = {
            { MB, "", MB },
            { "", Ne, "" },
            { MB, "", MB },
        },
    })

    core.register_craft({
        output = REPULSOR,
        recipe = {
            { AB, "", AB },
            { "", AN, "" },
            { AB, "", AB },
        },
    })
end

-- Re-create the entity of a moved node.
mesecon.register_on_mvps_move(function(moved)
    for _, moved_node in ipairs(moved) do
        if moved_node.name == REPULSOR or moved_node.name == ATTRACTOR then
            core.registered_nodes[moved_node.name].on_construct(moved_node.pos)
        end
    end
end)

-- Restore entities that disappeared.
core.register_lbm({
    label = S("Restore entities of asteroid repulsors/attractors"),
    name = "sbz_asteroids:restore_attractors_repulsors",
    nodenames = { ATTRACTOR, REPULSOR },
    run_at_every_load = true,
    action = function(pos)
        local _ = sbz_api.get_or_load_node(pos)

        ---@type ObjectRef[]
        local existing = {}
        for _, obj in ipairs(core.get_objects_inside_radius(pos, 0.5)) do
            local entity = obj:get_luaentity()
            if entity and entity.name == ENTITY then existing[#existing + 1] = obj end
        end

        if #existing == 1 then return end

        for _, obj in ipairs(existing) do
            obj:remove()
        end

        core.add_entity(pos, ENTITY)
    end,
})
