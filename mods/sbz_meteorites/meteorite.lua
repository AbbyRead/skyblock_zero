local function get_nearby_player(pos)
    for _, obj in ipairs(core.get_objects_inside_radius(pos, 200)) do
        if obj:is_player() then return obj end
    end
end

local meteorite_node_types = {
    matter_blob = { "sbz_meteorites:meteoric_matter", "sbz_meteorites:meteoric_metal" },
    emitter = { "sbz_meteorites:meteoric_emittrium", "sbz_meteorites:meteoric_metal" },
    antimatter_blob = {
        "sbz_meteorites:meteoric_antimatter",
        "sbz_meteorites:meteoric_antimatter",
        core = "sbz_meteorites:antineutronium",
    },
    strange_blob = { "sbz_resources:strange_blob", "sbz_resources:strange_blob" },
}
local meteorite_types = { "matter_blob", "emitter", "antimatter_blob", "strange_blob" }

function sbz_api.register_meteorite_type(name, def)
    assert(name, "Cannot register meteorite type: missing name")
    assert(type(def) == "table", "Cannot register meteorite type: def not a table. Expected table, got " .. type(def))
    assert(def[1], "Cannot register meteorite type: missing outer material")
    meteorite_node_types[name] = def
    table.insert(meteorite_types, name)
end

-- Meteorites fly through liquids, so let the rock replace them too, otherwise nothing forms under water
local function can_form_in(pos)
    if is_air(pos) then return true end
    local def = core.registered_nodes[core.get_node(pos).name]
    return def ~= nil and def.liquidtype ~= "none"
end

local function meteorite_explode(pos, type)
    --breaking nodes
    sbz_api.explode(pos, 8, 0.9, false, ".meteorite")
    --placing nodes
    local node_types = meteorite_node_types
    local protected = core.is_protected(pos, ".meteorite")
    if not protected and can_form_in(pos) then
        core.set_node(pos, { name = node_types[type].core or "sbz_meteorites:neutronium" })
    end

    if not protected then
        for _ = 1, 16 do
            local new_pos = pos + vector.new(math.random(-1, 1), math.random(-1, 1), math.random(-1, 1))
            if can_form_in(new_pos) then
                core.set_node(new_pos, { name = node_types[type][math.random(1, #node_types[type])] })
            end
        end
    end
    --knockback
    for _, obj in ipairs(core.get_objects_inside_radius(pos, 16)) do
        if obj:is_player() then
            local dir = obj:get_pos() - pos
            obj:add_velocity((vector.normalize(dir) + vector.new(0, 0.5, 0)) * 0.5 * (16 - vector.length(dir)))
        end
    end
    --particle effects
    core.add_particlespawner({
        time = 0.1,
        amount = 2000 / (protected and 5 or 1),
        pos = pos,
        radius = 1,
        drag = 0.2,
        glow = 14,
        exptime = { min = 2, max = 5 },
        size = { min = 3, max = 6 },
        texture = "meteorite_trail_" .. type .. ".png",
        animation = { type = "vertical_frames", aspect_width = 4, aspect_height = 4, length = -1 },
        attract = {
            kind = "point",
            origin = pos,
            strength = { min = -4, max = 0 },
        },
    })
    local forward = vector.new(1, 0, 0)
    local up = vector.new(0, 1, 0)

    for _ = 1, 500 / (protected and 5 or 1) do
        local dir = vector.rotate_around_axis(forward, up, math.random() * 2 * math.pi)
        local expiry = math.random() * 3 + 2
        core.add_particle({
            pos = pos + dir,
            velocity = dir * (5 + math.random()),
            drag = vector.new(0.2, 0.2, 0.2),
            glow = 14,
            expirationtime = expiry,
            size = math.random() * 3 + 3,
            texture = "meteorite_trail_" .. type .. ".png^[colorize:#aaaaaa:alpha",
            animation = { type = "vertical_frames", aspect_width = 4, aspect_height = 4, length = expiry },
        })
    end
end

sbz_api.meteorite_explode = meteorite_explode

---@class sbz.Meteorite: Entity
---@field type string Meteorite type, also the texture prefix.
---@field sound? integer Sound handle of the engine loop.
---@field waypoint? integer Waypoint id.
---@field time_since number Seconds since the waypoint was last moved.
---@field explode fun(self: sbz.Meteorite, pos?: vector)
---@field decelerate fun(self: sbz.Meteorite, dvel: number)
---@field check_node fun(self: sbz.Meteorite, pos: vector, decelmul: number, explosionpos?: vector): boolean

core.register_entity("sbz_meteorites:meteorite", {
    initial_properties = {
        visual = "cube",
        visual_size = { x = 2, y = 2 },
        automatic_rotate = 0.2,
        glow = 14,
        selectionbox = { -1, -1, -1, 1, 1, 1 },
        physical = false, --so they enter unloaded chunks properly
    },
    ---@param self sbz.Meteorite
    on_activate = function(self, staticdata, dtime)
        -- the "dtime" variable name is a lie in this case, its meant to be "time that it was unloaded" i believe?
        if dtime and dtime > 600 then
            self.object:remove()
            return
        end

        self.object:set_rotation(vector.new(math.random() * 2, math.random(), math.random() * 2) * math.pi)

        if staticdata and staticdata ~= "" then --not new, just unpack staticdata
            self.type = staticdata
        else --new entity, initialise stuff
            local types = table.copy(meteorite_types)
            local pos = self.object:get_pos()

            if vector.in_area(pos, vector.new(-100, -100, -100), vector.new(100, 100, 100)) then
                table.remove(types, 4) -- dont want strange meteorites spawning to some noob who wont know what to do
            end

            self.type = types[math.random(#types)]
            local offset = vector.new(math.random(-48, 48), math.random(-48, 48), math.random(-48, 48))
            local pos = self.object:get_pos()
            local target = get_nearby_player(pos)

            if not target then
                self.object:remove()
                return
            end
            self.object:set_velocity(1.5 * vector.normalize(target:get_pos() - pos + offset))
        end

        local texture = self.type .. ".png^meteorite.png"

        self.object:set_properties({ textures = { texture, texture, texture, texture, texture, texture } })
        self.object:set_armor_groups({ immortal = 1 })
        self.sound = core.sound_play(
            { name = "rocket-loop-99748", gain = 0.15, fade = 0.1 },
            { object = self.object, max_hear_distance = 100, loop = true }
        )
        self.waypoint = nil
        self.time_since = 100
    end,
    ---@param self sbz.Meteorite
    on_deactivate = function(self)
        if not self.type then return end
        if self.sound then core.sound_fade(self.sound, 0.1, 0) end
        if self.waypoint then sbz_api.remove_waypoint(self.waypoint) end
    end,
    ---@param self sbz.Meteorite
    get_staticdata = function(self)
        return self.type
    end,
    ---@param self sbz.Meteorite
    explode = function(self, pos)
        pos = pos or self.object:get_pos()
        meteorite_explode(pos:round(), self.type)
        core.sound_play({ name = "distant-explosion-47562", gain = 0.4 }, { pos = pos, max_hear_distance = 300 })
        self.object:remove()
    end,
    ---@param self sbz.Meteorite
    decelerate = function(self, dvel)
        local initvel = self.object:get_velocity()
        local velmag = initvel:length()
        if velmag <= dvel then
            self.object:set_velocity(vector.zero())
            return
        end
        self.object:add_velocity(initvel * (-dvel / velmag))
    end,
    ---@param self sbz.Meteorite
    check_node = function(self, pos, decelmul, explosionpos)
        local nodename = core.get_node(pos).name
        if nodename == "ignore" or nodename == "air" then return false end
        if core.get_item_group(nodename, "meteorite_clip") == 0 then
            local def = core.registered_nodes[nodename]
            if (def.liquidtype ~= "none") or def.liquid_move_physics then
                self:decelerate((def.move_resistance or def.liquid_viscosity) * 0.0625)
                return false
            end
            if def.air_equivalent then return false end
            if not (def.walkable or def.climbable) then return false end
            if core.get_item_group(nodename, "meteorite_noclip") > 0 then return false end
        end
        --colliding with something, should explode
        self:explode(explosionpos)
        return true
    end,
    ---@param self sbz.Meteorite
    on_step = function(self, dtime)
        if not self.type then return end
        local object = self.object
        local pos = object:get_pos()

        for x = -1, 1 do
            for y = -1, 1 do
                for z = -1, 1 do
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

        local diag = vector.new(1, 1, 1)
        --the stopping moving bug seems to be it hitting unloaded chunks
        core.add_particlespawner({
            time = dtime,
            amount = 1,
            pos = { min = pos - diag, max = pos + diag },
            vel = { min = -0.5 * diag, max = 0.5 * diag },
            drag = 0.2,
            glow = 14,
            exptime = { min = 10, max = 20 },
            size = { min = 2, max = 4 },
            texture = "meteorite_trail_" .. self.type .. ".png",
            animation = { type = "vertical_frames", aspect_width = 4, aspect_height = 4, length = -1 },
        })
        self.time_since = (self.time_since or 0) + dtime
        if self.waypoint and self.time_since >= 2 then
            sbz_api.remove_waypoint(self.waypoint)
            self.waypoint = nil
        end
        sbz_api.move_waypoint(self.waypoint, pos)
    end,
    ---@param self sbz.Meteorite
    show_waypoint = function(self)
        if not self.waypoint then
            self.waypoint = sbz_api.set_waypoint(self.object:get_pos(), {
                name = "",
                dist = 10,
                image = "visualiser_trail.png^[verticalframe:3:0",
            })
        end
        self.time_since = 0
    end,
})

--- I think player checking if its colliding would be a lot better than all meteorites checking if a player is colliding
local function meteorite_player_collision(dtime)
    for _, ref in pairs(core.get_connected_players()) do
        for obj in core.objects_inside_radius(ref:get_pos(), 1) do
            local lt = obj:get_luaentity()
            if lt and lt.name == "sbz_meteorites:meteorite" then
                ---@cast lt sbz.Meteorite
                lt:explode()
            end
        end
    end
end

core.register_globalstep(meteorite_player_collision)

-- sbz_api.register_meteorite_type("colorium_powder", {
-- 	"sbz_bio:colorium_leaves", "sbz_bio:colorium_emitter", core = "sbz_chem:copper_fluid_source"
-- })
