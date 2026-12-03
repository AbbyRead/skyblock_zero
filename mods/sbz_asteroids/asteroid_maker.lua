local S = core.get_translator("sbz_asteroids")
local config = sbz_asteroids.config.maker

local EMERGING = "sbz_asteroids:emerging_asteroid"

-- Each asteroid should require something like 1 000 matter blobs.
---@type table<string, sbz_asteroids.MakerRecipe>
local recipes = {
    matter_blob = {
        type = "matter_blob",
        requires = {
            -- Iron and nickel are very dense: 1 chemical is ~3 matter blobs.
            "sbz_chem:iron_ingot 50", -- 150 matter blobs
            "sbz_chem:nickel_ingot 50", -- 150 matter blobs
            "sbz_resources:matter_blob 800", -- 8 stacks
        },
    },
    emitter = {
        type = "emitter",
        requires = {
            -- Emittrium is denser than matter blobs: 1 emittrium is ~3 matter blobs.
            -- Emitter asteroids are by far the fastest to manufacture.
            "sbz_resources:raw_emittrium 200",
            "sbz_resources:matter_blob 200",
        },
    },
    antimatter_blob = {
        type = "antimatter_blob",
        requires = {
            "sbz_resources:antimatter_blob 1000", -- 1:1 with matter blobs
        },
    },
}

local type_buttons = {
    type_matter = "matter_blob",
    type_antimatter = "antimatter_blob",
    type_emitter = "emitter",
}

---@param dir vector Unit vector.
---@return vector, vector
local function get_perpendiculars(dir)
    local axis = math.abs(dir.y) < 0.99 and vector.new(0, 1, 0) or vector.new(1, 0, 0)
    local perp = vector.normalize(vector.cross(dir, axis))
    return perp, vector.cross(dir, perp)
end

---@param param2 integer
---@return vector Direction the maker faces.
local function get_facing(param2, pos)
    if param2 == nil and pos then
        param2 = core.get_node(pos).param2
    end
    return -core.wallmounted_to_dir(param2 or 0)
end

---@param meta MetaDataRef
---@return sbz_asteroids.Counts
local function get_counts(meta)
    return core.deserialize(meta:get_string("counts")) --[[@as sbz_asteroids.Counts?]] or {}
end

---@param meta MetaDataRef
---@param counts? sbz_asteroids.Counts
---@return string
local function get_formspec(meta, counts)
    local discard_button = ""
    local choose_type = ""

    if meta:get_string("type") ~= "" then
        discard_button = "button[0.4,0.4;3.6,1;discard;Discard]"
    else
        choose_type = [[
        container[0.2,0.2]
            box[0,0;6,3.4;#111111]
            button[0.2,0.2;3.6,1;type_matter;Matter]
            button[0.2,1.2;3.6,1;type_antimatter;Antimatter]
            button[0.2,2.2;3.6,1;type_emitter;Emitter]
        container_end[]
        ]]
    end

    local counts_display = ""

    if counts and next(counts) ~= nil then
        local names = {}
        for name in pairs(counts) do
            names[#names + 1] = name
        end
        table.sort(names)

        local labels = {}
        local y = 0.2
        for _, name in ipairs(names) do
            local item_def = assert(core.registered_items[name], name)
            local count = counts[name]
            local description = item_def.short_description or item_def.description
            local text = string.format("%s: %s/%s", description, count.current, count.max)

            y = y + 0.5
            labels[#labels + 1] = ("label[0.2,%s;%s]"):format(y, core.formspec_escape(text))
        end

        counts_display = ([[
            container[0.4,1.6]
                box[0,0;4,3.4;#111111]
                %s
            container_end[]
        ]]):format(table.concat(labels))
    end

    return ([[
formspec_version[7]
size[10.2,20.2]
container[0.2,0.2]
    %s
    %s
    %s
    list[context;main;0,9.4;8,4]
    list[current_player;main;0,15;8,8]
    listring[]
container_end[]
]]):format(choose_type, discard_button, counts_display)
end

---Find the emerging asteroid that belongs to a maker.
---@param origin vector Maker position.
---@param center vector Search center.
---@param radius number
---@return ObjectRef?
local function find_emerging_asteroid(origin, center, radius)
    local hash = core.hash_node_position(origin)

    for _, obj in ipairs(core.get_objects_inside_radius(center, radius)) do
        local entity = obj:get_luaentity() --[[@as sbz.EmergingAsteroid?]]

        if
            entity
            and entity.name == EMERGING
            and entity.origin
            and core.hash_node_position(entity.origin) == hash
        then
            return obj
        end
    end
end

---@param origin vector
---@param center vector
---@param radius number
local function remove_emerging_asteroid(origin, center, radius)
    local obj = find_emerging_asteroid(origin, center, radius)
    if obj then obj:remove() end
end

---@param stack ItemStack
---@return ItemStack[]
local function split_stack(stack)
    local max = stack:get_stack_max()
    if stack:get_count() <= max then return { stack } end

    local result = {}
    local full_stacks = math.floor(stack:get_count() / max)
    local rest = stack:take_item(stack:get_count() - full_stacks * max)

    if not rest:is_empty() then result[1] = rest end

    for _ = 1, full_stacks do
        result[#result + 1] = stack:take_item(max)
    end

    return result
end

---@param pos vector
---@param meta MetaDataRef
---@param param2 integer
local function cancel_asteroid(pos, meta, param2)
    local dir = get_facing(param2, pos)
    local center_pos = pos + dir * 4

    for item, count in pairs(get_counts(meta)) do
        for _, stack in ipairs(split_stack(ItemStack(item .. " " .. count.current))) do
            core.item_drop(stack, fakelib.create_player({ name = "", direction = dir }), center_pos)
        end
    end

    meta:set_string("type", "")
    meta:set_string("counts", core.serialize({}))
    meta:set_string("infotext", "")

    remove_emerging_asteroid(pos, center_pos, 1)
end

---Check that the space in front of the maker is free.
---@param pos vector
---@param dir vector
---@return boolean
local function has_space(pos, dir)
    local perp1, perp2 = get_perpendiculars(dir)

    for dist = 2, 4 do
        local center = pos + dir * dist

        for _, offset in ipairs({ vector.zero(), perp1, -perp1, perp2, -perp2 }) do
            local def = core.registered_nodes[core.get_node(center + offset).name]
            if not def or not def.buildable_to then return false end
        end
    end

    return true
end

---@param pos vector
---@param center_pos vector
---@param asteroid_type string
---@return ObjectRef?
local function get_or_create_emerging_asteroid(pos, center_pos, asteroid_type)
    return find_emerging_asteroid(pos, center_pos, 1)
        or core.add_entity(
            center_pos,
            EMERGING,
            core.serialize({ origin = pos, type = asteroid_type } --[[@as sbz.EmergingAsteroid.Static]])
        )
end

core.register_entity(EMERGING, {
    initial_properties = {
        visual = "cube",
        visual_size = { x = 0.5, y = 0.5 },
        automatic_rotate = 0.2,
        glow = 14,
        physical = false,
        static_save = false,
    },

    ---@param self sbz.EmergingAsteroid
    ---@param staticdata string
    on_activate = function(self, staticdata)
        self.object:set_rotation(vector.new(math.random() * 2, math.random(), math.random() * 2) * math.pi)

        local data = core.deserialize(staticdata) --[[@as sbz.EmergingAsteroid.Static]]
        self.type = data.type
        self.origin = data.origin

        local texture = self.type .. ".png^asteroid.png"
        self.object:set_properties({ textures = { texture, texture, texture, texture, texture, texture } })
        self.object:set_armor_groups({ no_move = 1, matter = 100 })
    end,

    ---@param self sbz.EmergingAsteroid
    on_punch = function(self)
        self.object:remove()
    end,
})

-- Discard previews saved under the pre-rename name. The maker recreates them.
core.register_entity(":sbz_meteorites:emerging_meteorite", {
    initial_properties = { physical = false, pointable = false, static_save = false },

    on_activate = function(self)
        self.object:remove()
    end,
})

local off_tiles = {
    "asteroid_maker_top.png",
    "asteroid_maker_bottom.png",
    "asteroid_maker_off_side.png",
    "asteroid_maker_off_side.png",
    "asteroid_maker_off_side.png",
    "asteroid_maker_off_side.png",
}

local on_side = { name = "asteroid_maker_on_side.png", animation = { type = "vertical_frames", length = 1 } }

sbz_api.register_stateful_machine("sbz_asteroids:asteroid_maker", {
    tiles = off_tiles,
    paramtype2 = "wallmounted",
    groups = { matter = 1 },
    light_source = 0,
    description = S("Asteroid Maker"),
    sounds = sbz_audio.machine(),
    info_extra = S("Makes asteroids"),
    autostate = true,
    output_inv = "main",
    input_inv = "main",

    on_rotate = function(pos, node, _, _, new_param2)
        if node.param2 ~= new_param2 and core.get_meta(pos):get_string("type") ~= "" then
            remove_emerging_asteroid(pos, pos + get_facing(node.param2, pos) * 4, 1)
        end

        node.param2 = new_param2
        core.swap_node(pos, node)
        pipeworks.scan_for_tube_objects(pos)
        return true
    end,

    on_construct = function(pos)
        local meta = core.get_meta(pos)
        meta:get_inventory():set_size("main", 32)
        meta:set_string("type", "")
        meta:set_string("formspec", get_formspec(meta))
        meta:set_string("counts", core.serialize({}))
    end,

    on_destruct = function(pos)
        local meta = core.get_meta(pos)
        if meta:get_string("type") == "" then return end

        for item, count in pairs(get_counts(meta)) do
            for _, stack in ipairs(split_stack(ItemStack(item .. " " .. count.current))) do
                core.add_item(pos, stack)
            end
        end

        remove_emerging_asteroid(pos, pos, 10)
    end,

    action = function(pos, node, meta, supply, demand)
        local asteroid_type = meta:get_string("type")
        if asteroid_type == "" then
            meta:set_string("infotext", S("Idle"))
            return 0
        end

        local dir = get_facing(node.param2, pos)

        if not has_space(pos, dir) then
            meta:set_string("infotext", S("Can't summon/feed asteroid, it needs some space."))
            return 0
        end

        if supply < demand + config.power then
            meta:set_string("infotext", S("Not enough power"))
            return config.power
        end

        local center_pos = pos + dir * 4
        local emerging = get_or_create_emerging_asteroid(pos, center_pos, asteroid_type)

        if not emerging then
            meta:set_string("infotext", S("Failed to spawn asteroid"))
            return 0
        end

        local counts = get_counts(meta)

        local sum_max = 0
        local sum_current = 0
        for _, count in pairs(counts) do
            sum_current = sum_current + count.current
            sum_max = sum_max + count.max
        end

        local progress = sum_max > 0 and sum_current / sum_max or 0
        local size = math.max(config.min_size, progress * config.max_size)
        emerging:set_properties({ visual_size = { x = size, y = size, z = size } })

        if size >= config.max_size then
            emerging:remove()

            local asteroid = core.add_entity(center_pos, "sbz_asteroids:asteroid", asteroid_type)
            if asteroid then asteroid:set_velocity(dir * config.launch_speed) end

            for _, count in pairs(counts) do
                count.current = 0
            end

            meta:set_string("counts", core.serialize(counts))
            meta:set_string("infotext", S("Spawned the asteroid"))
            return config.power
        end

        -- Move items from the inventory into the counts.
        local inv = meta:get_inventory()
        local added_any_items = false

        for item, count in pairs(counts) do
            for _ = 1, config.items_per_second do
                if count.current >= count.max or not inv:contains_item("main", item .. " 1") then break end

                inv:remove_item("main", item .. " 1")
                count.current = count.current + 1
                added_any_items = true
            end
        end

        meta:set_string("counts", core.serialize(counts))
        meta:set_string("formspec", get_formspec(meta, counts))
        meta:set_string("infotext", S("Working"))

        core.add_particlespawner({
            pos = pos,
            attract = {
                kind = "point",
                origin = center_pos - dir * 0.5,
                strength = 1,
                die_on_contact = true,
            },
            texture = "star.png",
            time = 1,
            exptime = 1,
            amount = 20,
            glow = 14,
            acc = dir,
            radius = { min = 0.5, max = 0.9, bias = 1 },
        })

        return added_any_items and config.power or config.power_holding
    end,

    on_receive_fields = function(pos, _, fields)
        local meta = core.get_meta(pos)

        if meta:get_string("type") == "" then
            for button, asteroid_type in pairs(type_buttons) do
                if fields[button] then meta:set_string("type", asteroid_type) end
            end

            local recipe = recipes[meta:get_string("type")]

            if recipe then
                ---@type sbz_asteroids.Counts
                local counts = {}

                for _, item_string in ipairs(recipe.requires) do
                    local stack = ItemStack(item_string)
                    counts[stack:get_name()] = { current = 0, max = stack:get_count() }
                end

                meta:set_string("counts", core.serialize(counts))
            end
        elseif fields.discard then
            cancel_asteroid(pos, meta, core.get_node(pos).param2)
        end

        meta:set_string("formspec", get_formspec(meta, get_counts(meta)))
    end,
}, {
    light_source = 14,
    tiles = { off_tiles[1], off_tiles[2], on_side, on_side, on_side, on_side },
})

mesecon.register_mvps_stopper("sbz_asteroids:asteroid_maker_off")
mesecon.register_mvps_stopper("sbz_asteroids:asteroid_maker_on")

do -- Asteroid Maker recipe
    local RA = "sbz_resources:robotic_arm"
    local EC = "sbz_resources:emittrium_circuit"
    local Ne = "sbz_asteroids:neutronium"
    local Au = "pipeworks:autocrafter"
    local St = "sbz_resources:storinator"

    core.register_craft({
        output = "sbz_asteroids:asteroid_maker",
        recipe = {
            { RA, EC, RA },
            { Ne, Ne, Ne },
            { Au, St, Au },
        },
    })
end
