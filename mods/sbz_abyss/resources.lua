local S = core.get_translator("sbz_abyss")

local storage = core.get_mod_storage()
local eat = core.item_eat(0)

core.register_craftitem("sbz_abyss:muonium", {
    description = S("Muonium"),
    inventory_image = "muonium.png",
    stack_max = 256,
})

core.register_craftitem("sbz_abyss:muonium_glue", {
    description = S("Muonium Glue (DO NOT EAT IT)"),
    inventory_image = "muonium_glue.png",
    stack_max = 256,
    on_use = sbz_api.on_place_precedence(function(itemstack, user, pointed)
        eat(itemstack, user, pointed)
        playereffects.apply_effect_type("glued", 60, user)
    end),
})

do -- Muonium Glue recipe scope
    local MG = "sbz_abyss:muonium_glue"
    local MU = "sbz_abyss:muonium"
    local EM = "sbz_resources:raw_emittrium"
    local CD = "sbz_resources:core_dust"
    core.register_craft({
        type = "shapeless",
        output = MG,
        recipe = {
            MU,
            CD,
            EM,
        },
    })
end

playereffects.register_effect_type(
    "glued",
    "Glued",
    "muonium_glue.png",
    { "clearable", "negative", "chat" },
    function(player)
        unlock_achievement(player:get_player_name(), "qid_glued")
        player_monoids.speed:add_change(player, 0.1, "sbz_abyss:glued")
    end,
    function(fx, player)
        player_monoids.speed:del_change(player, "sbz_abyss:glued")
    end,
    false,
    true,
    2
)

core.register_craftitem("sbz_abyss:mysterious_orb", {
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
    local GR = "sbz_meteorites:gravitational_repulsor"
    local FF = "sbz_resources:refined_firmament"
    local DO = "sbz_planets:dwarf_orb"
    local WC = "sbz_resources:warp_crystal"
    local MO = "sbz_abyss:mysterious_orb"
    core.register_craft({
        output = MO,
        recipe = {
            { GR, GR, GR },
            { FF, DO, FF },
            { FF, WC, FF },
        },
    })
end

core.register_craftitem("sbz_abyss:abyssal_orb", {
    description = S("Abyssal Orb"),
    inventory_image = "abyssal_orb.png",
    on_use = sbz_api.on_place_precedence(function(itemstack, user, pointed)
        if not user or user.is_fake_player then return itemstack end
        eat(itemstack, user, pointed)
        local name = user:get_player_name()
        sbz_api.allow_players_in_abyss[name] = { state = "free" }
        storage:set_string("_player_abyss_state" .. name, "free")
        local pos = user:get_pos()
        if sbz_realms.get_realm_id_by_pos(pos) then sbz_realms.exit_realm(pos, user) end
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
    local Mg = "sbz_abyss:muonium_glue"
    local Ph = "sbz_resources:phlogiston_blob"
    local Ef = "sbz_abyss:emitter_fragment"
    local ME = "sbz_resources:movable_emitter"
    core.register_craft({
        output = ME,
        recipe = {
            { Ph, Ef, Ph },
            { Ef, Mg, Ef },
            { Ph, Ef, Ph },
        },
    })
end

do -- Movable Muonium Emitter recipe scope
    local Mg = "sbz_planets:dead_core"
    local Ph = "sbz_abyss:muonium_glue"
    local Ef = "sbz_abyss:emitter_fragment"
    local ME = "sbz_abyss:movable_muonium_emitter"
    core.register_craft({
        output = ME,
        recipe = {
            { Ph, Ef, Ph },
            { Ef, Mg, Ef },
            { Ph, Ef, Ph },
        },
    })
end

do -- Emittrium Block Bounce recipe scope
    local Mg = "sbz_abyss:muonium_glue"
    local Em = "sbz_resources:raw_emittrium"
    local Eb = "sbz_resources:emittrium_block_bounce"
    core.register_craft({
        output = Eb,
        recipe = {
            { Em, Em, Em },
            { Em, Mg, Em },
            { Em, Em, Em },
        },
    })
end
