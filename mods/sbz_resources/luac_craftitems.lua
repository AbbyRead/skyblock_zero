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

do
    core.register_craft({
        output = "sbz_resources:luanium_memory",
        recipe = {
            { "sbz_resources:retaining_circuit", "sbz_resources:retaining_circuit", "sbz_resources:retaining_circuit" },
            { "sbz_resources:retaining_circuit", "sbz_resources:luanium", "sbz_resources:retaining_circuit" },
            { "sbz_resources:retaining_circuit", "sbz_resources:retaining_circuit", "sbz_resources:retaining_circuit" },
        },
    })
end

do
    core.register_craft({
        output = "sbz_resources:lua_chip",
        recipe = {
            { "sbz_resources:emittrium_circuit", "sbz_resources:luanium", "sbz_resources:emittrium_circuit" },
            { "sbz_resources:luanium", "sbz_resources:stone", "sbz_resources:luanium" },
            { "sbz_resources:emittrium_circuit", "sbz_resources:luanium", "sbz_resources:emittrium_circuit" },
        },
    })
end
