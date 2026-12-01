local asteroid_types = {
    matter_blob = {
        "sbz_asteroids:meteoric_matter",
        "sbz_asteroids:meteoric_metal",
    },

    emitter = {
        "sbz_asteroids:meteoric_emittrium",
        "sbz_asteroids:meteoric_metal",
    },

    antimatter_blob = {
        "sbz_asteroids:meteoric_antimatter",
        "sbz_asteroids:meteoric_antimatter",
        core = "sbz_asteroids:antineutronium",
    },

    strange_blob = {
        "sbz_resources:strange_blob",
        "sbz_resources:strange_blob",
    },
}

-- Keep track of registration order for random selection.
local asteroid_type_names = {
    "matter_blob",
    "emitter",
    "antimatter_blob",
    "strange_blob",
}

local M = {}

function M.get(name)
    return asteroid_types[name]
end

function M.exists(name)
    return asteroid_types[name] ~= nil
end

function M.register(name, definition)
    assert(name, "Cannot register asteroid type: missing name")
    assert(
        type(definition) == "table",
        "Cannot register asteroid type: expected a table, got " .. type(definition)
    )
    assert(definition[1], "Cannot register asteroid type: missing outer material")

    -- Re-registering replaces the definition but keeps a single spawn entry.
    if not asteroid_types[name] then
        table.insert(asteroid_type_names, name)
    end

    asteroid_types[name] = definition
end

function M.random(pos)
    local spawn_config = sbz_asteroids.config.spawn
    local rare_type = spawn_config.rare_type

    local inside_spawn_area = vector.in_area(
        pos,
        spawn_config.protected_area_min,
        spawn_config.protected_area_max
    )

    -- Rare asteroids can only spawn outside the protected area.
    if not inside_spawn_area
        and math.random(1, spawn_config.rare_chance_denominator) == 1
    then
        return rare_type
    end

    -- Build a list of types that can spawn normally.
    local common_types = {}

    for _, name in ipairs(asteroid_type_names) do
        if name ~= rare_type then
            table.insert(common_types, name)
        end
    end

    return common_types[math.random(#common_types)]
end

sbz_asteroids.asteroid_types = M
sbz_asteroids.register_type = M.register

---@deprecated
sbz_api.register_asteroid_type = M.register -- Backward compatibility alias