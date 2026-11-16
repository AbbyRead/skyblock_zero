--[[
old description, i like it enough to keep:
  "like the digibuilder... but better... yea!
   more overpowered!!"

Now it's not like the digibuilder at all
]]
local S = core.get_translator("sbz_luacontroller_devices")
local hash = core.hash_node_position

local power_per_action = 250 -- good luck supplying this :3

local queue_max = 50
local range = 20

local function get_index(inv, item)
    if not item:is_known() then return false end
    local list = inv:get_list("main")

    for i, inv_item in ipairs(list) do
        inv_item:set_count(1)
        inv_item:set_wear(1)
        if item:equals(inv_item) then return i end
    end
    return false
end

-- Define max valid rotations per paramtype2; unlisted types are rejected.
local rotation_max_by_paramtype2 = {
    facedir = 23,
    colorfacedir = 23,
    ["4dir"] = 3,
    color4dir = 3,
    wallmounted = 7,
    colorwallmounted = 7,
    degrotate = 239,
    colordegrotate = 23,
}

-- Set rotation bits at `pos` based on paramtype2, preserving color. Return false if invalid.
local function set_node_rotation(pos, rotation)
    local node = core.get_node(pos)
    local node_def = core.registered_nodes[node.name]
    if not node_def then return false end

    local max = rotation_max_by_paramtype2[node_def.paramtype2]
    if not max or rotation < 0 or rotation > max then return false end

    local new_param2
    if core.is_colored_paramtype(node_def.paramtype2) then
        new_param2 = (core.strip_param2_color(node.param2, node_def.paramtype2) or 0) + rotation
    else
        new_param2 = rotation
    end
    core.swap_node(pos, { name = node.name, param1 = node.param1, param2 = new_param2 })
    return true
end

-- Not necessarily building
local function place(pos, player, inv, index, dir)
    local item = inv:get_stack("main", index)
    local item_def = item:get_definition()
    if not item_def.on_place then return end

    local pointed_thing = {
        above = pos,
        under = vector.add(pos, dir),
        type = "node",
    }

    local leftover = item_def.on_place(item, player, pointed_thing)
    inv:set_stack("main", index, leftover or item)
end

local function punch(pos, node, player, dir)
    local node_def = core.registered_nodes[node.name]
    if not node_def then return end
    if not node_def.on_punch then return end

    local pointed_thing = {
        above = pos,
        under = vector.add(pos, dir),
        type = "node",
    }

    node_def.on_punch(pos, node, player, pointed_thing)
end

-- inspired by pipeworks
local function dig(pos, node, player, dir)
    local item = player:get_wielded_item()
    if item:get_definition().on_use then
        local pointed = {
            above = pos,
            type = "node",
            under = vector.add(pos, dir),
        }

        item = item:get_definition().on_use(item, player, pointed) or item
        player:set_wielded_item(item)
        return
    end

    local def = core.registered_nodes[node.name]
    if not def then return end
    if not def.on_dig then return end

    local tool = item:get_tool_capabilities()
    if not core.get_dig_params(def.groups, tool).diggable then
        local hand = ItemStack():get_tool_capabilities()
        if not core.get_dig_params(def.groups, hand).diggable then return end
    end

    if def.on_dig(pos, node, player) == false then return end
    local sound = def.sounds and def.sounds.dug
    if sound then core.sound_play(sound, { pos = pos }, true) end
end

local builder_queues = {}

sbz_api.register_machine("sbz_luacontroller_devices:builder", {
    description = S("Lua Builder"),
    info_extra = {
        S("Allows luacontrollers to interact with the world"),
        ("Can place/dig/punch %s items every 0.25 seconds, at the cost of %sCj per action"):format(
            queue_max,
            power_per_action
        ),
        S("Yes it is overpowered, have some fun"),
    },
    tiles = {
        "luac_lua_builder.png",
    },
    groups = { matter = 1, ui_luacs = 1, sbz_machine_subticking = 1 },
    on_construct = function(pos)
        local meta = core.get_meta(pos)
        meta:get_inventory():set_size("main", 32)
        meta:set_string(
            "formspec",
            [[
                formspec_version[7]
                size[8.2,9]
                style_type[list;spacing=.2;size=.8]
                list[context;main;0.2,0.2;8,4;]
                list[current_player;main;0.2,5;8,4;]
                listring[]
            ]]
        )
    end,
    after_place_node = function(pos, placer)
        core.get_meta(pos):set_string("owner", placer:get_player_name())
        pipeworks.after_place(pos)
    end,

    on_punch = function(pos, _, player)
        vizlib.draw_cube(pos, range + 0.5, { player = player })
    end,

    input_inv = "main",
    output_inv = "main",
    action = function()
        return 0
    end,
    action_subtick = function(pos, _, meta, supply, demand)
        local net = supply - demand

        local queued_events = builder_queues[hash(pos)]
        if not queued_events or #queued_events == 0 then
            meta:set_string("infotext", S("No events, idle."))
            return 0
        end

        local queue_can_handle = math.floor(net / (queue_max * power_per_action))
        if queue_can_handle == 0 then
            meta:set_string("infotext", "")
            return 0
        end
        queue_can_handle = math.min(queue_max, queue_can_handle, #queued_events)

        local inv = meta:get_inventory()
        local owner = meta:get_string("owner")
        local protected_count = 0

        -- LuaJIT only code because `goto`
        for i = 1, queue_can_handle do
            local cmd = queued_events[i]
            local item = ItemStack(cmd.item)
            item:set_count(1)
            item:set_wear(1)

            local inv_index = get_index(inv, item)
            if not inv_index then goto continue end

            -- there is no *supported* way to set the wield index of a fakelib player
            -- and fake players are very inexpensive to create, they are just fancy tables
            local player = fakelib.create_player({
                name = owner,
                inventory = inv,
                wield_list = "main",
                wield_index = inv_index,
                position = pos,
            })

            if core.is_protected(cmd.pos, owner) then
                protected_count = protected_count + 1
                goto continue
            end

            local node = sbz_api.get_or_load_node(cmd.pos)
            local node_def = core.registered_nodes[node.name]
            if node_def == nil then goto continue end

            if cmd.type == "place" then
                place(cmd.pos, player, inv, inv_index, cmd.dir)

                if cmd.rotation ~= nil then set_node_rotation(cmd.pos, cmd.rotation) end
            elseif cmd.type == "dig" then
                dig(cmd.pos, node, player, cmd.dir)
            elseif cmd.type == "punch" then
                punch(cmd.pos, node, player, cmd.dir)
            end
            ::continue::
        end
        builder_queues[hash(pos)] = nil

        -- Notify player that the builder is failing to place, dig, etc.
        if protected_count > 0 and owner ~= "" then
            core.sound_play(
                { name = "gen_error_fart", gain = 0.5, pitch = 1.0 },
                { to_player = owner, pos = pos, max_hear_distance = 32 }
            )
            core.chat_send_player(
                owner,
                S("Lua Builder at @1 blocked by protection (@2 action(s)).", core.pos_to_string(pos), protected_count)
            )
        end

        meta:set_string(
            "infotext",
            ("Lua Builder\nDoing: %s things\nConsuming: %s Cj"):format(
                queue_can_handle,
                queue_can_handle * power_per_action
            )
        )
        return queue_can_handle * power_per_action
    end,

    _luacomm_receive = function(pos, msg, _)
        if type(msg) ~= "table" then return end
        if type(msg.type) ~= "string" then return end

        -- Previously there used to be seeing and moving, but that was removed because this node is already doing too much
        -- Also unified using and digging

        if
            not (
                msg.type == "place" --
                or msg.type == "dig"
                or msg.type == "punch"
            )
        then
            return
        end

        -- doing this because i don't want whatever garbage data the luacontroller adds to a table into the queue

        if not sbz_luacs.is_vector(msg.pos) then return end
        if not sbz_luacs.in_square_area(pos, msg.pos, range) then return end

        if not type(msg.item) == "string" then return end

        msg.dir = msg.dir or vector.zero()
        if type(msg.dir) ~= "table" then return end

        if
            not ( -- valid directions
                vector.equals(msg.dir, vector.new(0, 0, 0))
                or vector.equals(msg.dir, vector.new(0, 1, 0))
                or vector.equals(msg.dir, vector.new(0, -1, 0))
                or vector.equals(msg.dir, vector.new(1, 0, 0))
                or vector.equals(msg.dir, vector.new(-1, 0, 0))
                or vector.equals(msg.dir, vector.new(0, 0, 1))
                or vector.equals(msg.dir, vector.new(0, 0, -1))
            )
        then
            return
        end

        -- Apply optional rotation to the placed node.
        -- Provide paramtype2 rotation bits (0-255).
        -- Precise validation happens later in `set_node_rotation`.
        local rotation
        if msg.type == "place" and msg.rotation ~= nil then
            if type(msg.rotation) ~= "number" then return end
            rotation = math.floor(msg.rotation)
            if rotation < 0 or rotation > 255 then return end
        end

        local queued_cmd = {
            type = msg.type,
            pos = msg.pos,
            item = msg.item,
            dir = msg.dir,
            rotation = rotation, -- rotation value bits from param2
        }

        local queued_events = builder_queues[hash(pos)] or {}
        if #queued_events <= queue_max then
            table.insert(queued_events, queued_cmd)
            builder_queues[hash(pos)] = queued_events
        end
    end,
})

do -- Builder recipe scope
    local Builder = "sbz_luacontroller_devices:builder"
    local PB = "sbz_resources:phlogiston_blob"
    local LC = "sbz_luacontroller:luacontroller_off"
    local Pu = "pipeworks:puncher"
    local De = "pipeworks:deployer"
    local NB = "pipeworks:nodebreaker"
    core.register_craft({
        output = Builder,
        recipe = {
            { PB, LC, PB },
            { Pu, De, NB },
            { Pu, De, NB },
        },
    })
end

mesecon.register_on_mvps_move(function(moved_nodes)
    for i = 1, #moved_nodes do
        local moved_node = moved_nodes[i]
        if builder_queues[hash(moved_node.oldpos)] then
            builder_queues[hash(moved_node.pos)] = builder_queues[hash(moved_node.oldpos)]
            builder_queues[hash(moved_node.oldpos)] = nil
        end
    end
end)
