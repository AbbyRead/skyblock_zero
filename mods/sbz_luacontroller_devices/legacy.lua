-- Aliases :D
-- (not tested, would be a pain)
-- (these arent backwards compatible replacements, no, not at all)

local nodes = {
    "builder",
    "formspec_screen",
    "gpu",
    "hologram_projector",
    "memcontroller",
    "luanium_attractor",
    "nic",
    "noteblock",
    "object_detector",
}

for _, v in pairs(nodes) do
    core.register_alias("sbz_logic_devices:" .. v, "sbz_luacontroller_devices:" .. v)
end

core.register_alias("sbz_logic_devices:toggle", "sbz_luacontroller_devices:switch")
core.register_alias("sbz_logic_devices:button", "sbz_luacontroller_devices:switch")

core.register_alias("sbz_logic_devices:matrix_screen", "sbz_luacontroller_devices:screen")

core.register_alias("sbz_logic_devices:node_db", "sbz_luacontroller_devices:item_database")
