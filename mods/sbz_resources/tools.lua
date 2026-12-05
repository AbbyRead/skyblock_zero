local S, PS = core.get_translator(core.get_current_modname())

local drill = sbz_api.drill

core.register_craftitem("sbz_resources:matter_annihilator", {
    description = S("Matter Annihilator"),
    inventory_image = "matter_annihilator.png",

    groups = { core_drop_multi = 1, annihilator_ingredient = 1 },
    tool_capabilities = {
        full_punch_interval = 2.5,
        damage_groups = { matter = 2 },
        max_drop_level = 1,
        groupcaps = {
            matter = { times = drill.times(1, 3), uses = 10, maxlevel = 1 },
        },
    },

    sound = drill.manual_sounds(0.2, 1.5),
})

-- Craft guide icon for the group; without this it shows the alphabetically first member (the dwarf orb)
sbz_ui.registered_group_items.annihilator_ingredient = Matter_Annihilator

do -- Matter Annihilator recipe scope
    local Matter_Annihilator = "sbz_resources:matter_annihilator"
    local Antimatter_Annihilator = "sbz_resources:antimatter_annihilator"
    local AD = "sbz_resources:antimatter_dust"
    local MB = "sbz_resources:matter_blob"
    local CP = "sbz_resources:charged_particle"
    local CCD= "sbz_resources:compressed_core_dust"
    local CD = "sbz_resources:core_dust"
    
    core.register_craft({
		output = Matter_Annihilator.." 8",
		recipe = {
			{Antimatter_Annihilator, Antimatter_Annihilator, Antimatter_Annihilator},
			{Antimatter_Annihilator, CCD,   				 Antimatter_Annihilator},
			{Antimatter_Annihilator, Antimatter_Annihilator, Antimatter_Annihilator},
		}
	})

	core.register_craft({
		output = Matter_Annihilator,
		type = "shapeless",
		recipe =  {Antimatter_Annihilator, CD }
	})
	
	--if we register this last it shows first
    core.register_craft({
        output = Matter_Annihilator,
        recipe = {
            { "", AD, "" },
            { MB, CP, MB },
            { "", MB, "" },
        },
    })
end

core.register_craftitem("sbz_resources:antimatter_annihilator", {
    description = S("Antimatter Annihilator"),
    inventory_image = "antimatter_annihilator.png",

    groups = { core_drop_multi = 1 },
    tool_capabilities = {
        full_punch_interval = 2.5,
        damage_groups = { antimatter = 2 },
        max_drop_level = 1,
        groupcaps = {
            antimatter = { times = drill.times(1, 3), uses = 10, maxlevel = 1 },
        },
    },

    sound = drill.manual_sounds(0.2, 0.7),
})

do -- Antimatter Annihilator recipe scope
    local Antimatter_Annihilator = "sbz_resources:antimatter_annihilator"
    local Matter_Annihilator = "sbz_resources:matter_annihilator"
    local MD = "sbz_resources:matter_dust"
    local AB = "sbz_resources:antimatter_blob"
    local CP = "sbz_resources:charged_particle"
    local CCD= "sbz_resources:compressed_core_dust"
    local CD = "sbz_resources:core_dust"
        
    core.register_craft({
		output = Antimatter_Annihilator.." 8",
		recipe = {
			{Matter_Annihilator, Matter_Annihilator,   Matter_Annihilator},
			{Matter_Annihilator, CCD, Matter_Annihilator},
			{Matter_Annihilator, Matter_Annihilator,   Matter_Annihilator},
		}
	})
	
    core.register_craft({
		output = Antimatter_Annihilator,
		type = "shapeless",
		recipe =  {Matter_Annihilator, CD }
	})
	
	--if we register this last it shows first
    core.register_craft({
        output = Antimatter_Annihilator,
        recipe = {
            { "", MD, "" },
            { AB, CP, AB },
            { "", AB, "" },
        },
    })
end

core.register_craftitem("sbz_resources:robotic_arm", {
    description = S("Robotic Arm"),
    inventory_image = "robotic_arm.png",
    groups = { core_drop_multi = 2 },
    tool_capabilities = {
        full_punch_interval = 0.5,
        damage_groups = { matter = 1, antimatter = 1 },
        max_drop_level = 1,
        groupcaps = {
            matter = { times = drill.times(0.5, 1.5), uses = 60, leveldiff = 2, maxlevel = 2 },
        },
    },

    sound = drill.manual_sounds(0.3, 0.8),
})

do -- Robotic Arm recipe scope
    local Robotic_Arm = "sbz_resources:robotic_arm"
    local MA = "group:annihilator_ingredient"
    local II = "sbz_chem:iron_ingot"
    local RM = "sbz_resources:reinforced_matter"
    local EC = "sbz_resources:emittrium_circuit"
    core.register_craft({
        output = Robotic_Arm,
        recipe = {
            { MA, II, MA },
            { RM, EC, RM },
            { RM, EC, RM },
        },
    })
end

local drill_max_wear = 500
local drill_power_per_1_use = 10

local drill_times = drill.times(0.25, 0.75)

local tool_caps = {
    full_punch_interval = 0.25,
    damage_groups = {
        matter = 3,
        antimatter = 3,
    },
    punch_attack_uses = drill_max_wear,
    max_drop_level = 1,
    groupcaps = {
        matter = {
            times = drill_times,
            maxlevel = 4,
        },
        antimatter = {
            times = drill_times,
            maxlevel = 4,
        },
    },
}

drill.register_drill("sbz_resources:drill", {
    description = S("Electric Drill"),
    inventory_image = "drill.png",
    info_extra = {
        S("Powered by electricity. Wear bar indicates the amount of charge left."),
        PS("@1 use", "@1 uses", drill_max_wear, tostring(drill_max_wear)),
        S('"Place" it on a battery to re-charge it.'),
    },
    groups = { core_drop_multi = 4 },
    tool_capabilities = tool_caps,
    sound = {
        breaks = { name = "mix_small_poof", gain = 1.0, pitch = 1.0 },
        punch_use = { name = "foley_drill_bang_short", gain = 0.5, pitch = 1.0, fade = 8.0 },
        punch_use_air = { name = "foley_drill_motor_burp", gain = 0.4, pitch = 1.0 },
    },
}, { max_wear = drill_max_wear, power_per_use = drill_power_per_1_use })

do -- Drill recipe scope
    local Drill = "sbz_resources:drill"
    local TI = "sbz_chem:titanium_ingot"
    local RA = "sbz_resources:robotic_arm"
    local Ba = "sbz_power:battery"
    local RM = "sbz_resources:reinforced_matter"
    local EC = "sbz_resources:emittrium_circuit"
    core.register_craft({
        output = Drill,
        recipe = {
            { TI, RA, TI },
            { TI, Ba, TI },
            { RM, EC, RM },
        },
    })
end


