-- btw "ms_used" means "milliseconds taken" in this codebase

--- pos/meta should be updated on move

---@class luac_sandbox
---@field pos vector
---@field meta table|userdata
---@field thread thread
---@field env table
---@field id string
---@field events any[]
---@field getting_event boolean|nil for coroutine.yield('get_event')
---@field dead boolean
---@field shared_table table|nil

local S = core.get_translator("sbz_luacontroller")

---@type { [string]: luac_sandbox }
sbz_luacs.sandboxes = {}

function sbz_luacs.update_sandbox_pos(sandbox, new_pos)
    sandbox.pos = vector.copy(new_pos)
    sandbox.meta = core.get_meta(new_pos)
end

function sbz_luacs.is_on(meta)
    return meta:get_int("luac_on") == 1
end

-- Use sbz_luacs.set_state to turn off the sandbox, not this
-- This is used by sbz_luacs.set_state, and called manually when the luac is dug
function sbz_luacs.remove_sandbox(pos, meta)
    local id = meta:get_string("ID")
    if sbz_luacs.sandboxes[id] then
        sbz_luacs.sandboxes[id].dead = true
        sbz_luacs.sandboxes[id] = nil
    end
    meta:set_string("ID", "")
end

function sbz_luacs.set_state(pos, meta, state)
    local current_state = meta:get_int("luac_on")
    local new_state = state and 1 or 0
    meta:set_int("luac_on", new_state)
    if current_state ~= new_state then -- if the current state is going to get changed
        if state == false then
            sbz_luacs.remove_sandbox(pos, meta)
        elseif state == true then
            sbz_luacs.create_sandbox(pos, meta)
        end
    end
    sbz_luacs.ui(pos, meta) -- NOTE: Is this too annoying?
end

function sbz_luacs.can_run_sandbox(meta)
    if sbz_luacs.is_on(meta) == false then return false end
    if meta:get_int("bill") ~= 0 then return false end
    if (meta:get_float("ms_used")) > sbz_luacs.max_ms_per_second then return false end
    return true
end

function sbz_luacs.create_sandbox(pos, meta)
    if not sbz_luacs.can_run_sandbox(meta) then return false end

    local id = tostring(math.random(-999000, 999000)) -- good enough probably, i hope

    local sandbox = {
        pos = pos,
        meta = meta,
        id = id,
        events = {},
    }

    sandbox.env = sbz_luacs.get_env(sandbox)

    -- Not to be confused with sbz_luacs.create_sandbox, or the `sandbox` variable that is already partially made, this is its own thing
    local thread, syntax_errors = slua.create_sandbox({
        code = meta:get_string("code"),
        env = sandbox.env,
        chunkname = "main",
    })

    if syntax_errors then
        sbz_luacs.luac_error(pos, sbz_luacs.stringify_syntax_error(syntax_errors, meta:get_string("code")))
        sbz_luacs.set_state(pos, meta, false)
        return false
    end

    sandbox.thread = thread

    sbz_luacs.sandboxes[id] = sandbox

    meta:set_string("ID", id)
    meta:mark_as_private("ID")

    sbz_luacs.log(S("Created sandbox @") .. vector.to_string(pos))

    local ok = sbz_luacs.send_event_to_sandbox(pos, { type = "program" })

    if not ok then return false end
    return id
end

-- WARN: This is for internal use, please use sbz_luacs.send_event_to_sandbox instead unless you know what you are doing
-- This function differs from sbz_luacs.send_event_to_sandbox in that it just activates it, it doesn't store or process the event
-- sbz_luacs.send_event_to_sandbox just stores the event, doesn't actually call the sandbox with it, this function has the power to *actually* send an event, okay this is confusing
---@param event any|nil
---@param sandbox luac_sandbox
function sbz_luacs.activate_sandbox(sandbox, event)
    if sandbox.dead then return false end -- ideally nothing should have a reference to the sandbox anymore
    if not sbz_luacs.can_run_sandbox(sandbox.meta) then return false end
    if event then sandbox.getting_event = false end

    local meta = sandbox.meta
    local pos = sandbox.pos

    local t0 = sbz_api.clock_ms()
    local ok, errmsg = slua.run_sandbox(sandbox.thread, sandbox.env, event)
    local time = (sbz_api.clock_ms() - t0)
    meta:set_float("ms_used", meta:get_float("ms_used") + time)

    sbz_luacs.log("Activated " .. vector.to_string(pos))

    if coroutine.status(sandbox.thread) == "dead" then sbz_luacs.set_state(pos, meta, false) end

    if not ok then
        sbz_luacs.luac_error(pos, errmsg)
        return false
    else
        local value = errmsg
        sbz_luacs.after_yield(pos, value, sandbox)
        return true
    end
end

function sbz_luacs.send_event_to_sandbox(pos, event)
    local meta = core.get_meta(pos)

    local id = meta:get_string("ID")
    local sandbox = sbz_luacs.sandboxes[id]

    -- *Automatically create a sandbox if there isn't one*
    if not sandbox then
        local new_id = sbz_luacs.create_sandbox(pos, meta)
        if not new_id then return false end
        meta:set_string("ID", new_id)

        id = new_id
        sandbox = sbz_luacs.sandboxes[id]
    end

    if not sandbox then
        core.log("warning", vector.to_string(pos) .. ": sandbox failed to initialize somehow, this should not happen")
        sbz_luacs.set_state(pos, meta, false)
        return
    end -- Something went horribly wrong

    -- just in case it moved, unlikely
    sbz_luacs.update_sandbox_pos(sandbox, pos)
    sbz_luacs.update_env_links(meta, sandbox.env)

    if sandbox.getting_event then
        if event == nil then return true end
        return sbz_luacs.activate_sandbox(sandbox, event) -- only place where an event is passed
    end

    if event ~= nil then
        if #sandbox.events > sbz_luacs.max_events then table.remove(sandbox.events, 1) end
        table.insert(sandbox.events, event)
    end

    -- if sandbox can't run, the activate_sandbox function doesn't let it
    -- the reason it isn't checked here, is because events need to get processed before its checked
    return sbz_luacs.activate_sandbox(sandbox, nil)
end

sbz_luacs.delayable_functions.send_event_to_sandbox = sbz_luacs.send_event_to_sandbox

function sbz_luacs.calculate_bill(ms_used)
    return math.ceil(ms_used) * 4
end

-- switching station action
function sbz_luacs.on_tick(pos, _, meta, supply, demand)
    local old_bill = meta:get_int("bill")

    if sbz_luacs.is_on(meta) then
        sbz_api.turn_on(pos)
    else
        sbz_api.turn_off(pos)
    end

    if old_bill ~= 0 then
        local bill = old_bill
        local result = math.max(0, bill - (supply - demand))
        meta:set_int("bill", result)
        meta:set_string("infotext", S("Luacontroller needs power: ") .. bill .. "Cj")
        return math.max(0, meta:get_int("bill") - result)
    end

    if sbz_luacs.is_on(meta) == false then
        meta:set_string("infotext", "Off.")
        return 0
    end

    local ms_used = meta:get_float("ms_used")
    local bill = sbz_luacs.calculate_bill(ms_used)

    local net = supply - demand
    local power_consumed

    if net < bill then -- bill needs to get paid over multiple ticks, that means that your luacontroller will also not work
        local result = math.max(0, bill - net)
        meta:set_int("bill", result)
        power_consumed = math.max(0, meta:get_int("bill") - result)
    else
        meta:set_int("bill", 0)
        power_consumed = bill
    end

    meta:set_string("infotext", string.format("Lag: %s/%sms\n", math.floor(ms_used), sbz_luacs.max_ms_per_second))

    meta:set_float("ms_used", 0)

    sbz_luacs.send_event_to_sandbox(pos, { type = "tick", supply = supply, demand = demand })

    return power_consumed
end

-- Gives a nice view of all sandboxes
-- Good for debugging
core.register_chatcommand("view_sandboxes", {
    description = S("Gives a view of all the sandboxes, mostly for debugging."),
    privs = { ["server"] = true },
    func = function(_, _)
        local msg = {}
        for id, sandbox in pairs(sbz_luacs.sandboxes) do
            table.insert(
                msg,
                ("#%s: pos: %s || getting event?: %s"):format(
                    id,
                    vector.to_string(sandbox.pos),
                    sandbox.getting_event and "yes" or "no"
                )
            )
        end
        return true, table.concat(msg, "\n")
    end,
})
