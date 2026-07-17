local S = core.get_translator("sbz_luacontroller_devices")

local max_attract = 10

sbz_api.register_machine("sbz_luacontroller_devices:luanium_attractor", {
    description = S("Luanium Meteorite Attractor"),
    info_extra = S("At this point it might as well be a black hole..."),
    tiles = { "luac_luanium_attractor.png" },
    groups = { ui_luacs = 1, matter = 1, charged = 1, sbz_machine_subticking = 1 },
    _luacomm_receive = function(pos, msg, _)
        if type(msg) == "number" then msg = { attract = msg } end
        if type(msg) ~= "table" then return end
        if type(msg.attract) ~= "number" then return end
        if msg.attract ~= msg.attract then return end
        msg.attract = math.max(-max_attract, math.min(max_attract, msg.attract))
        if msg.type == nil or msg.type == "manual" then
            sbz_api.attract_meteorites(pos, 1, msg.attract)
        else
            core.get_meta(pos):set_float("attract", msg.attract)
        end
    end,
    action_subtick = function(pos, _, meta, supply, demand)
        local attract = meta:get_float("attract")
        local time = meta:get_float("time")
        if time == 0 then
            time = os.clock()
            meta:set_float("time", time)
        end

        local dtime = math.abs(time - os.clock())
        meta:set_float("time", os.clock())
        if attract == 0 then
            meta:set_string("infotext", "Idle")
            return 0
        else
            if supply > demand + math.abs((attract * 10)) then
                meta:set_string("infotext", S("Working, power use: ") .. math.abs(attract * 10) * 4 .. "Cj")
                sbz_api.attract_meteorites(pos, dtime, attract)
            else
                meta:set_string("infotext", S("Not enough power"))
            end
            return math.floor(math.abs(attract * 10))
        end
    end,
    action = function()
        return 0
    end,
})

do
    local Luanium_Attractor = "sbz_luacontroller_devices:luanium_attractor"
    local Lu = "sbz_resources:luanium"
    local GA = "sbz_meteorites:gravitational_attractor"
    local LC = "sbz_resources:lua_chip"
    local GR = "sbz_meteorites:gravitational_repulsor"
    core.register_craft({
        output = Luanium_Attractor,
        recipe = {
            { Lu, GA, Lu },
            { Lu, LC, Lu },
            { Lu, GR, Lu },
        },
    })
end
