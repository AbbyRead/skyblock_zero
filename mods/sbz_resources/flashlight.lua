-- Item is basically the same item as in backrooms_test it is functionally the same with some tweaks
-- Mainly being it doesnt depend on their libraries and it is refactored to not use their code
-- changed distances and made it so it doesnt go through walls

local OFF = "sbz_resources:flashlight"
local ON = "sbz_resources:flashlight_on"
local LIGHT = "sbz_resources:light_node_14"

local FULLWEAR = 65536
local DRAIN_PER_SEC = FULLWEAR / 60    -- battery lasts 60s while on
local RECHARGE_PER_SEC = FULLWEAR / 10 -- recharges in 10s while off

-- Beam settings
local BEAM_RANGE = 30   -- nodes
local BEAM_LAMPS = 5    -- light nodes spaced along the beam (plus the origin)
local LIGHT_LIFETIME = 1
local LIGHT_ELAPSED = 0.7 -- timer starts partly elapsed, so nodes expire ~0.3s after last refresh

-- Transient light node, removed shortly after the flashlight stops refreshing it
core.register_node(LIGHT, {
    description = "Transient Light Node",
    groups = { not_in_creative_inventory = 1 },
    paramtype = "light",
    drawtype = "airlike",
    floodable = true,
    pointable = false,
    walkable = false,
    buildable_to = true,
    sunlight_propagates = true,
    drop = "",
    light_source = 14,
    on_timer = function(pos)
        core.remove_node(pos)
    end,
})

local function use_flashlight(itemstack, user, pointed_thing)
    itemstack:set_name(itemstack:get_name() == ON and OFF or ON)
    return itemstack
end

local function register_flashlight(name, image, extra)
    local def = {
		ui_category = "tools",
        description = "Flashlight",
        info_extra = "Idea originated from The Backrooms Test",
        inventory_image = image,
        wield_image = "[combine:32x64:0,22=" .. image,
        wield_scale = { x = 3.0, y = 5.0, z = 2.0 },
        tool_capabilities = {
            damage_groups = { fleshy = 1 },
        },
        on_use = use_flashlight,
    }
    for k, v in pairs(extra or {}) do def[k] = v end
    core.register_tool(name, def)
end

register_flashlight(OFF, "flashlight_off.png")
register_flashlight(ON, "flashlight.png", {
    -- dropped flashlights land switched off
    on_drop = function(itemstack, dropper, pos)
        itemstack:set_name(OFF)
        return core.item_drop(itemstack, dropper, pos)
    end,
    groups = { not_in_creative_inventory = 1 },
})

local function eye_position(player)
    local info = player_info and player_info.get(player)
    local offset = (info and info.eye_offset) or { x = 0, y = 1.75, z = 0 }
    local base = player:get_pos()
    return { x = base.x + offset.x, y = base.y + offset.y, z = base.z + offset.z }
end

local function inside_solid(pos)
    local def = core.registered_nodes[core.get_node(pos).name]
    return def ~= nil and not (def.walkable == false or def.collision_box ~= nil or def.node_box ~= nil) 
end

-- How far (in whole nodes) the beam travels before reaching a surface
local function beam_reach(origin, dir)
    local far = {
        x = origin.x + dir.x * BEAM_RANGE,
        y = origin.y + dir.y * BEAM_RANGE,
        z = origin.z + dir.z * BEAM_RANGE,
    }
    -- objects = false, liquids = false: only nodes the player could actually point at
    for hit in core.raycast(origin, far, false, false) do
        if hit.type == "node" then
            return math.floor(vector.distance(origin, hit.intersection_point))
        end
    end
    return BEAM_RANGE
end

-- Place a light node in empty air, or keep an existing one alive
local function keep_lit(pos)
    local current = core.get_node(pos).name
    if current == "air" then
        core.set_node(pos, { name = LIGHT })
    elseif current ~= LIGHT then
        return
    end
    core.get_node_timer(pos):set(LIGHT_LIFETIME, LIGHT_ELAPSED)
end

-- True if nothing pointable sits between the eye and this position.
-- The ray starts at the lamp (always in open air) and runs back to the eye, so
-- it still catches walls when the eye itself is inside one (noclip).
local function can_see(origin, pos)
    for hit in core.raycast(pos, origin, false, false) do
        if hit.type == "node" then
            return false
        end
    end
    return true
end

local function cast_light(player)
    local origin = eye_position(player)
    if inside_solid(origin) then return end
    local dir = player:get_look_dir()
    local reach = beam_reach(origin, dir)

    local lamps = math.min(BEAM_LAMPS, reach)
    for k = 0, lamps do
        local dist = (lamps > 0) and (reach * k / lamps) or 0
        local pos = {
            x = origin.x + dir.x * dist,
            y = origin.y + dir.y * dist,
            z = origin.z + dir.z * dist,
        }
        if can_see(origin, pos) then
            keep_lit(pos)
        end
    end
end

local function add_wear(stack, amount)
    -- clamp so the item is never destroyed
    stack:set_wear(math.max(math.min(FULLWEAR - 1, stack:get_wear() + amount), 0))
end

core.register_globalstep(function(dtime)
    for _, player in ipairs(core.get_connected_players()) do
        local inv = player:get_inventory()
        local wield_index = player:get_wield_index()
        for i = 1, inv:get_size("main") do
            local stack = inv:get_stack("main", i)
            local name = stack:get_name()

            if name == OFF then
                -- recharge while switched off
                if stack:get_wear() > 0 then
                    add_wear(stack, -RECHARGE_PER_SEC * dtime)
                    inv:set_stack("main", i, stack)
                end

            elseif name == ON then
                if i ~= wield_index then
                    -- no longer held: switch off
                    stack:set_name(OFF)
                    inv:set_stack("main", i, stack)
                elseif stack:get_wear() > FULLWEAR - 2 then
                    -- battery dead
                    stack:set_name(OFF)
                    inv:set_stack("main", i, stack)
                else
                    add_wear(stack, DRAIN_PER_SEC * dtime)
                    inv:set_stack("main", i, stack)
                    cast_light(player)
                end
            end
        end
    end
end)

-- switch off a held flashlight on logout
core.register_on_leaveplayer(function(player)
    local stack = player:get_wielded_item()
    if stack:get_name() == ON then
        stack:set_name(OFF)
        player:set_wielded_item(stack)
    end
end)

do -- Flashlight recipe scope
    local T1 = "pipeworks:tube_1"
    local MP = "sbz_resources:matter_plate"
    local SB = "sbz_resources:strange_blob"
    local SC = "sbz_resources:simple_circuit"
    core.register_craft({
        output = OFF,
        recipe = {
            { T1, MP, "" },
            { MP, SB, MP },
            { "", MP, SC },
        },
    })
end
