local S = core.get_translator("sbz_power")

local pos2network = {}
local networks = {}
local jobs = {} -- Active coroutines
local job_progress = {}

local max_net_id = 0
local function get_next_net_id()
    max_net_id = max_net_id + 1
    return max_net_id
end

local h = core.hash_node_position

local remove_nets = function(pos)
    local hpos = h(pos)

    jobs[hpos] = nil
    job_progress[hpos] = nil
    networks["FAILED_" .. hpos] = nil
    iterate_around_pos(pos, function(ipos, dir)
        local hash = h(ipos)
        if pos2network[hash] then
            local net = pos2network[hash]
            networks[net] = nil
        end
        pos2network[hash] = nil
    end)
end

core.register_node("sbz_power:starlight_catcher", {
    ui_category = "machines",
    description = S("Starlight Catcher"),
    sounds = sbz_audio.matter(),
    info_extra = S(
        "For those who insist on starlight collectors.\n Generates energy and is less laggy in large quantities.\n It generates energy that can be converted to 1Cj/s. "
    ),
    tiles = {
        "starlight_catcher_up.png",
        "starlight_catcher_side.png",
        "starlight_catcher_side.png",
        "starlight_catcher_side.png",
        "starlight_catcher_side.png",
        "starlight_catcher_side.png",
    },
    groups = { matter = 1 },
    on_construct = remove_nets,
    on_destruct = remove_nets,
})

-- stylua: ignore
local wallmounted_to_dir = {
    [0] = {  0,  1,  0 },
          {  0, -1,  0 },
          {  1,  0,  0 },
          { -1,  0,  0 },
          {  0,  0,  1 },
          {  0,  0, -1 },
}

-- i attempted to optimize this function as much as i possibly could

local function assemble_network_coroutine(start_pos)
    -- This is the best possible value, source: https://i-made-it.up
    local batch_size = 16384

    local h_origin = h(start_pos)
    local seen = { [h_origin] = true }
    local members = { h_origin }
    local nodes_processed = 0

    local stack = {}
    local amount = 0

    for i = 0, 5 do
        local dir = wallmounted_to_dir[i]
        local np = vector.offset(start_pos, dir[1], dir[2], dir[3])
        local nh = h(np)
        seen[nh] = true
        table.insert(stack, np)
        table.insert(members, nh)
    end

    -- 1: Flood Fill
    while #stack > 0 do
        local pos = table.remove(stack)
        local node = sbz_api.get_or_load_node(pos)

        local is_catcher = (node.name == "sbz_power:starlight_catcher")
        local is_converter = (node.name == "sbz_power:photon_energy_converter")

        if is_catcher then
            amount = amount + 1

            for i = 0, 5 do
                local dir = wallmounted_to_dir[i]
                local np = vector.offset(pos, dir[1], dir[2], dir[3])
                local nh = h(np)
                if not seen[nh] then
                    seen[nh] = true
                    table.insert(stack, np)
                    table.insert(members, nh)
                end
            end
        elseif is_converter then
            -- Found another converter! Conflict!!!
            networks["FAILED_" .. h_origin] = string.format("@(%d %d %d)", pos.x, pos.y, pos.z)
            return
        end

        nodes_processed = nodes_processed + 1
        if nodes_processed >= batch_size then
            nodes_processed = 0
            job_progress[h_origin] = amount
            coroutine.yield()
        end
    end

    -- 2: Mapping
    local net_id = get_next_net_id()
    networks[net_id] = amount

    for i, hash in ipairs(members) do
        pos2network[hash] = net_id
    end

    job_progress[h_origin] = nil
end

core.register_globalstep(function(dtime)
    for hpos, co in pairs(jobs) do
        if coroutine.status(co) == "dead" then
            jobs[hpos] = nil
        else
            local ok, err = coroutine.resume(co)
            if not ok then
                core.log("error", "Starlight catcher network Coroutine Error: " .. tostring(err))
                jobs[hpos] = nil
                job_progress[hpos] = nil
            -- AGAIN after resuming to clear it immediately
            elseif coroutine.status(co) == "dead" then
                jobs[hpos] = nil
            end
        end
    end
end)

sbz_api.register_generator("sbz_power:photon_energy_converter", {
    description = S("Photon-Energy Converter"),
    sounds = sbz_audio.matter(),
    info_extra = S(
        "Converts energy provided by starlight catchers to cosmic joules.\nFor maximum possible lag-reduction during construction, place this component last. (So for about 10 000 starlight catchers, you should consider it.)"
    ),
    tiles = {
        "photon_energy_converter.png",
    },
    groups = { matter = 1 },
    action = function(pos, node, meta, supply, demand)
        local hpos = h(pos)
        local net_id = pos2network[hpos]

        -- 1. Conflict?
        if networks["FAILED_" .. hpos] then
            meta:set_string(
                "infotext",
                "Error: Another converter detected!\nOther converter found at: " .. networks["FAILED_" .. hpos]
            )
            return 0
        end

        -- 2. Finished?
        if net_id and networks[net_id] then
            meta:set_string("infotext", "Generating " .. string.format(networks[net_id]) .. "\nNet ID: " .. net_id)
            return networks[net_id]
        end

        -- 3. Growing
        if jobs[hpos] then
            local current_power = job_progress[hpos] or 0
            meta:set_string(
                "infotext",
                string.format("Calibrating...\nProgress: " .. sbz_api.format_power(current_power))
            )
            return current_power
        end

        -- 4. Start job if nothing is happening
        jobs[hpos] = coroutine.create(function()
            assemble_network_coroutine(pos)
        end)

        return 0
    end,
    on_construct = remove_nets,
    on_destruct = remove_nets,
})

-- FIXME?: why dis not work the way I want it to?
mesecon.register_on_mvps_move(function(moved_nodes)
    for i = 1, #moved_nodes do
        local moved_node = moved_nodes[i]
        if moved_node.name == "sbz_power:photon_energy_converter" then
            local oldpos = moved_node.oldpos
            remove_nets(oldpos)

            local pos = moved_node.pos
            local hpos = h(pos)
            remove_nets(pos)
        end
    end
end)

do -- Photon Energy Converter recipe scope
    local Photon_Energy_Converter = "sbz_power:photon_energy_converter"
    local SC = "sbz_power:starlight_catcher"
    local SS = "sbz_power:switching_station"
    local EC = "sbz_resources:emittrium_circuit"
    core.register_craft({
        type = "shapeless",
        output = Photon_Energy_Converter,
        recipe = { SC, SS, EC },
    })
end

do -- Starlight Catcher recipe scope
    local Starlight_Catcher = "sbz_power:starlight_catcher"
    local SC = "sbz_power:starlight_collector"
    local PC = "sbz_power:power_pipe" -- ("Emittrium Power Cable" in-game)
    core.register_craft({
        output = Starlight_Catcher,
        recipe = {
            { SC, SC, SC },
            { PC, PC, PC },
        },
    })
end
