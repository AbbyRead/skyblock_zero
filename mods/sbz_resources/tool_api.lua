--[[
    Drill / tool API

    Shared helpers for the matter/antimatter mining tools (annihilators, robotic arm, electric drill)
    and for electrically powered tools (drill, laser, strange blob cleaner).

      sbz_api.drill.times(fastest, slowest)       dig-time table for node levels 1..3
      sbz_api.drill.manual_sounds(air_gain, air_pitch)  sounds shared by the hand-held tools
      sbz_api.drill.register_power_tool(name, def, opts)
      sbz_api.drill.register_drill(name, def, opts)

    opts for the power tool functions:
      max_wear       wear points a full charge represents
      power_per_use  power cost of one use
      on_recharged   optional fun(stack, user, pointed), called after recharging from a battery
]]

sbz_api.drill = {}
local drill = sbz_api.drill

---Dig times for node levels 1..3: `slowest` for level 1, down by `fastest` per level.
---@param fastest number
---@param slowest number
---@return table<integer, number>
function drill.times(fastest, slowest)
    local times = {}
    for level = 1, 3 do
        times[level] = fastest * -(level - 1) + slowest
    end
    return times
end

---@param air_gain number
---@param air_pitch number
---@param use_gain? number Default 0.4.
---@return table
function drill.manual_sounds(air_gain, air_pitch, use_gain)
    return {
        breaks = { name = "mix_small_poof", gain = 1.0, pitch = 1.0 },
        punch_use = { name = "mix_tool_hit_wump", gain = use_gain or 0.4, pitch = 1.0, fade = 5.0 },
        punch_use_air = { name = "mix_short_fwip", gain = air_gain, pitch = air_pitch },
    }
end

---Register a tool whose wear bar is its charge: recharges on batteries and in wielders.
---Fields already set on `def` are kept.
---@param name string
---@param def table
---@param opts { max_wear: number, power_per_use: number, on_recharged?: function }
function drill.register_power_tool(name, def, opts)
    local charge_per_1_wear = (opts.max_wear / 65535) * opts.power_per_use
    def.groups = def.groups or {}
    def.groups.disable_repair = 1
    def.groups.power_tool = 1
    def.wear_represents = "power"
    def.wear_color = def.wear_color or { color_stops = { [0] = "lime" } }
    def.charge_per_use = opts.power_per_use
    def.on_place = sbz_api.on_place_recharge(charge_per_1_wear, opts.on_recharged)
    def.powertool_charge = sbz_api.powertool_charge(charge_per_1_wear)
    core.register_tool(name, def)
end

---Power tool that mines: each use costs charge, and a fully drained one loses its capabilities
---(but is kept) until it is recharged.
---@param name string
---@param def table
---@param opts { max_wear: number, power_per_use: number }
function drill.register_drill(name, def, opts)
    local max_wear = opts.max_wear
    def.after_use = function(stack)
        -- add_wear_by_uses destroys the tool once it passes 65535, and one use is ~131 wear,
        -- so checking for >= 65500 beforehand missed most of the time. Clamp instead, an empty drill is kept.
        local wear = math.min(stack:get_wear() + math.ceil(65535 / max_wear), 65500)
        stack:set_wear(wear)
        if wear >= 65500 then stack:get_meta():set_tool_capabilities({}) end
        return stack
    end
    drill.register_power_tool(name, def, {
        max_wear = max_wear,
        power_per_use = opts.power_per_use,
        on_recharged = function(stack)
            if stack:get_wear() < 65530 then stack:get_meta():set_tool_capabilities(nil) end
        end,
    })
end
