local config = sbz_meteorites.config.natural_spawn

local storage = core.get_mod_storage()
local time_since = storage:get_float("time_since_last_spawn")

---@return vector
local function random_direction()
    -- Uniform on the unit sphere.
    local y = math.random() * 2 - 1
    local angle = math.random() * 2 * math.pi
    local radius = math.sqrt(1 - y * y)

    return vector.new(radius * math.cos(angle), y, radius * math.sin(angle))
end

---Find an air node inside a spherical shell around `center`.
---@param center vector
---@param min_distance number
---@param max_distance number
---@return vector?
local function find_spawn_pos(center, min_distance, max_distance)
    local min_cubed = min_distance ^ 3
    local max_cubed = max_distance ^ 3

    for _ = 1, config.attempts do
        -- Cube root evens out density across the shell volume.
        local distance = (min_cubed + math.random() * (max_cubed - min_cubed)) ^ (1 / 3)
        local pos = vector.round(center + random_direction() * distance)

        if pos.y > config.min_y and core.get_node(pos).name == "air" then return pos end
    end
end

---@return vector?
local function find_natural_spawn_pos()
    local players = core.get_connected_players()
    if #players == 0 then return nil end

    -- One random player per meteorite.
    local center = players[math.random(#players)]:get_pos()

    return find_spawn_pos(center, config.min_distance, config.max_distance)
end

---@param pos? vector
---@return ObjectRef?
local function spawn(pos)
    pos = pos or find_natural_spawn_pos()
    if pos then return core.add_entity(pos, "sbz_meteorites:meteorite") end
end

core.register_globalstep(function(dtime)
    time_since = time_since + dtime
    if time_since <= config.interval then return end

    time_since = 0
    storage:set_float("time_since_last_spawn", time_since)

    if math.random() < config.chance then spawn() end
end)

core.register_on_shutdown(function()
    storage:set_float("time_since_last_spawn", time_since)
end)

sbz_meteorites.spawn = spawn
sbz_meteorites.find_spawn_pos = find_spawn_pos
