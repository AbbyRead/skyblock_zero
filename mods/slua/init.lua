-- Option and error types: see lua_ls/init.d.lua

---@diagnostic disable-next-line: lowercase-global
---@class slua
slua = {}

local mp = core.get_modpath("slua")

dofile(mp .. "/import_tl.lua")
dofile(mp .. "/misc.lua")
dofile(mp .. "/sandbox.lua")
dofile(mp .. "/env.lua")

if core.get_node then -- HACK: for detecting async env, there should be a better way to do this
    core.register_async_dofile(mp .. "/init.lua")
end
