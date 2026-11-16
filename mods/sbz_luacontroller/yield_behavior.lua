-- This file is responsible for the behavior of `coroutine.yield` in luacontroller sandboxes

local S = core.get_translator("sbz_luacontroller")

sbz_luacs.yield_functions = {}

sbz_luacs.yield_functions["get_event"] = {
    typedef = {},
    f = function(_, _, sandbox)
        sandbox.getting_event = true

        local e = sandbox.events[#sandbox.events]
        if e then sbz_luacs.delay(0, sbz_luacs.delayable_functions.get_event_to_sandbox, sandbox) end
    end,
}

sbz_luacs.yield_functions["wait"] = {
    typedef = {
        time = function(n)
            if type(n) ~= "number" then return false end
            if n < 0 then return false end
            return true
        end,
    },
    f = function(_, response, sandbox)
        sbz_luacs.delay(response.time, sbz_luacs.delayable_functions.wait_resume, sandbox)
    end,
}

local function wait_resume(sandbox)
    sbz_luacs.send_event_to_sandbox(sandbox.pos, { type = "wait" })
end

sbz_luacs.delayable_functions.wait_resume = wait_resume

sbz_luacs.delayable_functions.get_event_to_sandbox = function(sandbox)
    if sandbox.getting_event then
        -- this must be the only place where sandbox.events is popped
        sbz_luacs.activate_sandbox(sandbox, table.remove(sandbox.events))
    end
end

---@param typedef { [string?]: fun(x: any): boolean }
---@param obj any
local function validate_types(obj, typedef)
    if type(obj) ~= "table" then return false end
    for name, f in pairs(typedef) do
        if f(obj[name]) == false then return false, name end
    end
    return true
end

function sbz_luacs.after_yield(pos, response, sandbox)
    if response == "timeout" then -- from slua, should be equal to doing wait(0)
        if not sandbox.getting_event then
            sbz_luacs.delay(0, sbz_luacs.delayable_functions.send_event_to_sandbox, pos, nil)
        end
    end
    if type(response) ~= "table" then return end
    if type(response.type) ~= "string" then return end

    local yield_function = sbz_luacs.yield_functions[response.type]
    if not yield_function then return end

    local ok, wrong_key = validate_types(response, yield_function.typedef)
    if ok then
        yield_function.f(pos, response, sandbox)
        return
    end

    if wrong_key then
        sbz_luacs.luac_print(
            pos,
            sbz_luacs.loglevels.warning,
            S(
                'The key "@1" provided to the yield command "@2" is the wrong type.',
                tostring(wrong_key),
                tostring(wrong_key)
            )
        )
        return
    end
end
