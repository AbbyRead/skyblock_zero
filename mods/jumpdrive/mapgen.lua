local metric_mapgen_events_count

if core.get_modpath("monitoring") then
    metric_mapgen_events_count =
        monitoring.gauge("jumpdrive_mapgen_events_count", "number of events in the mapgen cache")
end

local events = {} -- list of {minp, time}
jumpdrive.mapgen = {}

-- IPC keys shared with the mapgen environment.
local COUNTER_KEY = "jumpdrive:mapgen_event_count"
local EVENT_PREFIX = "jumpdrive:mapgen_event:"

-- Register the separate mapgen environment script.
local modpath = core.get_modpath("jumpdrive")
core.register_mapgen_script(modpath .. "/mapgen_env.lua")

-- Track the last received event.
local last_event_id = core.ipc_get(COUNTER_KEY) or 0

jumpdrive.mapgen.reset = function()
    events = {}
end

-- Receive mapgen events from the separate environment.
local function collect_mapgen_events()
    local latest_id = core.ipc_get(COUNTER_KEY) or last_event_id

    while last_event_id < latest_id do
        local event_id = last_event_id + 1
        local event_key = EVENT_PREFIX .. event_id
        local event = core.ipc_get(event_key)

        -- The mapgen thread might not have finished writing yet.
        if not event then
            break
        end

        table.insert(events, event)
        core.ipc_set(event_key, nil)

        last_event_id = event_id
    end
end

-- Cleanup.
local timer = 0

core.register_globalstep(function(dtime)
    collect_mapgen_events()

    timer = timer + dtime
    if timer < 5 then return end
    timer = 0

    local time = core.get_us_time()
    local delay_seconds = 10

    local copied_events = events
    events = {}

    local count = 0
    for _, event in ipairs(copied_events) do
        if event.time > (time - (delay_seconds * 1000000)) then
            -- still recent
            table.insert(events, event)
            count = count + 1
        end
    end

    if metric_mapgen_events_count then metric_mapgen_events_count.set(count) end
end)

-- true = mapgen recently active in that area
jumpdrive.check_mapgen = function(pos)
    for _, event in ipairs(events) do
        if vector.distance(pos, event.minp) < 200 then return true end
    end

    return false
end
