local S = core.get_translator("sbz_meteorites")

-- each meteorite should require something like 1 000 matter blobs

local meteorite_recipes = {
    {
        type = "matter_blob",
        requires = {
            -- my reasoning
            -- iron and nickel are very dense
            -- 1 chemical, would be, in a very ideal scenario: 3 matter blobs
            "sbz_chem:iron_ingot 50", -- 150 matter blobs
            "sbz_chem:nickel_ingot 50", -- 150 matter blobs
            "sbz_resources:matter_blob 800", -- 8 stacks
            -- around 1000 matter blobs
        },
    },
    {
        type = "emitter",
        requires = {
            -- now... my reasoning
            -- I decided that emittrium should be a lot denser than matter blobs
            -- so like, 1 emittrium = 3 matter blobs
            -- emitter meteorites are by far THE FASTEST to manufacture
            "sbz_resources:raw_emittrium 200",
            "sbz_resources:matter_blob 200",
        },
    },
    {
        type = "antimatter_blob",
        requires = {
            "sbz_resources:antimatter_blob 1000", -- 1:1 with matter blobs        }
        },
    },
}

local recipes = {}

for k, v in pairs(meteorite_recipes) do
    recipes[v.type] = v
end

local max_items_to_throw_per_second = 30

local function get_perpendiculars(dir)
    local perp
    if math.abs(dir.y) < 0.99 then
        perp = vector.normalize(vector.cross(dir, { x = 0, y = 1, z = 0 }))
    else
        perp = vector.normalize(vector.cross(dir, { x = 1, y = 0, z = 0 }))
    end
    return perp, vector.cross(dir, perp)
end

---@param meta MetaDataRef
---@return sbz_meteorites.Counts
local function get_counts(meta)
    return core.deserialize(meta:get_string("counts")) --[[@as sbz_meteorites.Counts?]] or {}
end

---@param counts sbz_meteorites.Counts?
local function get_meteorite_maker_formspec(pos, meta, counts)
    local discard_button = ""
    local choose_type = ""
    if meta:get_string("type") ~= "" then
        discard_button = "button[0.4,0.4;3.6,1;discard;Discard]"
    else
        choose_type = choose_type
            .. [[
        container[0.2,0.2]
            box[0,0;6,3.4;#111111]
            button[0.2,0.2;3.6,1;type_matter;Matter]
            button[0.2,1.2;3.6,1;type_antimatter;Antimatter]
            button[0.2,2.2;3.6,1;type_emitter;Emitter]
        container_end[]
        ]]
    end

    local counts_display = ""

    -- peak code right here
    if counts and next(counts) ~= nil then
        counts_display = [[
            container[0.4,1.6]
                box[0,0;4,3.4;#111111]
                %s
            container_end[]
        ]]
        local fs = {}

        local y = 0.2
        local counts_arr = {}
        for k, v in pairs(counts) do
            counts_arr[#counts_arr + 1] = k
        end
        table.sort(counts_arr)
        for k, v in pairs(counts_arr) do
            k = v
            v = counts[v]
            if core.registered_items[k] == nil then error(dump(k)) end -- it's a dev-time error I guess you could say
            local desc = core.registered_items[k].short_description or core.registered_items[k].description
            local text = string.format("%s: %s/%s", desc, v.current, v.max)
            y = y + 0.5
            fs[#fs + 1] = ("label[0.2,%s;%s]"):format(y, text)
        end
        counts_display = string.format(counts_display, table.concat(fs))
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

local power_consume = 800
local power_consume_when_holding_meteorite = 80

---@class sbz.EmergingMeteorite.static
---@field type string
---@field origin vector

---@class sbz.EmergingMeteorite: Entity
---@field type string Meteorite type, also the texture prefix.
---@field origin vector Where it was launched from.

core.register_entity("sbz_meteorites:emerging_meteorite", {
    initial_properties = {
        visual = "cube",
        visual_size = { x = 0.5, y = 0.5 },
        automatic_rotate = 0.2,
        glow = 14,
        physical = false,
        static_save = false,
    },
    ---@param self sbz.EmergingMeteorite
    on_activate = function(self, staticdata, dtime)
        self.object:set_rotation(vector.new(math.random() * 2, math.random(), math.random() * 2) * math.pi)
        local data = core.deserialize(staticdata) --[[@as sbz.EmergingMeteorite.static]]

        self.type = data.type
        self.origin = data.origin

        local texture = self.type .. ".png^meteorite.png"
        self.object:set_properties({ textures = { texture, texture, texture, texture, texture, texture } })
        self.object:set_armor_groups({ no_move = 1, matter = 100 })
    end,
    ---@param self sbz.EmergingMeteorite
    on_punch = function(self)
        self.object:remove()
    end,
})

local function split_stack_to_correct_items(stack)
    local result = {}
    if stack:get_count() <= stack:get_stack_max() then
        result[#result + 1] = stack
    else
        local count = stack:get_count()
        local max = stack:get_stack_max()
        local stacks_that_have_max = math.floor(count / max)
        local rest = count - (stacks_that_have_max * max)
        result[#result + 1] = stack:take_item(rest)
        for i = 1, stacks_that_have_max do
            result[#result + 1] = stack:take_item(max)
        end
    end
    return result
end

local function cancel_meteorite(pos, meta, param2)
    local dir = -core.wallmounted_to_dir(param2)
    local center_pos = pos + dir * 4
    local counts = get_counts(meta)
    for item, v in pairs(counts) do
        local items = split_stack_to_correct_items(ItemStack(item .. " " .. v.current))
        for k, v in pairs(items) do
            core.item_drop(v, fakelib.create_player({ name = "", direction = dir }), center_pos)
        end
    end
    meta:set_string("type", "")
    meta:set_string("counts", core.serialize({}))
    meta:set_string("infotext", "")
    local entities = core.get_objects_inside_radius(center_pos, 1)
    for k, v in pairs(entities) do
        local luaentity = v:get_luaentity() --[[@as sbz.EmergingMeteorite?]]
        if
            luaentity
            and luaentity.name == "sbz_meteorites:emerging_meteorite"
            and luaentity.origin
            and core.hash_node_position(luaentity.origin) == core.hash_node_position(pos)
        then
            v:remove()
            break
        end
    end
end

sbz_api.register_stateful_machine("sbz_meteorites:meteorite_maker", {
    tiles = {
        "meteorite_maker_top.png",
        "meteorite_maker_bottom.png",
        "meteorite_maker_off_side.png",
        "meteorite_maker_off_side.png",
        "meteorite_maker_off_side.png",
        "meteorite_maker_off_side.png",
    },
    paramtype2 = "wallmounted",
    on_rotate = function(pos, node, user, mode, new_param2)
        if node.param2 ~= new_param2 and core.get_meta(pos):get_string("type") ~= "" then
            local old_center = pos + -core.wallmounted_to_dir(node.param2) * 4
            local entities = core.get_objects_inside_radius(old_center, 1)
            for k, v in pairs(entities) do
                local le = v:get_luaentity() --[[@as sbz.EmergingMeteorite?]]
                if
                    le
                    and le.name == "sbz_meteorites:emerging_meteorite"
                    and le.origin
                    and core.hash_node_position(le.origin) == core.hash_node_position(pos)
                then
                    v:remove()
                    break
                end
            end
        end
        node.param2 = new_param2
        core.swap_node(pos, node)
        pipeworks.scan_for_tube_objects(pos)
        return true
    end,
    groups = { matter = 1 },
    light_source = 0,
    description = S("Meteorite Maker"),
    sounds = sbz_audio.machine(),
    info_extra = S("Makes meteorites"),

    on_destruct = function(pos)
        local meta = core.get_meta(pos)
        if meta:get_string("type") ~= "" then
            local counts = get_counts(meta)
            for item, c in pairs(counts) do
                local items = split_stack_to_correct_items(ItemStack(item .. " " .. c.current))
                for k, v in pairs(items) do
                    core.add_item(pos, v)
                end
            end
            local entities = core.get_objects_inside_radius(pos, 10)
            for k, v in pairs(entities) do
                local le = v:get_luaentity() --[[@as sbz.EmergingMeteorite?]]
                if
                    le
                    and le.name == "sbz_meteorites:emerging_meteorite"
                    and le.origin
                    and core.hash_node_position(le.origin) == core.hash_node_position(pos)
                then
                    v:remove()
                    break
                end
            end
        end
    end,

    on_construct = function(pos)
        local meta = core.get_meta(pos)
        local inventory = meta:get_inventory()
        inventory:set_size("main", 32)
        meta:set_string("type", "")
        meta:set_string("formspec", get_meteorite_maker_formspec(pos, meta))
        meta:set_string("counts", core.serialize({}))
    end,
    autostate = true,
    action = function(pos, node, meta, supply, demand, dir)
        local type = meta:get_string("type")
        if type == "" then
            meta:set_string("infotext", "Idle")
            return 0
        end

        -- verify and check for power

        local dir = -core.wallmounted_to_dir(core.get_node(pos).param2)
        local perp1, perp2 = get_perpendiculars(dir)
        local positions = {}
        for dist = 2, 4 do
            local center = dir * dist
            table.insert(positions, center)
            table.insert(positions, center + perp1)
            table.insert(positions, center - perp1)
            table.insert(positions, center + perp2)
            table.insert(positions, center - perp2)
        end

        for k, v in ipairs(positions) do
            local def = core.registered_nodes[core.get_node(pos + v).name]
            if not def or not def.buildable_to then
                meta:set_string("infotext", "Can't summon/feed meteorite, it needs some space.")
                return 0
            end
        end

        if supply < demand + power_consume then
            meta:set_string("infotext", S("Not enough power"))
            return power_consume
        end

        -- find the emerging meteorite, if not create it

        local center_pos = pos + dir * 4

        local entities = core.get_objects_inside_radius(center_pos, 1)
        local our_meteorite = nil

        for k, v in pairs(entities) do
            local luaentity = v:get_luaentity() --[[@as sbz.EmergingMeteorite?]]
            if luaentity and luaentity.name == "sbz_meteorites:emerging_meteorite" then
                if luaentity.origin and core.hash_node_position(luaentity.origin) == core.hash_node_position(pos) then
                    our_meteorite = v
                    break
                end
            end
        end

        if our_meteorite == nil then
            our_meteorite = core.add_entity(
                center_pos,
                "sbz_meteorites:emerging_meteorite",
                core.serialize({
                    origin = pos,
                    type = meta:get_string("type"),
                })
            )
            if our_meteorite == nil then
                meta:set_string("infotext", S("Failed to spawn meteorite"))
                return 0
            end
        end

        local counts = get_counts(meta)

        local sum_max = 0
        local sum_current = 0
        for k, v in pairs(counts) do
            sum_current = sum_current + v.current
            sum_max = sum_max + v.max
        end

        -- min: 0.5, max: 2
        -- edit: nah, screw that min = 0.5, I will just make it math.min to 0.1
        local size_to_apply = math.max(0.3, (sum_current / sum_max) * 2)
        our_meteorite:set_properties({
            visual_size = {
                x = size_to_apply,
                y = size_to_apply,
                z = size_to_apply,
            },
        })

        if size_to_apply == 2 then -- full
            our_meteorite:remove()
            local m = core.add_entity(center_pos, "sbz_meteorites:meteorite", meta:get_string("type"))
            for k, v in pairs(counts) do
                v.current = 0
            end

            meta:set_string("counts", core.serialize(counts))
            meta:set_string("infotext", S("Spawned the meteorite"))
            return power_consume
        end

        -- and supply to counts
        local inv = meta:get_inventory()
        local mittps = max_items_to_throw_per_second
        local added_any_items = false
        for k, v in pairs(counts) do
            for i = 1, mittps do
                if inv:contains_item("main", k .. " 1") and v.current < v.max then
                    inv:remove_item("main", k .. " 1")
                    v.current = v.current + 1
                    added_any_items = true
                else
                    break
                end
            end
        end

        meta:set_string("counts", core.serialize(counts))
        meta:set_string("formspec", get_meteorite_maker_formspec(pos, meta, counts))
        meta:set_string("infotext", "Working")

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
            radius = {
                min = 0.5,
                max = 0.9,
                bias = 1,
            },
        })

        return added_any_items and power_consume or power_consume_when_holding_meteorite
    end,
    on_receive_fields = function(pos, formname, fields, sender)
        local meta = core.get_meta(pos)
        local inv = meta:get_inventory()
        local type = meta:get_string("type")

        if type == "" then
            if fields.type_matter then
                meta:set_string("type", "matter_blob")
            elseif fields.type_antimatter then
                meta:set_string("type", "antimatter_blob")
            elseif fields.type_emitter then
                meta:set_string("type", "emitter")
            end

            local c = {}
            local recipe = recipes[meta:get_string("type")]

            if recipe ~= nil then
                for k, v in pairs(recipe.requires) do
                    local stack = ItemStack(v)
                    c[stack:get_name()] = {
                        current = 0,
                        max = stack:get_count(),
                    }
                end
                meta:set_string("counts", core.serialize(c))
            end
        else
            if fields.discard then cancel_meteorite(pos, meta, core.get_node(pos).param2) end
        end

        meta:set_string("formspec", get_meteorite_maker_formspec(pos, meta, get_counts(meta)))
    end,
    output_inv = "main",
    input_inv = "main",
}, {
    light_source = 14,
    tiles = {
        "meteorite_maker_top.png",
        "meteorite_maker_bottom.png",
        { name = "meteorite_maker_on_side.png", animation = { type = "vertical_frames", length = 1 } },
        { name = "meteorite_maker_on_side.png", animation = { type = "vertical_frames", length = 1 } },
        { name = "meteorite_maker_on_side.png", animation = { type = "vertical_frames", length = 1 } },
        { name = "meteorite_maker_on_side.png", animation = { type = "vertical_frames", length = 1 } },
    },
})

mesecon.register_mvps_stopper("sbz_meteorites:meteorite_maker_off")
mesecon.register_mvps_stopper("sbz_meteorites:meteorite_maker_on")

do -- Meteorite Maker recipe scope
    local Meteorite_Maker = "sbz_meteorites:meteorite_maker"
    local RA = "sbz_resources:robotic_arm"
    local EC = "sbz_resources:emittrium_circuit"
    local Ne = "sbz_meteorites:neutronium"
    local Au = "pipeworks:autocrafter"
    local St = "sbz_resources:storinator"
    core.register_craft({
        output = Meteorite_Maker,
        recipe = {
            { RA, EC, RA },
            { Ne, Ne, Ne },
            { Au, St, Au },
        },
    })
end
