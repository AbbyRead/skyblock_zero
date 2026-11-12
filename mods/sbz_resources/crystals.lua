local S = core.get_translator("sbz_resources")

core.register_entity("sbz_resources:warp_crystal_entity", {
    initial_properties = {
        visual = "sprite",
        visual_size = { x = 1, y = 1, z = 1 },
        pointable = false,
        collide_with_objects = true,
        physical = true,
        textures = { "warp_crystal.png" },
        glow = 14,
        static_save = false,
    },
    ---@param self sbz.OwnedEntity
    on_activate = function(self, staticdata, dtime_s)
        local data = core.deserialize(staticdata) --[[@as sbz.ProjectileStatic]]
        self.object:set_armor_groups({ matter = 100, antimatter = 100 })
        self.owner = data.owner
        self.direction = data.direction
        self.object:set_acceleration(vector.new(0, -sbz_api.gravity, 0))
        self.object:set_velocity(vector.multiply(vector.add(vector.new(30, 30, 30), data.vel), self.direction))
    end,
    ---@param self sbz.OwnedEntity
    on_punch = function(self)
        -- looks like your throwing got interrupted, teleport the owner
        if core.get_player_by_name(self.owner) then
            core.get_player_by_name(self.owner):set_pos(self.object:get_pos())
        end
        self.object:remove()
    end,
    ---@param self sbz.OwnedEntity
    on_death = function(self, killer)
        if core.get_player_by_name(self.owner) then
            core.get_player_by_name(self.owner):set_pos(self.object:get_pos())
        end
        self.object:remove()
    end,
    ---@param self sbz.OwnedEntity
    on_step = function(self, dtime, move_result)
        if move_result.collides then
            local player = core.get_player_by_name(self.owner)
            if player and player:is_valid() then
                for k, v in pairs(move_result.collisions) do
                    if v.type == "object" and sbz_api.can_move_object(v.object:get_armor_groups()) then
                        local obj_pos = v.object:get_pos()
                        local player_pos = player:get_pos()
                        player:set_pos(obj_pos)
                        v.object:set_pos(player_pos)
                        self.object:remove()
                        return
                    end
                end
                player:set_pos(self.object:get_pos())
                core.sound_play("gen_teleport_warp_woosh", {
                    pos = self.object:get_pos(),
                    max_hear_distance = 32,
                })
                self.object:remove()
            end
        end
    end,
})

core.register_craftitem("sbz_resources:warp_crystal", {
    description = S("Warp Crystal"),
    inventory_image = "warp_crystal.png",
    info_extra = S("You can throw it. Also if you throw it at an entity/player you will swap places."),
    on_use = function(stack, placer, pointed)
        local look_dir = placer:get_look_dir()
        local name = placer:get_player_name()
        if sbz_api.no_teleport_items_list[name] == true then return end
        if placer.is_fake_player then name = "" end
        local entity_obj = core.add_entity(
            vector.add(sbz_api.get_pos_with_eye_height(placer), vector.multiply(look_dir, 0.1)),
            "sbz_resources:warp_crystal_entity",
            core.serialize({ owner = name, direction = look_dir, vel = placer:get_velocity() })
        )
        core.sound_play("gen_laser_pew", {
            object = entity_obj,
            pitch = 0.5,
            gain = 0.5,
        })
        stack:set_count(stack:get_count() - 1)
        return stack
    end,
})

sbz_api.recipe.register_craft({
    type = "crystal_growing",
    output = "sbz_resources:warp_crystal",
    items = { "sbz_bio:warpshroom 9" },
})

core.register_craftitem(":sbz_chem:uranium_crystal", {
    ui_category = "elements",
    description = S("Uranium Crystal"),
    inventory_image = "uranium_crystal.png",
})

core.register_craftitem(":sbz_chem:thorium_crystal", {
    ui_category = "elements",
    description = S("Thorium Crystal"),
    inventory_image = "thorium_crystal.png",
})

core.register_craftitem(":sbz_chem:silicon_crystal", {
    ui_category = "elements",
    description = S("Silicon Crystal"),
    inventory_image = "silicon_crystal.png",
})

for k, v in pairs({ "powder", "ingot" }) do
    sbz_api.recipe.register_craft({
        type = "crystal_growing",
        output = "sbz_chem:silicon_crystal",
        items = { ("sbz_chem:silicon_%s 64"):format(v) },
    })

    sbz_api.recipe.register_craft({
        type = "crystal_growing",
        output = "sbz_chem:thorium_crystal",
        items = { ("sbz_chem:thorium_%s 8"):format(v) },
    })

    sbz_api.recipe.register_craft({
        type = "crystal_growing",
        output = "sbz_chem:uranium_crystal",
        items = { ("sbz_chem:uranium_%s 8"):format(v) },
    })
end

local function zap(obj, owner)
    local pos = obj:get_pos()
    core.sound_play("mix_shockshroom_explode", { pos = pos, max_hear_distance = 32 })
    local radius = 3
    for _, target in ipairs(core.get_objects_inside_radius(pos, radius)) do
        if target:is_player() then
            local target_pos = target:get_pos()
            local dist = vector.distance(pos, target_pos)
            local damage = math.max(1, 4 - dist)
            target:set_hp(math.max(0, target:get_hp() - damage))
            local duration = 60 - (dist / radius) * 55
            playereffects.apply_effect_type("shocked", duration / 0.5, target)
            local dir = target_pos - pos
            if vector.length(dir) > 0 then
                local strength = 4 * (1 - dist / radius)
                target:add_velocity(vector.multiply(vector.normalize(dir), strength) + vector.new(0, 0.5, 0))
            end
            core.sound_play("gen_lazy_zap", { to_player = target:get_player_name() })
        end
    end
    core.add_particlespawner({
        amount = 50,
        time = 0.1,
        radius = { min = 0.1, max = 0.5 },
        pos = pos,
        vel = { min = { x = -5, y = -5, z = -5 }, max = { x = 5, y = 5, z = 5 } },
        exptime = { min = 15, max = 25 },
        size = { min = 0.5, max = 1 },
        collisiondetection = false,
        vertical = false,
        texture = "star.png^[colorize:yellow:255",
        glow = 14,
    })
    obj:remove()
end

core.register_entity("sbz_resources:shock_crystal_entity", {
    initial_properties = {
        visual = "sprite",
        visual_size = { x = 1, y = 1, z = 1 },
        pointable = false,
        collide_with_objects = true,
        physical = true,
        textures = { "shock_crystal.png" },
        glow = 14,
        static_save = false,
    },
    ---@param self sbz.OwnedEntity
    on_activate = function(self, staticdata, dtime_s)
        local data = core.deserialize(staticdata) --[[@as sbz.ProjectileStatic]]
        self.object:set_armor_groups({ matter = 100, antimatter = 100 })
        self.owner = data.owner
        self.direction = data.direction
        self.object:set_acceleration(vector.new(0, -sbz_api.gravity, 0))
        self.object:set_velocity(vector.multiply(vector.add(vector.new(30, 30, 30), data.vel), self.direction))
    end,
    ---@param self sbz.OwnedEntity
    on_punch = function(self)
        zap(self.object, self.owner)
    end,
    ---@param self sbz.OwnedEntity
    on_death = function(self, killer)
        zap(self.object, self.owner)
    end,
    ---@param self sbz.OwnedEntity
    on_step = function(self, dtime, move_result)
        if move_result.collides then
            zap(self.object, self.owner)
        end
    end,
})

core.register_craftitem("sbz_resources:shock_crystal", {
    description = S("Shock Crystal"),
    inventory_image = "shock_crystal.png",
    info_extra = S("Can be thrown for shocking effect!"),
    on_use = function(stack, placer, pointed)
        local look_dir = placer:get_look_dir()
        local name = placer:get_player_name()
        if placer.is_fake_player then name = "" end
        local entity_obj = core.add_entity(
            vector.add(sbz_api.get_pos_with_eye_height(placer), vector.multiply(look_dir, 0.1)),
            "sbz_resources:shock_crystal_entity",
            core.serialize({ owner = name, direction = look_dir, vel = placer:get_velocity() })
        )
        core.sound_play("gen_laser_pew", {
            object = entity_obj,
            pitch = 0.5,
            gain = 0.5,
        })
        stack:set_count(stack:get_count() - 1)
        return stack
    end,
})

sbz_api.recipe.register_craft({
    type = "crystal_growing",
    output = "sbz_resources:shock_crystal",
    items = { "sbz_bio:shockshroom 9" },
})
