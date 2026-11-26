-- Loaded by busted before every spec (see .busted).
-- Exposes `sbz_env.load()`, which builds a fresh engine mock and runs the real init.lua.

-- The mod targets Luanti's LuaJIT, and the mock needs newproxy, unpack, loadstring, setfenv.
if not jit then
    error("sbz_ui specs need LuaJIT, not " .. _VERSION .. ". Run: busted --lua=luajit", 0)
end

local lfs = require("lfs")

local MOD_ROOT = lfs.currentdir()
package.path = MOD_ROOT .. "/spec/?.lua;" .. package.path

local engine = require("support.engine")

local sbz_env = {}
sbz_env.root = MOD_ROOT

-- Widget-tree helpers: sbz_env.widgets.first(tree, { type = "Button", label = "Open" })
sbz_env.widgets = require("support.widgets")

---Fresh engine mock plus the real mod. Register items and crafts afterwards, then call
---`env.initialize()` to run the startup phases.
---@param opts? { settings?: table<string, any>, mods?: table<string, string>, creative?: boolean, features?: table<string, boolean>, globals?: table|fun(env: table): table }
---@return table env
function sbz_env.load(opts)
    opts = opts or {}
    opts.mods = opts.mods or {}
    opts.mods.sbz_ui = MOD_ROOT
    lfs.mkdir("/tmp/sbz_ui_spec_world")
    os.remove("/tmp/sbz_ui_spec_world/sbz_ui_home.home")

    local env = engine.install(opts)
    dofile(MOD_ROOT .. "/init.lua")

    function env.initialize()
        sbz_ui.initialize()
        env.run_after()
    end
    return env
end

_G.sbz_env = sbz_env
