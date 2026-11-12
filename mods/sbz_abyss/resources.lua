local S = core.get_translator("sbz_abyss")

local storage = core.get_mod_storage()
local eat = core.item_eat(0)

core.register_craftitem("sbz_abyss:muonium", {
    ui_category = { "parts", "weird" },
    description = S("Muonium"),
    inventory_image = "muonium.png",
    stack_max = 256,
})

core.register_alias("sbz_abyss:muonium_glue", "sbz_abyss:muonium_paste")

core.register_craftitem("sbz_abyss:muonium_paste", {
    ui_category = { "consumables", "weird" },
    description = S("Muonium Paste"),
    inventory_image = "muonium_paste.png",
    stack_max = 256,
    on_use = sbz_api.on_place_precedence(function(itemstack, user, pointed)
        eat(itemstack, user, pointed)
        playereffects.apply_effect_type("stuck", 60, user)
    end),
})


do -- Muonium Paste recipe scope
    local Muonium_Paste = "sbz_abyss:muonium_paste"
    local MU = "sbz_abyss:muonium"
    local EM = "sbz_resources:raw_emittrium"
    local CD = "sbz_resources:core_dust"
    core.register_craft({
        type = "shapeless",
        output = Muonium_Paste ,
        recipe = { MU, CD, EM, },
    })
end

playereffects.register_effect_type(
    "stuck",
    "Stuck",
    "muonium_paste.png",
    { "clearable", "negative", "chat" },
    function(player)
        unlock_achievement(player:get_player_name(), "qid_stuck")
        player_monoids.speed:add_change(player, 0.1, "sbz_abyss:stuck")
    end,
    function(fx, player)
        player_monoids.speed:del_change(player, "sbz_abyss:stuck")
    end,
    false,
    true,
    2
)

core.register_craftitem("sbz_abyss:mysterious_orb", {
    ui_category = { "consumables", "weird" },
    description = S("Mysterious Orb"),
    inventory_image = "mysterious_orb.png",
    on_use = sbz_api.on_place_precedence(function(itemstack, user, pointed)
        eat(itemstack, user, pointed)
        local name = user:get_player_name()
        sbz_api.allow_players_in_abyss[name] = { state = "trapped" }
        storage:set_string("_player_abyss_state" .. name, "trapped")
    end),
})

do -- Mysterious Orb recipe scope
    local Mysterious_Orb = "sbz_abyss:mysterious_orb"
    local GR = "sbz_meteorites:gravitational_repulsor"
    local FF = "sbz_resources:refined_firmament"
    local DO = "sbz_planets:dwarf_orb"
    local WC = "sbz_resources:warp_crystal"
    core.register_craft({
        output = Mysterious_Orb,
        recipe = {
            { GR, GR, GR },
            { FF, DO, FF },
            { FF, WC, FF },
        },
    })
end

core.register_craftitem("sbz_abyss:abyssal_orb", {
    ui_category = { "consumables", "weird" },
    description = S("Abyssal Orb"),
    inventory_image = "abyssal_orb.png",
    on_use = sbz_api.on_place_precedence(function(itemstack, user, pointed)
        if not user or user.is_fake_player then return itemstack end
        eat(itemstack, user, pointed)
        local name = user:get_player_name()
        sbz_api.allow_players_in_abyss[name] = { state = "free" }
        storage:set_string("_player_abyss_state" .. name, "free")
        local pos = user:get_pos()
        local player = core.get_player_by_name(name)
        if player and sbz_realms.get_realm_id_by_pos(pos) then sbz_realms.exit_realm(pos, player) end
        user:set_pos({ x = 0, y = 1, z = 0 })
    end),
})

core.register_craftitem("sbz_abyss:emitter_fragment", {
    description = S("Emitter Fragment"),
    inventory_image = "emitter_fragment.png",
    stack_max = 100,
})

core.register_craftitem("sbz_abyss:super_jetpack_harness", {
    description = S("Super Jetpack Harness"),
    info_extra = S("Component of the Super Jetpack"),
    inventory_image = "super_jetpack_harness.png",
    stack_max = 1,
})

core.register_craftitem("sbz_abyss:super_jetpack_thruster", {
    description = S("Super Jetpack Thruster"),
    info_extra = S("Component of the Super Jetpack"),
    inventory_image = "super_jetpack_thruster.png",
    stack_max = 1,
})

do -- Movable Emitter recipe scope
    local Movable_Emitter = "sbz_resources:movable_emitter"
    local MP = "sbz_abyss:muonium_paste"
    local PB = "sbz_resources:phlogiston_blob"
    local EF = "sbz_abyss:emitter_fragment"
    core.register_craft({
        output = Movable_Emitter,
        recipe = {
            { PB, EF, PB },
            { EF, MP, EF },
            { PB, EF, PB },
        },
    })
end

do -- Movable Muonium Emitter recipe scope
    local Movable_Muonium_Emitter = "sbz_abyss:movable_muonium_emitter"
    local DC = "sbz_planets:dead_core"
    local MP = "sbz_abyss:muonium_paste"
    local EF = "sbz_abyss:emitter_fragment"
    core.register_craft({
        output = Movable_Muonium_Emitter,
        recipe = {
            { MP, EF, MP },
            { EF, DC, EF },
            { MP, EF, MP },
        },
    })
end

do -- Emittrium Block Bounce recipe scope
    local Emittrium_Block_Bounce = "sbz_resources:emittrium_block_bounce"
    local MP = "sbz_abyss:muonium_paste"
    local RE = "sbz_resources:raw_emittrium"
    core.register_craft({
        output = Emittrium_Block_Bounce,
        recipe = {
            { RE, RE, RE },
            { RE, MP, RE },
            { RE, RE, RE },
        },
    })
end
