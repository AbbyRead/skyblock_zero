local S = core.get_translator("sbz_meteorites")
local meteorite_types = sbz_meteorites.meteorite_types

local MAX_COUNT = 1000

-- Spawn point offset relative to the target.
local SPAWN_HEIGHT = 40
local SPAWN_SPREAD = 24

-- Horizontal impact distance from the player for "here".
local MISS_MIN = 6
local MISS_MAX = 14

-- Spherical spawn shell bounds around the player for "here".
local SPHERE_MIN = 12
local SPHERE_MAX = 24

-- Seconds between meteorites in a barrage.
local BARRAGE_DELAY = 0.2

-- Consecutive failures before a barrage sleeps.
local FAIL_LIMIT = 2

-- Seconds to sleep after hitting the failure limit.
local FAIL_COOLDOWN = 5

-- Sleeps in a row without any success before giving up.
local MAX_SLEEPS = 6

local KEYWORDS = { here = true, hit = true, help = true }

core.register_privilege("spawn_meteorite", {
    description = S("Can spawn meteorites"),
    give_to_singleplayer = false,
})

---@param value any
---@return boolean
local function is_finite(value)
    return type(value) == "number" and value == value and math.abs(value) ~= math.huge
end

local function random_unit_vector()
    local y = math.random() * 2 - 1
    local angle = math.random() * 2 * math.pi
    local radius = math.sqrt(1 - y * y)

    return vector.new(radius * math.cos(angle), y, radius * math.sin(angle))
end

---@class sbz_meteorites.SpawnRequest
---@field type string? Meteorite type, or nil for the regular algorithm.
---@field mode "default"|"here"|"hit"|"pos"
---@field pos vector? Spawn position for "pos" mode.
---@field count integer

---@param param string
---@return sbz_meteorites.SpawnRequest? request
---@return string? error_message
local function parse_params(param)
    ---@type string[]
    local args = {}

    for arg in param:gmatch("%S+") do
        args[#args + 1] = arg
    end

    ---@type sbz_meteorites.SpawnRequest
    local req = { mode = "default", count = 1 }
    local index = 1

    -- Optional meteorite type.
    local first_arg = args[index]
    if first_arg and not KEYWORDS[first_arg] and tonumber(first_arg) == nil then
        if not meteorite_types.exists(first_arg) then return nil, S("Unknown meteorite type: @1", first_arg) end

        req.type = first_arg
        index = index + 1
    end

    -- Optional target: keyword or coordinates.
    local target_arg = args[index]

    if target_arg == "here" or target_arg == "hit" then
        req.mode = target_arg
        index = index + 1
    elseif target_arg ~= nil and args[index + 1] ~= nil then
        local x, y, z = tonumber(target_arg), tonumber(args[index + 1]), tonumber(args[index + 2])
        if not (x and y and z) then return end
        if not (is_finite(x) and is_finite(y) and is_finite(z)) then
            return nil, S("Expected three coordinates: <x> <y> <z>.")
        end

        req.mode = "pos"
        req.pos = vector.new(x, y, z)
        index = index + 3
    end

    -- Optional count.
    local count_arg = args[index]
    if count_arg ~= nil then
        local n = tonumber(count_arg)

        if n == nil or not is_finite(n) or n < 1 then return nil, S("Count must be a positive number.") end

        req.count = math.floor(n)
        index = index + 1
    end

    if args[index] ~= nil then return nil, S("Unexpected arguments.") end

    if req.count > MAX_COUNT then return nil, S("Maximum meteorite count is @1.", MAX_COUNT) end

    return req, nil
end

---@param req sbz_meteorites.SpawnRequest
---@return boolean
local function needs_player(req)
    return req.mode == "here" or req.mode == "hit" or (req.type ~= nil and req.mode == "default")
end

---Spawn a single meteorite for a request. Targets the caller's current position.
---@param req sbz_meteorites.SpawnRequest
---@param name string
---@return ObjectRef? obj
local function spawn_one(req, name)
    local player = core.get_player_by_name(name)
    local player_pos = player and player:get_pos()

    ---@type vector?
    local spawn_pos

    ---@type vector?
    local target

    if req.mode == "pos" then
        spawn_pos = req.pos
        -- Aim explicitly placed typed meteorites at the caller.
        if req.type then target = player_pos end
    elseif needs_player(req) then
        if not player_pos then return nil end

        target = player_pos

        if req.mode == "here" then
            local dir = random_unit_vector()
            local dist = SPHERE_MIN + math.random() * (SPHERE_MAX - SPHERE_MIN)
            spawn_pos = vector.round(player_pos + dir * dist)
        else
            -- Land nearby instead of on top of the player for default mode.
            if req.mode ~= "hit" then
                local angle = math.random() * 2 * math.pi
                local dist = MISS_MIN + math.random() * (MISS_MAX - MISS_MIN)

                target = player_pos + vector.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
            end

            -- Approach from a random direction in the sky.
            spawn_pos = target
                + vector.new(
                    (math.random() * 2 - 1) * SPAWN_SPREAD,
                    SPAWN_HEIGHT,
                    (math.random() * 2 - 1) * SPAWN_SPREAD
                )
        end
    end

    ---@type ObjectRef?
    local obj

    if req.type then
        if not spawn_pos then return nil end

        obj = core.add_entity(spawn_pos, "sbz_meteorites:meteorite", req.type)
    else
        obj = sbz_meteorites.spawn(spawn_pos)
    end

    if obj and target then
        local direction = target - obj:get_pos()

        if vector.length(direction) > 0 then
            obj:set_velocity(vector.normalize(direction) * sbz_meteorites.config.spawn.initial_speed)
        end
    end

    return obj
end

---Spawn `remaining` more meteorites, sleeping when placement keeps failing.
---@param req sbz_meteorites.SpawnRequest
---@param name string
---@param remaining integer
local function run_barrage(req, name, remaining)
    local failures = 0
    local sleeps = 0

    local function step()
        -- Stop if the target player left.
        if needs_player(req) and not core.get_player_by_name(name) then return end

        if spawn_one(req, name) then
            remaining = remaining - 1
            failures = 0
            sleeps = 0

            if remaining > 0 then core.after(BARRAGE_DELAY, step) end

            return
        end

        -- Failed: keep the count and retry.
        failures = failures + 1

        if failures < FAIL_LIMIT then
            core.after(BARRAGE_DELAY, step)

            return
        end

        sleeps = sleeps + 1

        if sleeps > MAX_SLEEPS then
            core.chat_send_player(name, S("Barrage stopped: no open spot found. @1 left unspawned.", remaining))

            return
        end

        failures = 0
        core.after(FAIL_COOLDOWN, step)
    end

    core.after(BARRAGE_DELAY, step)
end

local HELP_TEXT = table.concat({
    S("Usage: /spawn_meteorite [type] [here|hit|x y z] [n]"),
    S("  (nothing): spawn a regular meteorite"),
    S("  here: incoming meteorite that lands near you"),
    S("  hit: incoming meteorite aimed straight at you"),
    S("  x y z: spawn at those coordinates"),
    S("  n: number of meteorites (max @1), fired as a barrage", MAX_COUNT),
    S("Examples: /spawn_meteorite 5, /spawn_meteorite here 10"),
}, "\n")

core.register_chatcommand("spawn_meteorite", {
    params = "[type] [here|hit|x y z] [n]",
    description = S("Summons meteorites. Use 'help' for details."),
    privs = { spawn_meteorite = true },

    func = function(name, param)
        if param:match("^%s*help%s*$") then return true, HELP_TEXT end

        local req, err = parse_params(param)

        if not req then return false, err end

        if needs_player(req) and not core.get_player_by_name(name) then
            return false, S("This form needs a player position. Give coordinates instead.")
        end

        -- Spawn the first one now to report failures and its position.
        local first = spawn_one(req, name)

        if not first then return false, S("Failed to spawn meteorite.") end

        -- Run the rest as a barrage.
        if req.count > 1 then run_barrage(req, name, req.count - 1) end

        if req.count > 1 then
            if req.type then return true, S("Summoning @1 meteorites of type @2.", req.count, req.type) end

            return true, S("Summoning @1 meteorites.", req.count)
        end

        local p = vector.round(first:get_pos())

        if req.type then return true, S("Spawned meteorite of type @1 at @2 @3 @4.", req.type, p.x, p.y, p.z) end

        return true, S("Spawned meteorite at @1 @2 @3.", p.x, p.y, p.z)
    end,
})
