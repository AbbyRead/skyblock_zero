local S = core.get_translator("sbz_bio")

core.register_craftitem("sbz_bio:screen_inverter_potion", {
    description = S("Potion of Inverting"),
    sound = {
        eat = { name = "gen_water_drink" },
    },
    on_use = function(stack, user, pointed)
        if not user or user.is_fake_player then return stack end

        core.sound_play("gen_water_drink", {
            object = user,
            gain = math.random(40, 60) / 100, -- range: 0.4 - 0.6
            pitch = math.random(95, 100) / 100, -- range: 0.9 - 1.0
        })

        -- Exponential saturation nyehehehe
        player_monoids.saturation:add_change(user, -1.1)

        stack:take_item()
        return stack
    end,
    info_extra = {
        S("Doesn't actually invert the entire game; it just changes saturation."),
        S("Drink twice to negate the effects. Effects reset after re-join."),
        S("Epilepsy Warning: Don't spam click, don't drink too often without rejoining."),
        S("You may need to have post processing enabled for this to work."),
    },
    groups = { ui_bio = 1 },
    inventory_image = "screen_inverter_potion.png",
})

do -- Screen Inverter Potion recipe scope
    local Screen_Inverter_Potion = "sbz_bio:screen_inverter_potion"
    local CP = "unifieddyes:colorium_powder"
    local EG = "sbz_resources:emittrium_glass"
    core.register_craft({
        output = Screen_Inverter_Potion,
        recipe = {
            { CP },
            { EG },
        },
    })
end
