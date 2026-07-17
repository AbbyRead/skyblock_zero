local S = core.get_translator("sbz_resources")

core.register_craftitem("sbz_resources:luanium", {
    description = S("Luanium"),
    info_extra = S("No, not moon matter"),
    inventory_image = "luanium.png",
    groups = { ui_luacs = 1 },
})
core.register_craftitem("sbz_resources:lua_chip", {
    description = S("Lua Chip"),
    inventory_image = "luachip.png",
    groups = { ui_luacs = 1 },
})

-- this is too cheap xD
core.register_craftitem("sbz_resources:luanium_memory", {
    description = S("Luanium Memory"),
    inventory_image = "luamemory.png",
    groups = { ui_luacs = 1 },
})

do -- Luanium Memory recipe scope
    local Luanium_Memory = "sbz_resources:luanium_memory"
    local RC = "sbz_resources:retaining_circuit"
    local Lu = "sbz_resources:luanium"
    core.register_craft({
        output = Luanium_Memory,
        recipe = {
            { RC, RC, RC },
            { RC, Lu, RC },
            { RC, RC, RC },
        },
    })
end

do -- Lua Chip recipe scope\
    local Lua_Chip = "sbz_resources:lua_chip"
    local EC = "sbz_resources:emittrium_circuit"
    local Lu = "sbz_resources:luanium"
    local St = "sbz_resources:stone"
    core.register_craft({
        output = Lua_Chip,
        recipe = {
            { EC, Lu, EC },
            { Lu, St, Lu },
            { EC, Lu, EC },
        },
    })
end
