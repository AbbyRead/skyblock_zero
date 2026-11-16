local http = core.request_http_api()
local mp = core.get_modpath("sbz_luacontroller_devices")
local S = core.get_translator("sbz_luacontroller_devices")

core.register_privilege("nic_user", {
    description = S(
        'If the server has priv locked the HTTP interface controller, this priv makes you able to place it. Called "nic_user" for legacy reasons'
    ),
    give_to_admin = true,
    give_to_singleplayer = true,
})

dofile(mp .. "/signs.lua")
dofile(mp .. "/screen.lua")
dofile(mp .. "/switch.lua")
dofile(mp .. "/formspec_screen.lua")
dofile(mp .. "/object_detector.lua")
dofile(mp .. "/noteblock.lua")
dofile(mp .. "/item_db.lua")
dofile(mp .. "/builder.lua")
dofile(mp .. "/memory_controller.lua")
dofile(mp .. "/gpu/gpu.lua")
dofile(mp .. "/meteorite_attractor.lua")
if http then assert(loadfile(mp .. "/nic.lua"))(http) end
dofile(mp .. "/message_bus.lua")
dofile(mp .. "/hologram_projector.lua")
dofile(mp .. "/disks.lua")
dofile(mp .. "/node_mover.lua")
dofile(mp .. "/node_inspector.lua")
dofile(mp .. "/legacy.lua")
