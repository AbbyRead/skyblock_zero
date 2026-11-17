--[[
    sbz_area_containers - Implements "area containers" for Skyblock: Zero
    Copyright (C) 2026 frogTheSecond
    Copyright (C) 2026 lnee
    Copyright (C) 2026 ilikecats

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published by
    the Free Software Foundation, either version 3 of the License, or
    (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with this program.  If not, see <https://www.gnu.org/licenses/>.
]]

-- This entire mod is contained within a single file, with sections being separated by comments

local S = core.get_translator("sbz_area_containers")

---======================----
--- === CONFIGURATION === ---
---======================----

local mapgen_limit = assert(tonumber(core.settings:get("mapgen_limit")) - 200) -- mapgen_limit is not entirely accurate
local rooms_y_level = -15000
local min_rooms_y_level = -28000

local base_room_size = vector.new(16, 16, 16)
local base_room_exit_pos = vector.new(2, 2, 0)
local base_room_power_input_pos = vector.new(base_room_size.x - 3, 2, 0)
local base_room_spawn_pos = vector.new(2, 1, 1)
local save_interval = 100 -- in seconds
local max_areas_per_player = 100

--- for some reason vector.divide is not this?
local divide_vector, multiply_vector
do
    -- in a do-block so it's easier to view
    function divide_vector(v1, v2)
        v1 = vector.copy(v1)
        v1.x = v1.x / v2.x
        v1.y = v1.y / v2.y
        v1.z = v1.z / v2.z
        return v1
    end
    function multiply_vector(v1, v2)
        v1 = vector.copy(v1)
        v1.x = v1.x * v2.x
        v1.y = v1.y * v2.y
        v1.z = v1.z * v2.z
        return v1
    end
end

-- Area in the world reserved for rooms
local room_world_area = {
    min = vector.new(-mapgen_limit, min_rooms_y_level, -mapgen_limit),
    max = vector.new(mapgen_limit, rooms_y_level, mapgen_limit),
}

---======================----
-- === SAVING/LOADING === ---
---======================----

sbz_room_containers = {
    room_areastore = AreaStore(),
    player_container_ids = {},
    room_container_links = {},
}

-- WARN: saving of areas may be unreliable and is relying on experimental luanti stuff (areastore:to_file), have backups!

local WP = core.get_worldpath()
local save_path = WP .. "/sbz_area_containers_"

local function save()
    sbz_room_containers.room_areastore:to_file(save_path .. "areastore") -- I am not using core.serialize on areastore:to_string because that will uhh, that may 2x the file size probably and take too long
    local data = {
        player_container_ids = sbz_room_containers.player_container_ids,
        room_container_links = sbz_room_containers.room_container_links,
    }
    local serialized = core.serialize(data)
    if not core.safe_file_write(save_path .. "data", serialized) then
        core.log("error", "Failed to save sbz_area_containers rooms!")
    end
end

local function load()
    local room_areastore_path = save_path .. "areastore"
    if not core.path_exists(room_areastore_path) then return end
    sbz_room_containers.room_areastore:from_file(room_areastore_path)
    local data_file_path = save_path .. "data"
    local data_file, errmsg = io.open(data_file_path)
    if not data_file then
        -- both should be available, not one or the other.
        core.log("error", "Failed to open " .. data_file_path .. ": " .. errmsg)
        return
    end
    local data = core.deserialize(data_file:read("*a"))
    data_file:close()

    if data then
        sbz_room_containers.player_container_ids = data.player_container_ids
        sbz_room_containers.room_container_links = data.room_container_links
    end
end
load()

core.register_on_shutdown(save)

local time = 0
core.register_globalstep(function(dtime)
    time = time + dtime
    if time > save_interval then
        save()
        time = 0
    end
end)

----=================================----
--- === THE ACTUAL IMPLEMENTATION === ---
----=================================----

---@diagnostic disable-next-line: lowercase-global
sbz_area_containers = {}
sbz_area_containers.areasstore = sbz_room_containers.room_areastore
sbz_area_containers.player_container_ids = sbz_room_containers.player_container_ids
sbz_area_containers.player_container_formloc = {}

local old_activate_safetynet = sbz_api.activate_safetynet
---@param player_name string
---@param pos vector
---@return boolean
local function activate_safetynet(player_name, pos)
    if old_activate_safetynet(player_name, pos) == false then return false end
    local rooms = sbz_room_containers.room_areastore:get_areas_for_pos(pos, false, false)
    if next(rooms) then return false end
    return true
end
sbz_api.activate_safetynet = activate_safetynet

local function get_new_room_pos(room_world_area, room_size)
    local pos

    for _ = 1, 10 do
        pos = multiply_vector(
            vector.random_in_area(
                divide_vector(room_world_area.min, room_size),
                divide_vector(room_world_area.max, room_size)
            ),
            room_size
        )
        if
            not (
                next(sbz_room_containers.room_areastore:get_areas_for_pos(pos, false, false))
                or core.is_protected(pos, "")
            )
        then
            break
        end
    end
    if not pos then return false end
    return pos
end

local function is_connected_id(id)
    local link = sbz_room_containers.room_container_links[id]
    if link == nil then return false end
    local pos = core.get_position_from_hash(link)
    if pos == nil then return false end
    if core.get_item_group(sbz_api.get_or_load_node(pos).name, "container_link") ~= 1 then return false end
    local meta = core.get_meta(pos)
    if meta:get_int("id") ~= id then return false end
    return true
end

function sbz_area_containers.new_room(player_name, data)
    local room_size = data.room_size
    local room_spawn_pos = data.room_spawn_pos

    local room_world_area = {
        min = vector.new(-mapgen_limit, min_rooms_y_level, -mapgen_limit),
        max = vector.new(mapgen_limit, rooms_y_level, mapgen_limit),
    }
    room_world_area.min = multiply_vector(vector.floor(divide_vector(room_world_area.min, room_size)), room_size)
    room_world_area.max = multiply_vector(vector.floor(divide_vector(room_world_area.max, room_size)), room_size)

    -- If any of these are nil they should not spawn.
    local room_exit_pos = data.room_exit_pos
    local room_power_input_pos = data.room_power_input_pos

    local container_ids = sbz_room_containers.player_container_ids[player_name] or {}
    if #container_ids >= max_areas_per_player then
        core.chat_send_player(player_name, (S("You may only have %s areas")):format(max_areas_per_player))
        return false
    end

    -- attempt recycling
    for i = 1, #container_ids do
        local id = container_ids[i]
        if not is_connected_id(id) then return id end -- recycled! (the user will be surprised if we don't document this xD)
    end

    local pos = get_new_room_pos(room_world_area, room_size)
    if not pos then return false end
    local maxpos = vector.subtract(vector.add(pos, room_size), 1)
    local id = sbz_room_containers.room_areastore:insert_area(pos, maxpos, "")
    sbz_room_containers.player_container_ids[player_name] = container_ids
    container_ids[#container_ids + 1] = id

    if data.generate_area ~= nil then data.generate_area(pos, maxpos, id, data) end

    if data.wall_block ~= nil then
        core.load_area(pos, maxpos)
        for z = pos.z, maxpos.z do
            for y = pos.y, maxpos.y do
                for x = pos.x, maxpos.x do
                    if x == pos.x or x == maxpos.x or y == pos.y or y == maxpos.y or z == pos.z or z == maxpos.z then
                        core.set_node(vector.new(x, y, z), { name = data.wall_block, param2 = 240 }) -- 240 is #FFFFFF.
                    end
                end
            end
        end
    end
    if room_exit_pos ~= nil then
        core.set_node(vector.add(pos, room_exit_pos), { name = "sbz_area_containers:room_exit" , param2 = 240})
    end
    if room_power_input_pos ~= nil then
        core.set_node(vector.add(pos, room_power_input_pos), { name = "sbz_area_containers:power_input" , param2 = 240 })
    end
    return id
end

function sbz_area_containers.teleport_to_room(player, id, room_size, room_spawn_pos, entry_point)
    local room = sbz_room_containers.room_areastore:get_area(id, true, false)
    if not room then return end

    --     if there is no entry point set don't try to teleport to one
    if entry_point ~= nil then
        local entrypoints_in_room = core.find_nodes_in_area(room.min, room.max, entry_point)
        if #entrypoints_in_room > 0 then
            for _, pos in pairs(entrypoints_in_room) do
                if
                    sbz_api.is_air(vector.add(pos, vector.new(0, 1, 0)))
                    and sbz_api.is_air(vector.add(pos, vector.new(0, 2, 0)))
                    and sbz_api.is_air(vector.add(pos, vector.new(0, 3, 0)))
                then
                    player:set_pos(vector.add(pos, vector.new(0, 1, 0)))
                    return
                end
            end
        end
    end
    local relative_spawn_pos, i, success = room_spawn_pos, 0, false
    local room_min_pos = room.min

    repeat
        local pos = vector.add(room_min_pos, relative_spawn_pos)
        if sbz_api.is_air(pos) then
            success = true
            break
        end
        relative_spawn_pos = vector.random_in_area(vector.zero(), room_size)
        i = i + 1
    until i > 100
    if not success then relative_spawn_pos = room_min_pos end -- well we tried

    player:set_pos(vector.add(room_min_pos, relative_spawn_pos))
end

function sbz_area_containers.exit_room(pos, player)
    local ids = sbz_room_containers.room_areastore:get_areas_for_pos(pos, true, false)
    if not next(ids) then return end
    local id = next(ids) -- If there are multiple IDs, the code has a problem. I won't concern myself with such things, however.

    local pos = core.get_position_from_hash(sbz_room_containers.room_container_links[id])
    if not pos then return end
    player:set_pos(vector.add(pos, vector.new(0, 1, 0)))
end

function sbz_area_containers.room_exists(id)
    if not id then return false end
    if sbz_room_containers.room_areastore:get_area(id, false, false) == true then
        return true
    else
        return false
    end
end

function sbz_area_containers.get_room_size_by_id(id)
    if not id then return end
    local data = sbz_room_containers.room_areastore:get_area(id, true, false)
    if not data then return end
    return vector.add(vector.subtract(data.max, data.min), vector.new(1, 1, 1))
end

function sbz_area_containers.get_room_pos_by_id(id)
    if not id then return end
    return sbz_room_containers.room_areastore:get_area(id, true, false)
end

function sbz_area_containers.delete_room(id)
    if not id then return end
    local apos = sbz_area_containers.get_room_pos_by_id(id)
    if not apos then return end
    local container_ids = sbz_room_containers.player_container_ids or {}

    for player, ids in pairs(container_ids) do
        for i = 1, #ids do
            if ids[i] == id then
                table.remove(ids, i)
                -- if list becomes empty and you want to delete the player key:
                -- if #ids == 0 then container_ids[player] = nil end
            end
        end
    end
    local pos1 = apos.min
    local pos2 = apos.max

    local minp = vector.new(math.min(pos1.x, pos2.x), math.min(pos1.y, pos2.y), math.min(pos1.z, pos2.z))
    local maxp = vector.new(math.max(pos1.x, pos2.x), math.max(pos1.y, pos2.y), math.max(pos1.z, pos2.z))

    local vm = core.get_voxel_manip()
    local emin, emax = vm:read_from_map(minp, maxp)
    local area = VoxelArea:new({ MinEdge = emin, MaxEdge = emax })
    local data = vm:get_data()
    local air_id = core.get_content_id("air")

    for z = minp.z, maxp.z do
        for y = minp.y, maxp.y do
            for x = minp.x, maxp.x do
                local vi = area:index(x, y, z)
                data[vi] = air_id
            end
        end
    end

    vm:set_data(data)
    vm:write_to_map()

    sbz_room_containers.room_areastore:remove_area(id)
    sbz_room_containers.player_container_ids = container_ids
end

----=============----
--- === NODES === ---
----=============----

core.register_node(
    "sbz_area_containers:wall",
    unifieddyes.def({
        diggable = false,
        paramtype = "light",
        paramtype2 = "color",
        param2 = 240,
        place_param2 = 240,
        light_source = 8,
        groups = { not_in_creative_inventory = 1 },
        tiles = {
            { name = "room_container_wall.png", align_style = "world", scale = 16 },
        },
        sounds = {
            footstep = { name = "gen_doot_small", gain = 0.1, pitch = 0.2, fade = 0.0 },
            dig = { name = "gen_doh_wew", gain = 1.0, pitch = 1.0, fade = 0.0 },
            dug = { name = "gen_bong", gain = 1.0, pitch = 1.0, fade = 0.0 },
            place = { name = "gen_boop", gain = 1.0, pitch = 1.0, fade = 0.0 },
        },
    })
)
core.register_node(
    "sbz_area_containers:room_exit",
    unifieddyes.def({
        tiles = { "room_container_exit.png" },
        paramtype = "light",
        light_source = 14,
        diggable = false,
        groups = { not_in_creative_inventory = 1 },
        sounds = {
            footstep = { name = "gen_doot_small", gain = 0.1, pitch = 0.2, fade = 0.0 },
            dig = { name = "gen_doh_wew", gain = 1.0, pitch = 1.0, fade = 0.0 },
            dug = { name = "gen_bong", gain = 1.0, pitch = 1.0, fade = 0.0 },
            place = { name = "gen_boop", gain = 1.0, pitch = 1.0, fade = 0.0 },
        },
        on_rightclick = function(pos, _, clicker)
            sbz_area_containers.exit_room(pos, clicker)
        end,
    })
)

core.register_node(
    "sbz_area_containers:power_input",
    unifieddyes.def({
        paramtype2 = "color",
        paramtype = "light",
        light_source = 14,
        diggable = false,
        groups = { pipe_connects = 1, pipe_conducts = 1, sbz_power_teleporter = 1, not_in_creative_inventory = 1 },
        tiles = { "room_container_power_io.png" },
        sounds = {
            footstep = { name = "gen_doot_small", gain = 0.1, pitch = 0.2, fade = 0.0 },
            dig = { name = "gen_doh_wew", gain = 1.0, pitch = 1.0, fade = 0.0 },
            dug = { name = "gen_bong", gain = 1.0, pitch = 1.0, fade = 0.0 },
            place = { name = "gen_boop", gain = 1.0, pitch = 1.0, fade = 0.0 },
        },
        _sbz_power_teleport = function(pos)
            local ids = sbz_room_containers.room_areastore:get_areas_for_pos(pos, true, false)
            if not next(ids) then return end
            local id, room = next(ids)
            if not room then return end

            -- code inspired by sbz connectors
            -- the sbz power system is totally fine and normal

            return vector.add(room.min, base_room_power_input_pos)
        end,
    })
)

core.register_node(
    "sbz_area_containers:entry_point",
    unifieddyes.def({
        description = S("Room Container Entry Point"),
        info_extra = S(
            "This block decides where you spawn in a room.\nRight-click to exit a room.\nIf you have multiple of these in a room, one of them will be chosen."
        ), -- block not node hehe, im a little rebel :3
        paramtype = "light",
        light_source = 14,
        groups = { matter = 1 },
        paramtype2 = "color",
        tiles = { "room_container_entry_point.png" },
        sounds = {
            footstep = { name = "gen_doot_small", gain = 0.1, pitch = 0.2, fade = 0.0 },
            dig = { name = "gen_muffled_boop_short", gain = 1.0, pitch = 1.0, fade = 0.0 },
            dug = { name = "mix_crunch_zap_short", gain = 1.0, pitch = 1.0, fade = 0.0 },
            place = { name = "gen_boop", gain = 0.5, pitch = 0.5, fade = 0.0 },
        },
        on_rightclick = function(pos, _, clicker)
            sbz_area_containers.exit_room(pos, clicker)
        end,
    })
)

core.register_node("sbz_area_containers:room_container", {
    description = S("Room Container"),
    tiles = { "room_container.png" },
    paramtype = "light",
    light_source = 14,
    groups = { matter = 1, pipe_connects = 1, pipe_conducts = 1, sbz_power_teleporter = 1, container_link = 1 },
    sounds = {
        footstep = { name = "gen_doot_small", gain = 0.1, pitch = 0.2, fade = 0.0 },
        dig = { name = "gen_muffled_boop_short", gain = 1.0, pitch = 1.0, fade = 0.0 },
        dug = { name = "mix_crunch_zap_short", gain = 1.0, pitch = 1.0, fade = 0.0 },
        place = { name = "gen_boop", gain = 0.5, pitch = 0.5, fade = 0.0 },
    },
    connects_to = { "sbz_power:power_pipe", "group:sbz_machine" },
    after_place_node = function(pos, placer)
        local meta = core.get_meta(pos)
        local data = {
            room_size = base_room_size,
            room_exit_pos = base_room_exit_pos,
            room_power_input_pos = base_room_power_input_pos,
            room_spawn_pos = base_room_spawn_pos,
            wall_block = "sbz_area_containers:wall",
        }
        local id = sbz_area_containers.new_room(placer:get_player_name(), data)
        if id ~= false then
            meta:set_int("linked", 1)
            meta:set_string("infotext", "Linked with room #" .. id)
            sbz_room_containers.room_container_links[id] = core.hash_node_position(pos)
            meta:set_int("id", id)
        else
            meta:set_string("infotext", S("Something went wrong when creating the room, so this points to nothing"))
        end
    end,
    on_punch = function(pos, node, puncher, pointed_thing)
        local player = puncher and puncher:is_player() and puncher --[[@as PlayerRef]]
        if not (player and player:get_player_control()["aux1"]) then
            core.node_punch(pos, node, puncher, pointed_thing)
            return
        end
        local spec = [[
            formspec_version[4]
            size[16,12,true]
            label[0.5,0.5;16,1;Select room ID] ]]
        --scroll_container[0,0;16,10;;horizontal] ]] -- If room limit is increased
        local ids = sbz_area_containers.player_container_ids[puncher:get_player_name()]
        if ids then
            local x, y = 0, 1
            for k, v in pairs(ids) do
                x = x + 1
                if x >= 15 then
                    y = y + 1
                    x = 1
                end
                spec = spec .. ("button[%s,%s;1,1;id%s;%s]"):format(x, y, v, v)
            end
        --spec = spec .. "scroll_container_end[]" -- If room limit is increased
        else
            spec = spec .. "label[1,1;You do not have any room containers.]"
        end
        sbz_area_containers.player_container_formloc[puncher:get_player_name()] = pos
        core.show_formspec(puncher:get_player_name(), "sbz_area_containers:set_room_id", spec)
    end,
    on_rightclick = function(pos, _, clicker)
        local meta = core.get_meta(pos)
        if meta:get_int("linked") == 1 then
            sbz_area_containers.teleport_to_room(
                clicker,
                meta:get_int("id"),
                base_room_size,
                base_room_spawn_pos,
                "sbz_area_containers:entry_point"
            )
        end
    end,
    on_movenode = function(oldpos, pos)
        local oldhash = core.hash_node_position(oldpos)
        for k, v in pairs(sbz_room_containers.room_container_links) do
            if v == oldhash then
                sbz_room_containers.room_container_links[k] = core.hash_node_position(pos)
                break
            end
        end
    end,

    _sbz_power_teleport = function(pos)
        local meta = core.get_meta(pos)
        if meta:get_int("linked") ~= 1 then return end
        local id = meta:get_int("id")
        local room = sbz_room_containers.room_areastore:get_area(id, true, false)
        if not room then return end
        return vector.add(room.min, base_room_power_input_pos)
    end,
})

do -- Area Container Room Container recipe scope
    local Room_Container = "sbz_area_containers:room_container"
    local BS = "sbz_resources:black_sand"
    local WS = "sbz_bio:warpshroom"
    local SI = "sbz_chem:silver_ingot"
    core.register_craft({
        output = Room_Container,
        recipe = {
            { BS, WS, BS },
            { WS, SI, WS },
            { BS, WS, BS },
        },
    })
end

do -- Area Container Entry Point recipe scope
    local Entry_Point = "sbz_area_containers:entry_point"
    local BS = "sbz_resources:black_sand"
    local MB = "sbz_resources:matter_blob"
    local WS = "sbz_bio:warpshroom"
    core.register_craft({
        output = Entry_Point,
        recipe = {
            { BS, MB, BS },
            { MB, WS, MB },
            { BS, MB, BS },
        },
    })
end

mesecon.register_mvps_stopper("sbz_area_containers:wall")
mesecon.register_mvps_stopper("sbz_area_containers:power_input")
mesecon.register_mvps_stopper("sbz_area_containers:room_exit")
-- entry point does not need to be a stopper

----=================----
--- === CALLBACKS === ---
----=================----

core.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= "sbz_area_containers:set_room_id" then return end
    local name = player:get_player_name()
    local pos = sbz_area_containers.player_container_formloc[name]
    if not pos then return end
    local meta = core.get_meta(pos)
    for k, _ in pairs(fields) do
        if string.sub(k, 1, 2) == "id" then
            -- I spent too long trying to find a func to get reach distance. 16 nodes is probably ok
            if vector.distance(player:get_pos(), pos) > 16 then
                core.chat_send_player(name, "The room container is too far away")
                -- Do not return, the player might send a quit event afterwards
                goto continue
            end
            local id = string.sub(k, 3)
            local owned_ids = sbz_area_containers.player_container_ids[name]
            if not owned_ids then
                core.chat_send_player(name, "You do not have any registered room IDs")
                goto continue
            end
            for _, v in pairs(owned_ids) do
                if v == tonumber(id) then
                    meta:set_int("id", v)
                    meta:set_string("infotext", "Linked with room #" .. id)
                    goto continue
                end
            end
            core.chat_send_player(name, "You do not own the ID you are trying to set.")
        elseif k == "quit" then
            sbz_area_containers.player_container_formloc[name] = nil
        end
        ::continue::
    end
end)

core.register_on_leaveplayer(function(player)
    sbz_area_containers.player_container_formloc[player:get_player_name()] = nil
end)
