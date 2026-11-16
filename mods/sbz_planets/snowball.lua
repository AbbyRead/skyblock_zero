local S = core.get_translator("sbz_planets")

-- Handle a clickable node (buttons, doors, etc.) via its own on_rightclick.
local function handle_clicky_node(hit_pos, node, owner_name)
    local def = core.registered_nodes[node.name]
    if def and def.on_rightclick and owner_name and owner_name ~= "" then
        local user = core.get_player_by_name(owner_name)
        if user then def.on_rightclick(hit_pos, node, user, user:get_wielded_item()) end
    end
end

-- Thicken an existing snow layer, or upgrade it to a full snow block.
local function handle_snow_layer(hit_pos, node)
    node.param2 = node.param2 + 8

    if node.param2 >= 64 then
        core.set_node(hit_pos, { name = "sbz_planets:snow" })
    else
        core.swap_node(hit_pos, node)
    end
end

local function try_place_snow(pos)
    local target = sbz_api.get_or_load_node(pos)

    if target.name == "sbz_planets:snow_layer" then
        handle_snow_layer(pos, target)
        return true
    end

    local def = core.registered_nodes[target.name]
    local is_placeable = target.name == "air"
        or core.get_item_group(target.name, "replaceable") > 0
        or (def and def.buildable_to)

    if is_placeable then
        core.place_node(pos, { name = "sbz_planets:snow_layer", param2 = 8 })
        return true
    end

    return false
end

-- Figure out which face of the hit node the snowball splatted against,
-- and return the neighboring position a fresh snow layer should go in.
local function get_place_pos(collision, hit_pos, vel)
    local place_pos = vector.copy(hit_pos)

    if collision.axis == "x" then
        place_pos.x = place_pos.x + (vel.x > 0 and -1 or 1)
    elseif collision.axis == "y" then
        place_pos.y = place_pos.y + (vel.y > 0 and -1 or 1)
    elseif collision.axis == "z" then
        place_pos.z = place_pos.z + (vel.z > 0 and -1 or 1)
    end

    return place_pos
end

-- Thicken an existing layer instead of failing to place a new one on solid node hit.
local function handle_solid_node(collision, hit_pos, vel)
    local place_pos = get_place_pos(collision, hit_pos, vel)
    return try_place_snow(place_pos)
end

local function handle_node_collision(collision, owner_name)
    local hit_pos = collision.node_pos
    local node = sbz_api.get_or_load_node(hit_pos)
    local vel = collision.old_velocity or vector.new(0, 0, 0)

    if core.get_item_group(node.name, "clicky") > 0 then
        handle_clicky_node(hit_pos, node, owner_name)
        return true
    elseif node.name == "sbz_planets:snow_layer" then
        handle_snow_layer(hit_pos, node)
        return true
    else
        return handle_solid_node(collision, hit_pos, vel)
    end
end

-- Knock a struck object back a little along and explode into particles.
local function handle_object_collision(hit_object, hit_pos, vel)
    if vector.length(vel) > 0 then hit_object:add_velocity(vector.multiply(vector.normalize(vel), 3)) end

    -- Snap-burst particle spawner
    core.add_particlespawner({
        amount = 12,
        time = 0.05,
        minpos = hit_pos,
        maxpos = hit_pos,
        minvel = { x = -1.5, y = 0.2, z = -1.5 },
        maxvel = { x = 1.5, y = 1.5, z = 1.5 },
        minacc = { x = 0, y = -9.8, z = 0 },
        maxacc = { x = 0, y = -9.8, z = 0 },
        minexptime = 0.1,
        maxexptime = 0.3,
        minsize = 0.3,
        maxsize = 0.7,
        collisiondetection = true,
        collision_removal = true,
        texture = "snowball.png",
    })

    return true
end

-- Offset the snowball entity spawn location instead of having it dead center camera.
local function get_throw_origin_and_dir(placer)
    local eye_pos = sbz_api.get_pos_with_eye_height(placer)
    local look_dir = placer:get_look_dir()

    local right = vector.normalize(vector.cross(vector.new(0, 1, 0), look_dir))
    local spawn_pos = vector.add(eye_pos, vector.multiply(right, 0.3))
    spawn_pos = vector.add(spawn_pos, vector.multiply(look_dir, 0.1))

    return spawn_pos, look_dir
end

local function throw_snowball(stack, placer)
    local name = placer:get_player_name()
    if placer.is_fake_player then name = "" end

    local spawn_pos, aim_dir = get_throw_origin_and_dir(placer)

    core.add_entity(
        spawn_pos,
        "sbz_planets:snowball_entity",
        core.serialize({ owner = name, direction = aim_dir, vel = placer:get_velocity() })
    )

    if not core.is_creative_enabled(placer) then stack:set_count(stack:get_count() - 1) end
    return stack
end

core.register_entity("sbz_planets:snowball_entity", {
    initial_properties = {
        visual = "sprite",
        visual_size = { x = 0.5, y = 0.5, z = 0.5 },
        textures = { "snowball.png" },
        physical = true,
        collide_with_objects = true,
        collisionbox = { -0.1, -0.1, -0.1, 0.1, 0.1, 0.1 },
    },

    ---@param self sbz.OwnedEntity
    on_activate = function(self, staticdata)
        local data = core.deserialize(staticdata) --[[@as sbz.ProjectileStatic?]]
        if not data then return end

        self.owner = data.owner
        self.direction = data.direction

        self.object:set_acceleration(vector.new(0, -sbz_api.gravity, 0))

        local vel = vector.multiply(vector.add(vector.new(15, 15, 15), data.vel), self.direction)
        self.object:set_velocity(vel)
        self._last_velocity = vel

        -- Prevent object collisions briefly to clear the thrower's hitbox
        self.object:set_properties({ collide_with_objects = false })
        self._object_collision_delay = 0.15
    end,

    ---@param self sbz.OwnedEntity
    on_step = function(self, dtime, moveresult)
        if self._object_collision_delay then
            self._object_collision_delay = self._object_collision_delay - dtime
            if self._object_collision_delay <= 0 then
                self.object:set_properties({ collide_with_objects = true })
                self._object_collision_delay = nil
            end
        end

        if not moveresult.collides then
            -- Save velocity for the next frame so we know which way we were
            -- moving if the next step is the one that collides.
            self._last_velocity = self.object:get_velocity()
            return
        end

        core.sound_play("foley_snow_hit", {
            pos = self.object:get_pos(),
            max_hear_distance = 32,
        })

        local vel = self._last_velocity or self.object:get_velocity()
        local placed = true
        local handled = false

        for _, collision in ipairs(moveresult.collisions or {}) do
            if collision.type == "node" then
                collision.old_velocity = vel
                placed = handle_node_collision(collision, self.owner)
                handled = true
                break
            elseif collision.type == "object" and collision.object then
                -- Prevent collision with thrower's own body
                local is_owner = collision.object:is_player() and collision.object:get_player_name() == self.owner

                if not is_owner then
                    placed = handle_object_collision(collision.object, self.object:get_pos(), vel)
                    handled = true
                    break
                end
            end
        end

        if handled then
            if not placed then core.add_item(self.object:get_pos(), "sbz_planets:snowball") end
            self.object:remove()
        end
    end,
})

core.register_craftitem("sbz_planets:snowball", {
    description = S("Snowball"),
    inventory_image = "snowball.png",
    stack_max = 256,

    on_place = function(stack, placer, pointed)
        return throw_snowball(stack, placer)
    end,

    on_secondary_use = function(stack, placer, pointed)
        return throw_snowball(stack, placer)
    end,
})
