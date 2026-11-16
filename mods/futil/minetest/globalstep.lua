-- register a globalstep callback that runs every `period` seconds, optionally catching up. see docs/globalstep.md
local f = string.format

local dedicated_server_step = tonumber(core.settings:get("dedicated_server_step")) or 0.09

function futil.register_globalstep(def)
    if def.period then
        local elapsed = 0
        if def.catchup == "full" then
            assert(def.period > 0, "full catchup will cause an infinite loop if period is 0")
            core.register_globalstep(function(dtime)
                elapsed = elapsed + dtime
                if elapsed < def.period then return end
                elapsed = elapsed - def.period
                def.func(def.period)
                while elapsed > def.period do
                    elapsed = elapsed - def.period
                    def.func(def.period)
                end
            end)
        elseif def.catchup == "single" or def.catchup == true then
            assert(
                def.period >= dedicated_server_step,
                f(
                    "if period (%s) is less than dedicated_server_step (%s), single catchup will never fully catch up.",
                    def.period,
                    dedicated_server_step
                )
            )
            core.register_globalstep(function(dtime)
                elapsed = elapsed + dtime
                if elapsed < def.period then return end
                elapsed = elapsed - def.period
                def.func(def.period)
            end)
        else
            -- no catchup, just reset
            core.register_globalstep(function(dtime)
                elapsed = elapsed + dtime
                if elapsed < def.period then return end
                def.func(elapsed)
                elapsed = 0
            end)
        end
    else
        -- we do nothing useful
        core.register_globalstep(function(dtime)
            def.func(dtime)
        end)
    end
end
