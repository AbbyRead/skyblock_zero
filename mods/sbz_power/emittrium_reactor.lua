-- Generic reactor API (lives in sbz_power, usable by any mod that depends on it)
-- Nodes are named "<mod_name>:<name>_reactor_<part>". mod_name defaults to the
-- mod that is calling register_reactor.
-- Optional: node_prefix (replaces "<mod_name>:<name>_reactor_"),
-- recipes = { shell = ..., glass = ..., core = ... }, achievement = "quest id"
--
-- sbz_api.register_reactor({
--     size = 9,
--     name = "emittrium",
--     description = "Emittrium",
--     power_gen = 1000,
--     main_mat = "sbz_resources:raw_emittrium",
--     glass_mat = "sbz_resources:emittrium_glass",
--     fuel_amount = 16,
--     water_needed = 1,
--     coolant_type = "sbz_resources:water_source",
--     timer = 20,
--     color = "#FFA463",
--     previous_tier = "phlogiston",   -- same mod, or use the two lines below
--     previous_shell = "sbz_power:reactor_shell",
--     previous_core = "sbz_power:reactor_core_off",
-- })

local S = core.get_translator("sbz_power")

sbz_api.registered_reactors = sbz_api.registered_reactors or {}

local function reactor_id(def, suffix)
    return def.node_prefix .. suffix
end

local function get_core_node(def, on)
    if on then
        return reactor_id(def, "core_on")
    end
    return reactor_id(def, "core_off")
end

local function is_core(def, target)
    local node = target and sbz_api.get_node_force(target)
    return node ~= nil and (node.name == get_core_node(def, true) or node.name == get_core_node(def, false))
end

-- Links to the core are stored as offsets from the node holding them
-- (<key>_offset), not as positions, so a reactor moved together with its meta
-- (the camps mod) keeps working. Links saved as positions are converted when
-- first read, if they still point at a core.
local function set_link(pos, meta, key, target)
    meta:set_string(key, "")
    meta:set_string(key .. "_offset", target and vector.to_string(vector.subtract(target, pos)) or "")
end

-- the linked core, if it is still there
local function get_core_link(def, pos, meta, key)
    local target
    local offset = vector.from_string(meta:get_string(key .. "_offset"))
    if offset then
        target = vector.add(pos, offset)
    else
        target = vector.from_string(meta:get_string(key))
        if not target then return end
        if not is_core(def, target) then target = nil end
        set_link(pos, meta, key, target)
    end
    if is_core(def, target) then return target end
end

local function get_half_size(def)
    return math.floor(def.size / 2)
end

local function get_structure_positions(pos, def)
    local half = get_half_size(def)
    local start = vector.subtract(pos, { x = half, y = half, z = half })
    local positions = {}

    for x = start.x, start.x + def.size - 1 do
        for y = start.y, start.y + def.size - 1 do
            for z = start.z, start.z + def.size - 1 do
                positions[#positions + 1] = vector.new(x, y, z)
            end
        end
    end

    return positions
end

local function find_reactor_parts(pos, def)
    local nodes = {
        info = nil,
        power = nil,
        fuel = nil,
        coolant = nil,
        n_shells = 0,
    }

    local err

    for _, vec in ipairs(get_structure_positions(pos, def)) do
        local node = sbz_api.get_node_force(vec).name
        local group = core.get_item_group(node, "reactor_shell")

        if group > 0 then
            nodes.n_shells = nodes.n_shells + group
        end

        if node == reactor_id(def, "power_port") then
            if nodes.power then
                err = S("You can't have more than 1 power port")
            else
                nodes.power = vec
            end
        elseif node == reactor_id(def, "infoscreen") then
            if nodes.info then
                err = S("You can't have more than 1 infoscreen")
            else
                nodes.info = vec
            end
        elseif node == reactor_id(def, "item_input") then
            if nodes.fuel then
                err = S("You can't have more than 1 fuel input")
            else
                nodes.fuel = vec
            end
        elseif node == reactor_id(def, "coolant_port") then
            if nodes.coolant then
                err = S("You can't have more than 1 coolant port")
            else
                nodes.coolant = vec
            end
        end
    end

    return nodes, err
end

local function make_infoscreen_on_formspec(meta)
    local function barchart_this_number(x, max)
        if max <= 0 then return 0 end
        return math.min((x / max) * 9, 9)
    end

    return string.format(
        [[
formspec_version[7]
size[12,12]

label[0.2,2.5;Coolant]
box[2.2,2;9,1;grey]
box[2.2,2;%s,1;blue]

label[0.2,3.6;Fuel]
box[2.2,3.2;9,1;grey]
box[2.2,3.2;%s,1;cyan]
button[0.2,10.8;5,1;turn_off;Turn off the reactor]
button[6.8,10.8;5,1;relink;Re-Link]
tooltip[relink;Use if 2 infoscreens are linked to the same reactor core]
]],
        barchart_this_number(meta:get_int("water_level"), 100),
        barchart_this_number(meta:get_int("fuel_level"), 256)
    )
end

local function make_infoscreen_off_formspec(meta)
    local err = meta:get_string("err")
    if err ~= "" then
        err = "label[0.2,2.5;Error: " .. core.formspec_escape(err) .. "]"
    end

    local size = 3
    if err == "" then size = 2 end

    return string.format(
        [[
formspec_version[7]
size[6,%s]
button[0,0;6,2;turn_on;Turn on the reactor]
%s
]],
        size,
        err
    )
end

local function explode(pos)
    local owner = core.get_meta(pos):get_string("owner")

    core.sound_play({ name = "distant-explosion-47562", gain = 0.4 })
    sbz_api.explode(pos, 32, 1.5, false, owner)

    core.add_particlespawner({
        time = 1,
        amount = 9000,
        pos = pos,
        radius = 1,
        drag = 0.2,
        glow = 14,
        exptime = { min = 2, max = 10 },
        size = { min = 3, max = 6 },
        texture = "reactor_explosion_particle.png",
        attract = {
            kind = "point",
            origin = pos,
            strength = { min = -20, max = 0 },
        },
        acc = { x = 0, y = -3, z = 0 },
        collisiondetection = true,
    })
end

sbz_api.reactor_explode = explode

function sbz_api.register_reactor(def)
    assert(type(def) == "table", "register_reactor requires a table")
    assert(type(def.size) == "number", "reactor size is required")
    assert(def.size >= 3 and def.size % 2 == 1, "reactor size must be an odd number >= 3")
    assert(type(def.name) == "string", "reactor name is required")
    assert(type(def.description) == "string", "reactor description is required")
    assert(type(def.power_gen) == "number", "reactor power_gen is required")
    assert(type(def.main_mat) == "string", "reactor main_mat is required")
    assert(type(def.glass_mat) == "string", "reactor glass_mat is required")
    assert(type(def.fuel_amount) == "number", "reactor fuel_amount is required")
    assert(type(def.water_needed) == "number", "reactor water_needed is required")
    assert(type(def.timer) == "number", "reactor timer is required")
    assert(type(def.color) == "string", "reactor color is required")
    assert(type(def.coolant_type) == "string", "reactor coolant_type is required")
    local recipes = def.recipes or {}
    assert(def.previous_tier
        or ((def.previous_shell or recipes.shell) and (def.previous_core or recipes.core)),
        "reactor needs previous_tier, previous_shell/core, or shell/core recipes")

    def.mod_name = def.mod_name or core.get_current_modname()
    local id = def.mod_name .. ":" .. def.name
    def.node_prefix = def.node_prefix or (id .. "_reactor_")
    assert(not sbz_api.registered_reactors[id], "reactor already registered: " .. id)

	local reactor_shell_texture = "(blank.png^[invert:rgba^[multiply:"..def.color.."^reactor_shell.png)"

    local shell = reactor_id(def, "shell")
    local glass = reactor_id(def, "glass")
    local fuel_input = reactor_id(def, "item_input")
    local core_name = reactor_id(def, "core")
    local infoscreen = reactor_id(def, "infoscreen")
    local power_port = reactor_id(def, "power_port")
    local coolant_port = reactor_id(def, "coolant_port")

	local function core_tick(pos)
		local meta = core.get_meta(pos)
		local tickcount = meta:get_int("tickcount") or 0

		if tickcount >= def.timer then
			tickcount = 0
			meta:set_int("tickcount", 0)
		else
			meta:set_int("tickcount", tickcount + 1)
		end

		local nodes, err = find_reactor_parts(pos, def)
		local required_shells = def.size ^ 3

		if nodes.n_shells ~= required_shells then
			err = S("Not enough shells/glass")
		end

		if not nodes.fuel then
			err = S("No fuel input?")
		end

		if not nodes.coolant then
			err = S("No coolant input?")
		end

		if not nodes.power then
			err = S("No power input/output?")
		end

		if not nodes.info then
			core.chat_send_player(
				meta:get_string("owner"),
				S("You forgot to put up an infoscreen in this reactor (or somehow it wasn't detected)")
			)
			sbz_api.turn_off(pos)
			return
		end

		-- Run every check first, so nothing is consumed by a reactor that can't run
		local fuel_inv, fuel_stack

		if not err then
			fuel_inv = core.get_meta(nodes.fuel):get_inventory()
			fuel_stack = fuel_inv:get_stack("main", 1)
			if fuel_stack:get_name() ~= def.main_mat and fuel_stack:get_name() ~= "" then
				err = S("Wrong fuel")
			elseif tickcount == 0 and fuel_stack:get_count() < def.fuel_amount then
				err = S("Not enough fuel")
			end
		end

		local watermeta, waterinv

		if not err then
			watermeta = core.get_meta(nodes.coolant)
			waterinv = core.deserialize(watermeta:get_string("liquid_inv"))
			if not waterinv or not waterinv[1] or waterinv[1].count < def.water_needed then
				err = S("Not enough coolant")
			end
		end

		local infometa = core.get_meta(nodes.info)
		infometa:set_string("err", err or "")

		if err then
			sbz_api.turn_off(pos)
			return
		end

		local powermeta = core.get_meta(nodes.power)
		set_link(nodes.power, powermeta, "linked_coords", pos)

		-- All checks passed: consume fuel (once per cycle) and coolant
		if tickcount == 0 then
			fuel_stack:set_count(fuel_stack:get_count() - def.fuel_amount)
			fuel_inv:set_stack("main", 1, fuel_stack)
		end

		waterinv[1].count = math.max(waterinv[1].count - def.water_needed, 0)
		watermeta:set_string("liquid_inv", core.serialize(waterinv))

		infometa:set_int("water_level", waterinv[1].count)
		infometa:set_int("fuel_level", fuel_stack:get_count())

		core.registered_nodes[reactor_id(def, "infoscreen")].on_reactor_update(nodes.info)
		if def.achievement then
			unlock_achievement(meta:get_string("owner"), def.achievement)
		end
	end

    core.register_node(shell, {
        description = S(def.description .. " Reactor Shell"),
        sounds = sbz_audio.machine(),
        info_extra = S("Used for the " .. def.description .. " reactor"),
        tiles = {
            def.name.."_reactor_shell.png",
            "blank.png^[invert:rgba^[multiply:"..def.color,
        },
        drawtype = "glasslike_framed",
        paramtype = "light",
        groups = { matter = 1, reactor_shell = 1, explody = 1, charged = 1 },
    })
    -- Thx Abby for the Simple Scopes :3
    do -- Reactor Shell recipe scope
		local Reactor_Shell = reactor_id(def, "shell")
		local Prc = def.previous_shell or (def.previous_tier and def.mod_name .. ":" .. def.previous_tier .. "_reactor_shell")
		local CC = "sbz_resources:compressed_core_dust"
		local RE = def.main_mat
		core.register_craft({
			output = Reactor_Shell,
			recipe = recipes.shell or {
				{ CC, RE, CC },
				{ RE, Prc, RE },
				{ CC, RE, CC },
			},
		})
	end

    core.register_node(glass, {
        description = S(def.description .. " Reactor Glass"),
        info_extra = S("Decorative; acts like a shell"),
        tiles = {
            def.name.."_reactor_shell.png",
            "blank.png",
        },
        sounds = sbz_audio.glass(),
        drawtype = "glasslike_framed",
        paramtype = "light",
        groups = { matter = 1, reactor_shell = 1, explody = 1, charged = 1 },
    })
    
    do -- Reactor Glass recipe scope
		local Reactor_Glass = reactor_id(def, "glass")
		local Ch = def.main_mat
		local EG = def.glass_mat
		local RS = reactor_id(def, "shell")
		core.register_craft({
			output = Reactor_Glass,
			recipe = recipes.glass or {
				{ Ch, EG, Ch },
				{ EG, RS, EG },
				{ Ch, EG, Ch },
			},
		})
	end

    core.register_node(fuel_input, {
        description = S(def.description .. " Reactor Fuel Input"),
        sounds = sbz_audio.machine(),
        info_extra = S("Supplies fuel to the reactor core"),
        groups = { matter = 1, reactor_shell = 1, tubedevice = 1, tubedevice_receiver = 1, explody = 1, charged = 1 },
        tiles = {
            reactor_shell_texture,
            reactor_shell_texture,
            reactor_shell_texture,
            reactor_shell_texture,
            reactor_shell_texture,
            def.name.."_reactor_item_input.png",
        },
        paramtype2 = "4dir",
        after_place_node = pipeworks.after_place,
        after_dig_node = pipeworks.after_dig,
        on_construct = function(pos)
            local inv = core.get_meta(pos):get_inventory()
            inv:set_size("main", 1)
        end,
        tube = {
            insert_object = function(pos, node, stack, direction, owner)
                if stack:get_name() ~= def.main_mat then return stack end
                local inv = core.get_meta(pos):get_inventory()
                return inv:add_item("main", stack)
            end,
            can_insert = function(pos, node, stack, direction, owner)
                if stack:get_name() ~= def.main_mat then return false end
                local inv = core.get_meta(pos):get_inventory()
                return inv:room_for_item("main", stack:peek_item(1))
            end,
            connect_sides = { left = 1, right = 1, top = 1, bottom = 1, back = 1, front = 1 },
        },
    })
    
    do -- Reactor Emittrium Input recipe scope
		local Reactor_Emittrium_Input = reactor_id(def, "item_input") -- Only takes emittrium
		local BT = "pipeworks:tube_1" -- ("Basic Tube" in-game)
		local RC = "sbz_resources:retaining_circuit"
		local RS = reactor_id(def, "shell")
		core.register_craft({
			output = Reactor_Emittrium_Input,
			recipe = {
				{ BT, RC, RS },
			},
		})
	end

    sbz_api.register_stateful(core_name, {
        description = S(def.description .. " Reactor Core"),
        sounds = sbz_audio.machine(),
        info_extra = S("Don't let it explode!").. "\nBuild in a "..def.size.."x"..def.size.."x"..def.size,
        tiles = {
            def.name.."_reactor_core.png",
        },
        groups = { matter = 1, reactor_shell = 1, explody = 1, charged = 1 },
        after_place_node = function(pos, placer)
            core.get_meta(pos):set_string("owner", placer:get_player_name())
        end,
        on_turn_on = function(pos)
            core.get_meta(pos):set_int("tickcount", 0)
        end,
        on_turn_off = function(pos)
            core.get_meta(pos):set_int("tickcount", 0)
        end,
    }, {
        light_source = 14,
    })
    
    do -- Reactor Core recipe scope
		local Reactor_Core = reactor_id(def, "core_off")
		local RS = reactor_id(def, "shell")
		local PC = def.previous_core or (def.previous_tier and def.mod_name .. ":" .. def.previous_tier .. "_reactor_core_off")
		local Ne = "sbz_asteroids:neutronium"
		core.register_craft({
			output = Reactor_Core,
			recipe = recipes.core or {
				{ RS, Ne, RS },
				{ Ne, PC, Ne },
				{ RS, Ne, RS },
			},
		})
	end

    core.register_node(infoscreen, {
        description = S(def.description .. " Reactor Infoscreen"),
        sounds = sbz_audio.machine(),
        paramtype2 = "4dir",
        tiles = {
            reactor_shell_texture,
            reactor_shell_texture,
            reactor_shell_texture,
            reactor_shell_texture,
            reactor_shell_texture,
            def.name.."_reactor_infoscreen.png",
        },
        groups = { matter = 1, reactor_shell = 1, explody = 1, charged = 1 },
        on_rightclick = function(pos)
            local meta = core.get_meta(pos)
            -- relink right away if the linked core is gone (e.g. moved)
            if meta:get_int("linked") ~= 0 and not get_core_link(def, pos, meta, "linked_pos") then
                meta:set_int("linked", 0)
            end
            if meta:get_int("linked") == 0 then
                local nodes = core.find_nodes_in_area(
                    vector.subtract(pos, vector.new(get_half_size(def), get_half_size(def), get_half_size(def))),
                    vector.add(pos, vector.new(get_half_size(def), get_half_size(def), get_half_size(def))),
                    { get_core_node(def, false), get_core_node(def, true) },
                    true
                )

                local firstpos
                if nodes[get_core_node(def, false)] then
                    firstpos = nodes[get_core_node(def, false)][1]
                elseif nodes[get_core_node(def, true)] then
                    firstpos = nodes[get_core_node(def, true)][1]
                end

                if not firstpos then
                    meta:set_string("infotext", S("No reactor core nearby"))
                    meta:set_string("formspec", "")
                    return
                end

                set_link(pos, meta, "linked_pos", firstpos)
                meta:set_int("linked", 1)
            end

            local linkedpos = get_core_link(def, pos, meta, "linked_pos")
            if not linkedpos then
                meta:set_int("linked", 0)
                meta:set_string("formspec", "")
                return
            end

            if not sbz_api.is_on(linkedpos) then
                meta:set_string("infotext", S("Linked but off"))
                meta:set_string("formspec", make_infoscreen_off_formspec(meta))
            else
                meta:set_string("infotext", S("Linked"))
                meta:set_string("formspec", make_infoscreen_on_formspec(meta))
            end
        end,
        on_receive_fields = function(pos, formname, fields, sender)
            local meta = core.get_meta(pos)
            if meta:get_int("linked") == 0 then
                meta:set_string("formspec", "")
                return
            end

            local linkedpos = get_core_link(def, pos, meta, "linked_pos")
            if not linkedpos then
                meta:set_int("linked", 0)
                meta:set_string("formspec", "")
                return
            end

            if fields.turn_on then
                sbz_api.turn_on(linkedpos)
                meta:set_string("infotext", S("Linked"))
                meta:set_string("formspec", make_infoscreen_on_formspec(meta))
            elseif fields.turn_off then
                sbz_api.turn_off(linkedpos)
                meta:set_string("infotext", S("Linked but off"))
                meta:set_string("formspec", make_infoscreen_off_formspec(meta))
            elseif fields.relink then
                meta:set_int("linked", 0)
                meta:set_string("formspec", "")
                meta:set_string("infotext", "")
            end
        end,
        on_reactor_update = function(pos)
            local meta = core.get_meta(pos)
            meta:set_string("formspec", make_infoscreen_on_formspec(meta))
        end,
    })

	do -- Reactor Infoscreen recipe scope
		local Reactor_Infoscreen = reactor_id(def, "infoscreen")
		local RG = reactor_id(def, "glass")
		local RS = reactor_id(def, "shell")
		local CO = "sbz_power:connector_off"
		core.register_craft({
			output = Reactor_Infoscreen,
			recipe = {
				{ RG, RS, CO },
			},
		})
	end

    sbz_api.register_generator(power_port, {
        description = S(def.description .. " Reactor Power Port"),
        sounds = sbz_audio.machine(),
        paramtype2 = "4dir",
        tiles = {
            reactor_shell_texture,
            reactor_shell_texture,
            reactor_shell_texture,
            reactor_shell_texture,
            reactor_shell_texture,
            def.name.."_reactor_powerport.png",
        },
        info_generated = def.power_gen,
        groups = { matter = 1, reactor_shell = 1, pipe_connects = 1, explody = 1, charged = 1 },
        connect_sides = { "front" },
        action = function(pos, node, meta, supply, demand)
            local reactor_pos = get_core_link(def, pos, meta, "linked_coords")
            if not reactor_pos then return 0 end
            if sbz_api.is_on(reactor_pos) then
                return def.power_gen
            end
            return 0
        end,
        disallow_pipeworks = true,
    })
    do -- Reactor Power Port recipe scope
		local Reactor_Power_Port = reactor_id(def, "power_port")
		local PP = "sbz_power:power_pipe"
		local RS = reactor_id(def, "shell")
		local Ch = "sbz_power:simple_charged_field"
		core.register_craft({
			output = Reactor_Power_Port,
			recipe = {
				{ PP, RS, Ch },
			},
		})
	end

    core.register_node(coolant_port, {
        description = S(def.description .. " Reactor Coolant Port"),
        sounds = sbz_audio.machine(),
        info_extra = S("Provide it water"),
        paramtype2 = "4dir",
        tiles = {
            reactor_shell_texture,
            reactor_shell_texture,
            reactor_shell_texture,
            reactor_shell_texture,
            reactor_shell_texture,
            def.name.."_reactor_coolantport.png",
        },
        groups = { matter = 1, reactor_shell = 1, fluid_pipe_connects = 1, fluid_pipe_stores = 1, explody = 1, charged = 1 },
        connect_sides = { "front" },
        on_construct = function(pos)
            core.get_meta(pos):set_string(
                "liquid_inv",
                core.serialize({
                    max_count_in_each_stack = 100,
                    [1] = {
                        name = def.coolant_type,
                        count = 0,
                        can_change_name = false,
                    },
                })
            )
        end,
        on_liquid_inv_update = function(pos, lqinv) end,
    })
    do -- Reactor Coolant Port recipe scope
		local Reactor_Coolant_Port = reactor_id(def, "coolant_port")
		local FP = "sbz_power:fluid_pipe"
		local FT = "sbz_power:fluid_tank"
		local RS = reactor_id(def, "shell")
		core.register_craft({
			output = Reactor_Coolant_Port,
			recipe = {
				{ FP, FT, RS },
			},
		})
	end

    core.register_abm({
        nodenames = { get_core_node(def, true) },
        action = core_tick,
        interval = 1,
        chance = 1,
    })

    sbz_api.registered_reactors[id] = def
    return def
end

do
	local shell = "sbz_power:reactor_shell"
	local CC = "sbz_resources:compressed_core_dust"
	local RE = "sbz_resources:raw_emittrium"
	local Ch = "sbz_power:simple_charged_field"
	local EG = "sbz_resources:emittrium_glass"
	local Ne = "sbz_asteroids:neutronium"

	sbz_api.register_reactor({
		name = "emittrium",
		description = "Emittrium",
		node_prefix = "sbz_power:reactor_", -- keeps the existing node names
		size = 3,
		power_gen = 1200,
		main_mat = RE,
		glass_mat = EG,
		coolant_type = "sbz_resources:water_source",
		fuel_amount = 16,
		water_needed = 1,
		timer = 30,
		color = "#639bFF",
		achievement = "qid_building_the_emittrium_reactor_and_turning_it_on",
		recipes = {
			shell = { { CC, RE, CC }, { RE, CC, RE }, { CC, RE, CC } },
			glass = { { Ch, EG, Ch }, { EG, shell, EG }, { Ch, EG, Ch } },
			core = { { shell, shell, shell }, { shell, Ne, shell }, { shell, shell, shell } },
		},
	})
end
