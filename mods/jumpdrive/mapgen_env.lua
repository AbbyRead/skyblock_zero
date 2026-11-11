-- Runs in the separate mapgen environment.
local core = _G.core --[[@as sbz.MapgenCore]]

local COUNTER_KEY = "jumpdrive:mapgen_event_count"
local EVENT_PREFIX = "jumpdrive:mapgen_event:"

-- Allocate a unique event ID using atomic compare-and-swap.
local function get_next_event_id()
    while true do
        local current = core.ipc_get(COUNTER_KEY)
        local next_id = (current or 0) + 1

        if core.ipc_cas(COUNTER_KEY, current, next_id) then
            return next_id
        end
    end
end

-- Registered in the Mapgen Environment, not the main server environment.
core.register_on_generated(function(_, minp)
    local event_id = get_next_event_id()

    core.ipc_set(EVENT_PREFIX .. event_id, {
        minp = {
            x = minp.x,
            y = minp.y,
            z = minp.z,
        },
        time = core.get_us_time(),
    })
end)
