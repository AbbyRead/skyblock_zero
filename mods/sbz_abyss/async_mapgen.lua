-- Mapgen environment: `core` is the restricted mapgen table, not the main one.
local core = _G.core --[[@as sbz.MapgenCore]]

--The node id cache
local nodes = {}

local function nid(node)
    if not nodes[node] then nodes[node] = core.get_content_id(node) end
    return nodes[node]
end

local function fillarea(data, a, min, max, node)
    for z = min.z, max.z do
        for y = min.y, max.y do
            for x = min.x, max.x do
                local vi = a:index(x, y, z)
                data[vi] = node
            end
        end
    end
end

core.register_on_generated(function(vm, minp, maxp, seed)
    local data = vm:get_data()
    local emin, emax = vm:get_emerged_area()
    local area = VoxelArea:new({ MinEdge = emin, MaxEdge = emax })

    if minp.y < -30910 then
        math.randomseed(seed * minp.x * minp.y * minp.z)
        for _ = 1, 30 do
            math.random()
        end
        for z = minp.z, maxp.z do
            for y = minp.y, minp.y do
                for x = minp.x, maxp.x do
                    local vi = area:index(x, y, z)
                    if math.random(1, 300 ^ 2) == 1 then data[vi] = nid("sbz_abyss:structure_block") end
                end
            end
        end
    end

    vm:set_data(data)
    vm:calc_lighting()
end)
