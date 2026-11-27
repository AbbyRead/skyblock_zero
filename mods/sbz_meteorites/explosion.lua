local meteorite_types = sbz_meteorites.meteorite_types
-- Meteorites fly through liquids, so let the rock replace them too,
-- otherwise nothing forms under water.
local function can_form_in(pos)
    if is_air(pos) then return true end

    local def = core.registered_nodes[core.get_node(pos).name]
    return def ~= nil and def.liquidtype ~= "none"
end

local function meteorite_explode(pos, meteorite_type)
    local explosion_config = sbz_meteorites.config.explosion
    local type_def = meteorite_types.get(meteorite_type)

    -- Breaking nodes.
    sbz_api.explode(
        pos,
        explosion_config.radius,
        explosion_config.strength,
        explosion_config.blast_option,
        ".meteorite"
    )

    -- Placing nodes.
    local protected = core.is_protected(pos, ".meteorite")

    if not protected and can_form_in(pos) then
        core.set_node(pos, {
            name = type_def.core or explosion_config.default_core_node,
        })
    end

    if not protected then
        for _ = 1, explosion_config.replacement_attempts do
            local new_pos = pos + vector.new(math.random(-1, 1), math.random(-1, 1), math.random(-1, 1))

            if can_form_in(new_pos) then
                core.set_node(new_pos, {
                    name = type_def[math.random(1, #type_def)],
                })
            end
        end
    end

    -- Knockback.
    for _, obj in ipairs(core.get_objects_inside_radius(pos, explosion_config.knockback_radius)) do
        if obj:is_player() then
            local dir = obj:get_pos() - pos

            obj:add_velocity(
                (vector.normalize(dir) + vector.new(0, explosion_config.knockback_upward_bias, 0))
                    * explosion_config.knockback_strength
                    * (explosion_config.knockback_radius - vector.length(dir))
            )
        end
    end

    -- Particle effects.
    local particle_config = explosion_config.particle_spawner
    local effect_divisor = protected and explosion_config.protected_effect_divisor or 1

    local texture = "meteorite_trail_" .. meteorite_type .. ".png"

    core.add_particlespawner({
        time = particle_config.time,
        amount = particle_config.amount / effect_divisor,
        pos = pos,
        radius = particle_config.radius,
        drag = particle_config.drag,
        glow = particle_config.glow,
        exptime = particle_config.exptime,
        size = particle_config.size,
        texture = texture,
        animation = {
            type = "vertical_frames",
            aspect_width = 4,
            aspect_height = 4,
            length = -1,
        },
        attract = {
            kind = "point",
            origin = pos,
            strength = { min = -4, max = 0 },
        },
    })

    local burst_config = explosion_config.burst_particles
    local forward = vector.new(1, 0, 0)
    local up = vector.new(0, 1, 0)

    for _ = 1, burst_config.count / effect_divisor do
        local dir = vector.rotate_around_axis(forward, up, math.random() * 2 * math.pi)

        local expiry = math.random() * burst_config.expiry_random + burst_config.expiry_min

        core.add_particle({
            pos = pos + dir,
            velocity = dir * (burst_config.velocity_min + math.random() * burst_config.velocity_random),
            drag = burst_config.drag,
            glow = burst_config.glow,
            expirationtime = expiry,
            size = burst_config.size_min + math.random() * burst_config.size_random,
            texture = texture .. "^[colorize:#aaaaaa:alpha",
            animation = {
                type = "vertical_frames",
                aspect_width = 4,
                aspect_height = 4,
                length = expiry,
            },
        })
    end
end

sbz_meteorites.explode = meteorite_explode

---@deprecated
sbz_api.meteorite_explode = meteorite_explode -- backward compatibility alias

return meteorite_explode
