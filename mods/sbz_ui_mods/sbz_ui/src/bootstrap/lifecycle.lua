-- Startup lifecycle: one idempotent initialize() that runs named phases in order, then the
-- callbacks other mods registered with `register_on_initialized`. This module only sequences;
-- the phase bodies belong to the recipe and category modules and are wired in by init.lua.

local INIT_DELAY_SECONDS = 0.01

---@alias sbz_ui.InitPhase { name: string, run: fun() }

local lifecycle = {}

---@type sbz_ui.InitPhase[]
local phases = {}
---@type fun()[]
local initialized_callbacks = {}
local running = false
local ready = false
-- Progress survives a failed run so a retry resumes where it stopped.
local next_phase = 1
local next_callback = 1

---Run once after recipes and categories finish building; ignored after that.
---@param callback fun()
function sbz_ui.register_on_initialized(callback)
    assert(type(callback) == "function")
    if ready or running then
        core.log("warning", "[sbz_ui] register_on_initialized called after initialization; callback not run")
        return
    end
    table.insert(initialized_callbacks, callback)
end

---True once every phase and initialized callback has run.
---@return boolean
function sbz_ui.is_ready()
    return ready
end

---Set the ordered initialization phases. Called once by init.lua.
---@param list sbz_ui.InitPhase[]
function lifecycle.set_phases(list)
    assert(#phases == 0, "sbz_ui: init phases already set")
    for _, phase in ipairs(list) do
        assert(type(phase.name) == "string" and type(phase.run) == "function")
        phases[#phases + 1] = phase
    end
end

local function run_remaining()
    while next_phase <= #phases do
        phases[next_phase].run()
        next_phase = next_phase + 1
    end
    while next_callback <= #initialized_callbacks do
        initialized_callbacks[next_callback]()
        next_callback = next_callback + 1
    end
end

---Build recipe and category data. Safe to call more than once. If a phase or callback raises,
---the error propagates and a later call resumes at the step that failed (a phase must undo
---its own partial work before raising).
function sbz_ui.initialize()
    if ready or running then return end
    running = true
    local ok, err = pcall(run_remaining)
    running = false
    if not ok then error(err, 0) end
    ready = true
end

-- Deferred with core.after rather than core.register_on_mods_loaded so that recipes registered
-- by other mods' own on_mods_loaded callbacks are already in. Do not shorten without verifying
-- that guarantee.
function lifecycle.schedule_initialize()
    core.after(INIT_DELAY_SECONDS, sbz_ui.initialize)
end

return lifecycle
