local meteorite_types = {
    matter_blob = {
        "sbz_meteorites:meteoric_matter",
        "sbz_meteorites:meteoric_metal",
    },

    emitter = {
        "sbz_meteorites:meteoric_emittrium",
        "sbz_meteorites:meteoric_metal",
    },

    antimatter_blob = {
        "sbz_meteorites:meteoric_antimatter",
        "sbz_meteorites:meteoric_antimatter",
        core = "sbz_meteorites:antineutronium",
    },

    strange_blob = {
        "sbz_resources:strange_blob",
        "sbz_resources:strange_blob",
    },
}

-- Keep track of registration order for random selection.
local meteorite_type_names = {
    "matter_blob",
    "emitter",
    "antimatter_blob",
    "strange_blob",
}

local M = {}

function M.get(name)
    return meteorite_types[name]
end

function M.exists(name)
    return meteorite_types[name] ~= nil
end

function M.register(name, definition)
    assert(name, "Cannot register meteorite type: missing name")
    assert(
        type(definition) == "table",
        "Cannot register meteorite type: expected a table, got " .. type(definition)
    )
    assert(definition[1], "Cannot register meteorite type: missing outer material")

    meteorite_types[name] = definition
    table.insert(meteorite_type_names, name)
end

function M.random(pos)
    local spawn_config = sbz_meteorites.config.spawn
    local rare_type = spawn_config.rare_type

    local inside_spawn_area = vector.in_area(
        pos,
        spawn_config.protected_area_min,
        spawn_config.protected_area_max
    )

    -- Rare meteorites can only spawn outside the protected area.
    if not inside_spawn_area
        and math.random(1, spawn_config.rare_chance_denominator) == 1
    then
        return rare_type
    end

    -- Build a list of types that can spawn normally.
    local common_types = {}

    for _, name in ipairs(meteorite_type_names) do
        if name ~= rare_type then
            table.insert(common_types, name)
        end
    end

    return common_types[math.random(#common_types)]
end

sbz_meteorites.meteorite_types = M
sbz_meteorites.register_type = M.register

---@deprecated
sbz_api.register_meteorite_type = M.register -- Backward compatibility alias