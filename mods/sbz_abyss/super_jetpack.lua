local S = core.get_translator("sbz_abyss")

-- A Jetpack with 4x the battery, 2x the speed, and it grants the ability to fly.

local super_jetpack_durability_s = 60 * 20 -- super jetpack durability, in seconds
local super_jetpack_velocity = vector.new(0, 30, 0) -- multiplied by dtime
local super_jetpack_full_charge = 20000 * 4 -- 80kcj power needed for a super jetpack
local super_jetpack_durability_save_during_sneak_flight = 2
local super_jetpack_idle_drain = (65535 / 300) * 0.25 -- minimum drain while turned on: 0.25x the normal Jetpack's power use
local default_number_of_particles = 20
local super_jetpack_boost = 6

local super_jetpack_users = {}
sbz_api.super_jetpack_users = super_jetpack_users
local super_jetpack_sounds = {}
local super_jetpack_charge_per_1_wear = (super_jetpack_full_charge / 65535)
local super_jetpack_monoid = "sbz_abyss:super_jetpack"
local super_jetpack_speed = player_monoids.speed

local function edit_stack_image(user, stack)
    if stack:get_name() == "sbz_abyss:super_jetpack" then
        if super_jetpack_users[user] then
            stack:get_meta():set_string("inventory_image", "super_jetpack_on.png")
        else
            stack:get_meta():set_string("inventory_image", "super_jetpack_off.png")
        end
    end
end

local function stop_jetpack_sound(player)
    if super_jetpack_sounds[player] then
        core.sound_fade(super_jetpack_sounds[player], -3.0, 0)
        super_jetpack_sounds[player] = nil
    end
end

local function deactivate_super_jetpack(name, player)
    local slot = super_jetpack_users[name]
    if not slot then return end
    super_jetpack_users[name] = nil
    stop_jetpack_sound(name)
    if player then
        player_monoids.fly:del_change(player, super_jetpack_monoid)
        super_jetpack_speed:del_change(player, super_jetpack_monoid)
        local stack = player:get_inventory():get_stack("main", slot)
        if stack and stack:get_name() == "sbz_abyss:super_jetpack" then
            edit_stack_image(name, stack)
            player:get_inventory():set_stack("main", slot, stack)
        end
    end
end
sbz_api.deactivate_super_jetpack = deactivate_super_jetpack

core.register_tool("sbz_abyss:super_jetpack", {
    ui_category = "wearables",
    description = S("Super Jetpack"),
    info_extra = S("4x the battery, 2x the speed, and the ability to fly. Drains power while switched on"),
    inventory_image = "super_jetpack_off.png",
    stack_max = 1,
    tool_capabilities = {}, -- No specific tool capabilities, as it's not meant for digging
    wear_color = {
        blend = "constant",
        color_stops = {
            [0] = "lime",
        },
    },
    groups = { disable_repair = 1, power_tool = 1 },
    wear_represents = "power",
    on_use = function(itemstack, user, pointed_thing)
        -- Check if user is valid
        if not user or user.is_fake_player then return itemstack end
        local wear = itemstack:get_wear()
        local username = user:get_player_name()
        if wear < 65535 then
            if super_jetpack_users[username] then
                deactivate_super_jetpack(username, user)
            else
                -- The Super Jetpack and the Jetpack are exclusive
                if type(sbz_api.deactivate_jetpack) == "function" then sbz_api.deactivate_jetpack(username, user) end
                super_jetpack_users[username] = user:get_wield_index()
                player_monoids.fly:add_change(user, true, super_jetpack_monoid)
            end
        else
            core.chat_send_player(user:get_player_name(), S("Super Jetpack ran out of charge"))
        end
        edit_stack_image(username, itemstack)
        return itemstack
    end,
    on_place = sbz_api.on_place_recharge(super_jetpack_charge_per_1_wear, function(stack, player, pointed)
        edit_stack_image(player:get_player_name(), stack)
    end),
})

core.register_on_leaveplayer(function(player)
    local name = player:get_player_name()
    if super_jetpack_sounds[name] then
        core.sound_stop(super_jetpack_sounds[name])
        super_jetpack_sounds[name] = nil
    end
    deactivate_super_jetpack(name, player)
end)

local speed = player_monoids.speed
core.register_globalstep(function(dtime)
    local gravity = vector.new(0, -9.81, 0)

    for player in pairs(super_jetpack_users) do
        local real_player = core.get_player_by_name(player)
        if real_player and real_player:is_valid() then
            local slot = super_jetpack_users[player]
            local super_jetpack_item = real_player:get_inventory():get_stack("main", slot)
            if super_jetpack_item:get_name() ~= "sbz_abyss:super_jetpack" then
                deactivate_super_jetpack(player, real_player)
            end
            if super_jetpack_item:get_wear() >= 65535 then deactivate_super_jetpack(player, real_player) end
            if sbz_api.no_fly_list[player] then
                if sbz_api.no_fly_list[player] == true then deactivate_super_jetpack(player, real_player) end
            end

            local controls = real_player:get_player_control()

            local num_particles = 0
            if (controls.sneak or controls.aux1) and controls.jump and super_jetpack_users[player] then
                speed:add_change(real_player, super_jetpack_boost, "sbz_abyss:super_jetpack_boost")
                real_player:add_velocity((super_jetpack_velocity / 2) * dtime)
                super_jetpack_item:set_wear(
                    math.min(
                        65535,
                        super_jetpack_item:get_wear()
                            + 65535
                                * ((super_jetpack_durability_s * (1 / super_jetpack_durability_save_during_sneak_flight)) ^ -1)
                                * dtime
                    )
                ) -- this works, do not question it
                num_particles = default_number_of_particles / 5
            elseif controls.jump and super_jetpack_users[player] then
                speed:add_change(real_player, super_jetpack_boost, "sbz_abyss:super_jetpack_boost")
                real_player:add_velocity(super_jetpack_velocity * dtime)
                super_jetpack_item:set_wear(
                    math.min(65535, super_jetpack_item:get_wear() + (65535 * (super_jetpack_durability_s ^ -1)) * dtime)
                ) -- this works, do not question it
                num_particles = default_number_of_particles
            else
                speed:del_change(real_player, "sbz_abyss:super_jetpack_boost")
                if super_jetpack_users[player] then
                    super_jetpack_item:set_wear(
                        math.min(65535, super_jetpack_item:get_wear() + super_jetpack_idle_drain * dtime)
                    )
                end
            end

            local is_thrusting = controls.jump and super_jetpack_users[player]
            if is_thrusting then
                if not super_jetpack_sounds[player] then
                    super_jetpack_sounds[player] = core.sound_play(
                        { name = "mix_jetpack_loop", gain = 1.0, pitch = 0.8 },
                        {
                            object = real_player,
                            loop = true,
                            fade = 3.0,
                            max_hear_distance = 16,
                        }
                    )
                end
            else
                stop_jetpack_sound(player)
            end

            edit_stack_image(player, super_jetpack_item)
            real_player:get_inventory():set_stack("main", slot, super_jetpack_item)
            if num_particles ~= 0 then
                -- make a effect

                local vel = real_player:get_velocity()
                local vel_within = vector.new(2, 2, 2)
                -- I don't know why this works but with vel/accel already relative
                -- to the player (attached), you also add the player's velocity
                -- on top of that, and that stops it from lagging behind
                -- (jetpack particles to the nostrils)
                -- when player y-velocity is ~ -20 or faster
                local particle_vel = -super_jetpack_velocity + vel:multiply(vector.new(0, 1, 0))

                core.add_particlespawner({
                    amount = num_particles,
                    time = dtime,
                    texture = "star.png",
                    attached = real_player,
                    texpool = {
                        "star.png^[colorize:red",
                        "star.png^[colorize:blue",
                        "star.png^[colorize:green",
                    },
                    -- space!!
                    drag = 0,
                    exptime = { min = 1, max = 2 },
                    -- relative to the player's
                    vel = { min = particle_vel - vel_within, max = particle_vel + vel_within },
                    acc = gravity,
                    radius = { min = 0.1, max = 0.3, bias = 1 },
                    glow = 14,
                })
            end
        else
            stop_jetpack_sound(player)
            super_jetpack_users[player] = nil
        end
    end
    for k, v in ipairs(core.get_connected_players()) do
        if not super_jetpack_users[v:get_player_name()] then
            speed:del_change(v, "sbz_abyss:super_jetpack_boost")
            player_monoids.fly:del_change(v, super_jetpack_monoid)
        end
    end
end)

do -- Super Jetpack recipe scope
    local SJ = "sbz_abyss:super_jetpack"
    local H = "sbz_abyss:super_jetpack_harness"
    local TH = "sbz_abyss:super_jetpack_thruster"
    core.register_craft({
        output = SJ,
        recipe = {
            { "", "", "" },
            { TH, H, TH },
            { "", "", "" },
        },
    })
end
