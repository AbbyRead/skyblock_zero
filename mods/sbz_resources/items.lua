local S = core.get_translator("sbz_resources")

core.register_craftitem("sbz_resources:rock", {
    description = S("Rock"),
    inventory_image = "rock.png",
    stack_max = 128,
})

do -- Rock recipe scope
    local Rock = "sbz_resources:rock"
    local MB = "sbz_resources:matter_blob"
    sbz_api.recipe.register_craft({
        type = "compressing",
        output = "sbz_resources:rock",
        items = { "sbz_resources:matter_blob 4" },
    })
end

core.register_alias("sbz_resources:pebble", "sbz_resources:rock")

core.register_craftitem("sbz_resources:pebbles", {
    description = S("Pebbles"),
    inventory_image = "pebbles.png",
    stack_max = 256,
})

-- Compress 2 sets of pebbles into a rock
sbz_api.recipe.register_craft({
    type = "compressing",
    output = "sbz_resources:rock",
    items = { "sbz_resources:pebbles 2" },
})

-- Rock to pebbles conversion
sbz_api.recipe.register_craft({
    output = "sbz_resources:pebbles 2",
    type = "crushing",
    items = { "sbz_resources:rock" },
})

core.register_craftitem("sbz_resources:matter_plate", {
    description = S("Matter Plate"),
    inventory_image = "matter_plate.png",
    stack_max = 256,
    recycle_into = "sbz_resources:matter_dust 2", -- 8 dust / 4 plates
    recycle_type = "crushing",
})

do -- Matter Plate recipe scope
    local Matter_Plate = "sbz_resources:matter_plate"
    local MB = "sbz_resources:matter_blob"
    core.register_craft({
        output = Matter_Plate .. " 16",
        recipe = {
            { MB, MB },
            { MB, MB }
        },
    })
    sbz_api.register_recycle_recipe(Matter_Plate)
end

core.register_craftitem("sbz_resources:antimatter_plate", {
    description = S("Antimatter Plate"),
    inventory_image = "antimatter_plate.png",
    stack_max = 256,
    recycle_into = "sbz_resources:antimatter_dust 2", -- 8 dust / 4 plates
    recycle_type = "crushing",
})

do -- Antimatter Plate recipe scope
    local Antimatter_Plate = "sbz_resources:antimatter_plate"
    local AB = "sbz_resources:antimatter_blob"
    core.register_craft({
        type = "shapeless",
        output = Antimatter_Plate .. " 4",
        recipe = { AB },
    })
    sbz_api.register_recycle_recipe(Antimatter_Plate)
end

core.register_craftitem("sbz_resources:conversion_chamber", {
    description = S("Conversion chamber (!! DEPRECATED !! Throw it away!)"),
    inventory_image = "conversion_chamber.png",
    stack_max = 1,
    groups = { not_in_creative_inventory = 1 },
})

-- Angel's Wing
core.register_tool("sbz_resources:angels_wing", {
    description = S("Angel's Wing"),
    inventory_image = "angels_wing.png",
    stack_max = 1,
    tool_capabilities = {}, -- No specific tool capabilities, as it's not meant for digging

    sound = {
        breaks = { name = "mix_sad_crackly_poof", gain = 1.0, pitch = 1.0, fade = 0.0 },
        punch_use = { name = "gen_sine_wing_flap", gain = 1.0, pitch = 1.0, fade = 0.0 },
        punch_use_air = { name = "gen_sine_wing_flap", gain = 1.0, pitch = 1.0, fade = 0.0 },
    },

    on_use = function(itemstack, user, pointed_thing)
        -- Check if user is valid
        if not user then return itemstack end

        -- Get the player's current velocity
        local player_velocity = user:get_velocity()

        --skip if on the no fly list
        if sbz_api.no_fly_list[user:get_player_name()] then
            if sbz_api.no_fly_list[user:get_player_name()] == true then
                return
            end
        end
        -- Apply a small upward velocity

        local new_velocity = { x = player_velocity.x, y = 10, z = player_velocity.z }
        user:add_velocity(new_velocity)

        -- Decrease item durability
        local wear = itemstack:get_wear()
        wear = wear + (65535 / 100) -- 65535 is the max wear value in Minetest. 100 uses means wear increases by 655.35 per use.

        if wear >= 65535 then
            core.sound_play({ name = "mix_sad_crackly_poof" }, { pos = user.pos })
            itemstack:clear() -- Remove the item if it's worn out
            unlock_achievement(user:get_player_name(), "qid_secret_fragile")
        else
            itemstack:set_wear(wear) -- Update the wear value
        end

        return itemstack
    end,
})

do -- Angels Wing recipe scope
    local Angels_Wing = "sbz_resources:angels_wing"
    local St = "sbz_resources:stone"
    local EC = "sbz_resources:emittrium_circuit"
    core.register_craft({
        output = Angels_Wing,
        recipe = {
            { St, St, St },
            { St, EC, St },
            { St, St, St },
        },
    })
end

sbz_api.recipe.register_craft_type({
    type = "phlogiston_fusing",
    description = S("Phlogiston Fusing"),
    icon = "phlogiston_fuser_off.png",
    single = 1,
})

core.register_craftitem("sbz_resources:phlogiston", {
    description = S("Phlogiston"),
    inventory_image = "phlogiston.png",
})

sbz_api.recipe.register_craft({
    output = "sbz_resources:phlogiston",
    type = "phlogiston_fusing",
    items = { "" },
})

core.register_node("sbz_resources:phlogiston_blob", {
    description = S("Phlogiston Blob"),
    tiles = { "phlogiston_blob.png" },
    groups = { matter = 1, charged = 1 },
    light_source = 14,
    recycle_into = "sbz_resources:phlogiston 8", -- for cnc to reference only maybe?
})

do -- Phlogiston Blob recipe scope
    local Phlogiston_Blob = "sbz_resources:phlogiston_blob"
    local Ph = "sbz_resources:phlogiston"
    core.register_craft({
        output = Phlogiston_Blob,
        type = "shapeless",
        --stylua: ignore
        recipe = {
            Ph, Ph, Ph, Ph,
            Ph, Ph, Ph, Ph,
        },
    })
    sbz_sub_blocks.register(Phlogiston_Blob)
end

core.register_craftitem("sbz_resources:heating_element", {
    description = S("Heating Element"),
    inventory_image = "heating_element.png",
})

do -- Heating Element recipe scope
    local Heating_Element = "sbz_resources:heating_element"
    local CI = "sbz_chem:copper_ingot"
    local II = "sbz_chem:invar_ingot"
    local EC = "sbz_resources:emittrium_circuit"
    core.register_craft({
        output = Heating_Element,
        recipe = {
            { CI, CI, CI },
            { II, II, II },
            { EC, EC, EC },
        },
    })
end

core.register_craftitem("sbz_resources:cooling_coils", {
    description = S("Cooling Coils"),
    inventory_image = "cooling_coils.png",
})

do -- Cooling Coils recipe scope
    local Cooling_Coils = "sbz_resources:cooling_coils"
    local CI = "sbz_chem:copper_ingot"
    local TA = "sbz_chem:titanium_alloy_ingot"
    local EC = "sbz_resources:emittrium_circuit"
    core.register_craft({
        output = Cooling_Coils,
        recipe = {
            { CI, CI, CI },
            { TA, TA, TA },
            { EC, EC, EC },
        },
    })
end

core.register_craftitem("sbz_resources:sensor_casing_plate", {
    description = S("Sensor Casing Plate"),
    inventory_image = "sensor_casing_plate.png",
})

local PITCH_SPREAD = 0.2

local function kazoo_use(itemstack, user, gain, base_pitch)
    core.sound_play(
        { name = "kazoo", gain = gain, pitch = base_pitch - PITCH_SPREAD + math.random() * (PITCH_SPREAD * 2) },
        { pos = user:get_pos(), max_hear_distance = 16 }
    )
    if not core.is_creative_enabled(user) then
        itemstack:add_wear_by_uses(50)
    end
    return itemstack
end

core.register_tool("sbz_resources:kazoo", {
    description = S("Kazoo"),
    inventory_image = "kazoo.png",
    on_use = function(itemstack, user, pointed_thing)
        return kazoo_use(itemstack, user, 0.8, 1.1)
    end,
    on_place = function(itemstack, user, pointed_thing)
return kazoo_use(itemstack, user, 0.5, 0.7)
    end,
    on_secondary_use = function(itemstack, user, pointed_thing)
        return kazoo_use(itemstack, user, 0.5, 0.7)
    end,
})

do -- Kazoo recipe scope
    local Kazoo = "sbz_resources:kazoo"
    local PB = "sbz_resources:phlogiston_blob"
    local Pa = "sbz_bio:paper"
    local SD = "sbz_resources:strange_dust"
    core.register_craft({
        output = Kazoo,
        recipe = {
            { PB, Pa, SD },
        },
    })
end

core.register_craftitem("sbz_resources:crushed_dwarf_orb", {
    description = S("Crushed Dwarf Orb"),
    inventory_image = "dwarf_orb_crushed.png",
})

do -- Crushed Dwarf Orb recipe scope
    local Crushed_Dwarf_Orb = "sbz_resources:crushed_dwarf_orb"
    local DO = "sbz_planets:dwarf_orb"
	sbz_api.recipe.register_craft({
		output = Crushed_Dwarf_Orb,
		type = "crushing",
		items = { DO },
	})
end

core.register_craftitem("sbz_resources:reinforcement_paste", {
    description = S("Reinforcement Paste"),
    inventory_image = "reinf_paste.png",
    on_place = function (itemstack, player, pointed_thing)
		if pointed_thing.type ~= "node" then
			return itemstack
		end
		local pos = pointed_thing.under
		local node = minetest.get_node(pos)

		if node.name == "sbz_power:power_pipe" then
			core.set_node(pos, {name = "sbz_power:reinf_power_pipe"})
			itemstack:take_item(1)
		elseif node.name == "sbz_power:airtight_power_cable" then
			core.set_node(pos, {name = "sbz_power:reinf_airtight_power_cable"})
			itemstack:take_item(1)
		elseif node.name == "sbz_resources:emittrium_glass" then
			core.set_node(pos, {name = "sbz_resources:reinf_emittrium_glass"})
			itemstack:take_item(1)
		end
		return itemstack
	end
})

do -- Reinforcement Paste recipe scope
    local Reinforcement_Paste = "sbz_resources:reinforcement_paste"
    local CDO = "sbz_resources:crushed_dwarf_orb"
    local SD = "sbz_resources:strange_dust"
    
    core.register_craft({
        output = Reinforcement_Paste,
        type = "shapeless",
        recipe = { CDO, SD },
    })
end



