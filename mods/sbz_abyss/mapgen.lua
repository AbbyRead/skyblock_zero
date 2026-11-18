local function make_perm(seed)
    if seed then
        --init rng
        math.randomseed(seed)
        for _ = 1, 30 do
            math.random()
        end
    end

    --init perm to range from 0 to 255
    local perm = {}
    for i = 0, 255 do
        perm[i + 1] = i
    end -- 1-based

    --count down from 256 and swap values
    for i = 256, 2, -1 do
        local j = math.random(1, i)
        perm[i], perm[j] = perm[j], perm[i]
    end
    --duplicate perm to be 512
    for i = 1, 256 do
        perm[256 + i] = perm[i]
    end

    return perm
end

local grad2 = {
    { 1, 0 },
    { -1, 0 },
    { 0, 1 },
    { 0, -1 },
    { 1, 1 },
    { -1, 1 },
    { 1, -1 },
    { -1, -1 },
}

local function grad_dot(hashv, x, y)
    local g = grad2[(hashv % 8) + 1] -- Lua arrays are 1-based
    return g[1] * x + g[2] * y
end

local function mask255(x)
    return ((math.floor(x) % 256) + 256) % 256
end

local function perm_at(perm, i)
    return perm[(i % 256) + 1]
end

--constants
local F2 = 0.5 * (math.sqrt(3) - 1.0)
local G2 = (3.0 - math.sqrt(3)) / 6.0

local function simplex2_raw(xin, yin, perm)
    -- Skew input space to simplex grid
    local s = (xin + yin) * F2
    local i = math.floor(xin + s)
    local j = math.floor(yin + s)

    --Unskew to get cell origin
    local t = (i + j) * G2
    local X0 = i - t
    local Y0 = j - t
    local x0 = xin - X0
    local y0 = yin - Y0
    --Determine simplex triangle
    local i1
    local j1
    if x0 > y0 then
        i1, j1 = 1, 0
    else
        i1, j1 = 0, 1
    end
    --     Offsets for the other corners
    local x1 = x0 - i1 + G2
    local y1 = y0 - j1 + G2
    local x2 = x0 - 1.0 + 2.0 * G2
    local y2 = y0 - 1.0 + 2.0 * G2

    --     Hash the corner coordinates to get gradient indices

    local ii = mask255(i)
    local jj = mask255(j)

    local gi0 = perm_at(perm, perm_at(perm, ii) + jj)
    local gi1 = perm_at(perm, perm_at(perm, ii + i1) + jj + j1)
    local gi2 = perm_at(perm, perm_at(perm, ii + 1) + jj + 1)
    --     Contributions
    local n0, n1, n2 = 0.0, 0.0, 0.0

    local t0 = 0.5 - x0 * x0 - y0 * y0
    local t1 = 0
    local t2 = 0
    if t0 > 0 then
        t0 = t0 * t0
        n0 = t0 * t0 * grad_dot(gi0, x0, y0)
    end
    t1 = 0.5 - x1 * x1 - y1 * y1
    if t1 > 0 then
        t1 = t1 * t1
        n1 = t1 * t1 * grad_dot(gi1, x1, y1)
    end
    t2 = 0.5 - x2 * x2 - y2 * y2
    if t2 > 0 then
        t2 = t2 * t2
        n2 = t2 * t2 * grad_dot(gi2, x2, y2)
    end
    --     Scale to approximately [-1,1]
    return 70.0 * (n0 + n1 + n2)
end

---Fractal 2D simplex noise in [-1, 1]. Reseeds `math.random` when `seed` is given.
---@param x number
---@param y number
---@param settings sbz_realms.NoiseSettings?
---@param seed integer?
---@return number
function sbz_realms.simplex_noise(x, y, settings, seed)
    if not settings then settings = {} end
    --Get the settings
    local octaves = settings.octaves or 1
    local lacunarity = settings.lacunarity or 2.0
    local gain = settings.gain or 0.5
    local scale = settings.scale or 1.0

    -- clamp octave to int
    if octaves < 1 then octaves = 1 end
    octaves = math.ceil(octaves)

    --get perm table
    local perm = make_perm(seed)

    local amplitude = 1.0
    if scale == 0 then scale = 1.0 end
    local frequency = 1.0 / scale
    local total = 0.0
    local max_amp = 0.0
    for o = 1, octaves do
        local nx = x * frequency
        local ny = y * frequency
        total = total + (simplex2_raw(nx, ny, perm) * amplitude)
        max_amp = max_amp + amplitude
        amplitude = amplitude * gain
        frequency = frequency * lacunarity
    end
    if max_amp > 0 then total = total / max_amp end
    --  clamp safety
    if total > 1.0 then total = 1.0 end
    if total < -1.0 then total = -1.0 end
    return total
end

---Fill a box with air. Corners may be given in any order.
---@param pos1 vector
---@param pos2 vector
function sbz_realms.set_area_to_air(pos1, pos2)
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
end

local function nd(node)
    if type(node) == "string" then node = { name = node, param2 = 240 } end
    return node
end

--The node id cache
local nodes = {}

local function nid(node)
    local normal = nd(node)
    if not nodes[normal] then nodes[normal] = core.get_content_id(normal.name) end
    return nodes[normal]
end

local function fillarea(data, param2_data, a, min, max, node)
    for z = min.z, max.z do
        for y = min.y, max.y do
            for x = min.x, max.x do
                local vi = a:index(x, y, z)
                data[vi] = nid(node)
                param2_data[vi] = nd(node).param2
            end
        end
    end
end

---Generate fill, noise terrain, carving and ore inside an area. Reseeds `math.random`.
---@param minp vector
---@param maxp vector
---@param seed integer
---@param settings sbz_realms.MapgenSettings? Does nothing when nil.
---@param realm sbz_realms.Realm
function sbz_realms.mapgen(minp, maxp, seed, settings, realm)
    math.randomseed(seed)
    for _ = 1, 3 do
        math.random()
    end
    if not settings then return end
    core.load_area(minp, maxp)
    local vm = core.get_voxel_manip()
    local emin, emax = vm:read_from_map(minp, maxp)
    local data = vm:get_data()
    local param2_data = vm:get_param2_data()
    local a = VoxelArea:new({
        MinEdge = emin,
        MaxEdge = emax,
    })

    if settings.fill and type(settings.fill) == "table" then
        for k, v in pairs(settings.fill) do
            local pos1 = vector.add(minp, v.pos1)
            local pos2 = vector.add(minp, v.pos2)
            fillarea(data, param2_data, a, pos1, pos2, v.node)
        end
    end
    local ns = settings.noise_gen
    if ns and type(ns) == "table" then
        local ymin
        if ns.y_min then
            ymin = ns.y_min + minp.y
        else
            ymin = minp.y
        end
        local ymax
        if ns.y_max then
            ymax = ns.y_max + maxp.y
        else
            ymax = maxp.y
        end
        for z = minp.z, maxp.z do
            for x = minp.x, maxp.x do
                local y = math.floor(
                    (sbz_realms.simplex_noise(x - minp.x, z - minp.z, ns.settings, seed) * ns.ydiff) + ns.yarv + 0.5
                )
                local cy = y
                for _, node in pairs(ns.nodes) do
                    if node.node then
                        local d = node.depth
                        if not node.depth then d = cy + 1 end
                        for i = 1, d do
                            if cy >= 0 then
                                data[a:index(x, ymin + cy, z)] = nid(node.node)
                                param2_data[a:index(x, ymin + cy, z)] = nd(node.node).param2
                                cy = cy - 1
                            end
                        end
                    end
                end
            end
        end
    end
    if settings.carve and type(settings.carve) == "table" then
        for k, v in pairs(settings.carve) do
            if v.type == "cubic" then
                local pos1 = vector.add(minp, vector.subtract(v.point, vector.new(v.radius, v.radius, v.radius)))
                local pos2 = vector.add(minp, vector.add(v.point, vector.new(v.radius, v.radius, v.radius)))
                fillarea(data, param2_data, a, pos1, pos2, v.node)
            end
        end
    end
    if settings.ore and type(settings.ore) == "table" then
        for k, v in pairs(settings.ore) do
            if v.ore then
                local ymin
                if v.y_min then
                    ymin = v.y_min + minp.y
                else
                    ymin = minp.y
                end
                local ymax
                if v.y_max then
                    ymax = v.y_max + maxp.y
                else
                    ymax = maxp.y
                end
                local wherein = {}
                local wherein_def = v.wherein
                if type(wherein_def) == "string" then
                    wherein[nid(wherein_def)] = true
                elseif type(wherein_def) == "table" then
                    for _, node in pairs(wherein_def) do
                        wherein[nid(node)] = true
                    end
                end
                local cs = v.clust_scarcity or 1
                for z = minp.z, maxp.z do
                    for y = ymin, ymax do
                        for x = minp.x, maxp.x do
                            local vi = a:index(x, y, z)
                            if math.random(1, cs) == 1 then
                                local sel = {}
                                for i = 1, v.clust_size ^ 3 do
                                    sel[i] = i
                                end -- 1-based

                                for i = v.clust_size ^ 3, 1, -1 do
                                    local j = math.random(1, i)
                                    sel[i], sel[j] = sel[j], sel[i]
                                end
                                for i = 0, v.clust_num_ores - 1 do
                                    local s = sel[i + 1]
                                    local tvi = a:index(
                                        x + (s % v.clust_size) - 1,
                                        y + ((math.floor(s / v.clust_size)) % v.clust_size) - 1,
                                        z + (math.floor(s / v.clust_size ^ 2) - 1)
                                    )
                                    if #wherein == 1 or wherein[data[tvi]] == true then
                                        data[tvi] = nid(v.ore)
                                        param2_data[tvi] = nd(v.ore).param2
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    --Write the data

    vm:set_data(data)
    vm:set_param2_data(param2_data)
    vm:write_to_map(true)
    sbz_realms.update_map_features(minp, maxp, realm)
end

---Re-run `on_construct` of `update_when_generated` nodes in an area.
---@param pos vector
---@param maxpos vector
---@param realm sbz_realms.Realm? Unused.
function sbz_realms.update_map_features(pos, maxpos, realm)
    local local_nodes = core.find_nodes_in_area(pos, maxpos, "group:update_when_generated")
    for k, v in pairs(local_nodes) do
        local ndef = core.registered_nodes[core.get_node(v).name]
        if type(ndef) == "table" and type(ndef["on_construct"]) == "function" then ndef["on_construct"](v) end
    end
end
