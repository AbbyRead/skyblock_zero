local S = core.get_translator("sbz_abyss")

core.register_node(
    "sbz_abyss:border",
    unifieddyes.def({
        description = S("Border"),
        sounds = sbz_audio.matter(),
        tiles = {
            "blank.png",
        },
        drawtype = "normal",
        paramtype = "light",
        diggable = false,
        groups = { unbreakable = 1, creative = 1, hidden_from_encyclopedia = 1, not_in_creative_inventory = 1 },
        sunlight_propagates = true,
        use_texture_alpha = "clip",
        drop = "",
        light_source = 0,
        info_extra = S("An unbreakable node to keep the player in an area."),
    })
)
mesecon.register_mvps_stopper("sbz_abyss:border")

core.register_node(
    "sbz_abyss:entry_point",
    unifieddyes.def({
        description = S("Room Container Entry Point but calls the exit function"),
        info_extra = S(
            "This block decides where you spawn in a room.\nRight-click to exit a room.\nIf you have multiple of these in a room, one of them will be chosen."
        ), -- block not node hehe, im a little rebel :3
        paramtype = "light",
        light_source = 14,
        diggable = false,
        groups = { unbreakable = 1, creative = 1, hidden_from_encyclopedia = 1 },
        drop = "",
        paramtype2 = "color",
        tiles = { "room_container_entry_point.png" },
        sounds = {
            footstep = { name = "gen_doot_small", gain = 0.1, pitch = 0.2, fade = 0.0 },
            dig = { name = "gen_muffled_boop_short", gain = 1.0, pitch = 1.0, fade = 0.0 },
            dug = { name = "mix_crunch_zap_short", gain = 1.0, pitch = 1.0, fade = 0.0 },
            place = { name = "gen_boop", gain = 0.5, pitch = 0.5, fade = 0.0 },
        },
        on_rightclick = function(pos, _, clicker)
            sbz_realms.exit_realm(pos, clicker)
        end,
    })
)

core.register_node(
    "sbz_abyss:factory_floor_tiling",
    unifieddyes.def({
        description = S("Factory Floor (Tiled) unbreakable"),
        tiles = { "factory_floor_tiling.png" },
        diggable = false,
        groups = { unbreakable = 1, creative = 1, hidden_from_encyclopedia = 1, not_in_creative_inventory = 1 },
        light_source = 14,
        sunlight_propagates = true,
        walkable = true,
    })
)
sbz_sub_blocks.register("sbz_abyss:factory_floor_tiling")

mesecon.register_mvps_stopper("sbz_abyss:factory_floor_tiling")

core.register_node(
    "sbz_abyss:muonium_blob",
    unifieddyes.def({
        ui_category = { "nodes", "weird" },
        description = S("Muonium Blob"),
        tiles = { "muonium_blob.png" },
        groups = { matter = 1, cracky = 3, explody = 3, moss_growable = 1 },
        walkable = true,
        sounds = sbz_audio.matter(),
        on_punch = function(pos, node, puncher)
            core.sound_play("step", { pos = pos, gain = 1.0 })
        end,
    })
)

core.register_abm({
    label = "Muonium Blob Decay",
    nodenames = { "sbz_abyss:muonium_blob" },
    interval = 1,
    chance = 4,
    action = function(pos, node, active_object_count, active_object_count_wider)
        core.after(1, function()
            -- add delay so you get one second to would with the block
            local node = core.get_node(pos)
            if node and node.name == "sbz_abyss:muonium_blob" then core.set_node(pos, { name = "air" }) end
        end)
    end,
})

core.register_node(
    "sbz_abyss:unstable_muonium_floor",
    unifieddyes.def({
        ui_category = { "nodes", "weird" },
        description = S("Unstable Muonium Floor"),
        tiles = { "unstable_muonium_floor.png" },
        groups = { matter = 1, cracky = 3, explody = 3, moss_growable = 1 },
        walkable = true,
        sounds = sbz_audio.matter(),
        on_step = function(player, standing, node_on, last_stand_on)
            core.after(0.5, function(standing)
                local node = core.get_node(standing)
                if node and node.name == "sbz_abyss:unstable_muonium_floor" then
                    core.set_node(standing, { name = "sbz_abyss:unstable_muonium_floor_vin" })
                end
            end, standing)
        end,
    })
)

core.register_node(
    "sbz_abyss:unstable_muonium_floor_vin",
    unifieddyes.def({
        description = S("Unstable Muonium Floor"),
        tiles = { { name = "blank.png" } },
        drawtype = "airlike",
        sunlight_propagates = true,
        diggable = false,
        walkable = false,
        buildable_to = true,
        pointable = false,
        is_ground_content = true,
        air = true,
        groups = { transparent = 1, airlike = 1, not_in_creative_inventory = 1 },
        sounds = sbz_audio.matter(),
    })
)

core.register_abm({
    label = "Muonium Floor",
    nodenames = { "sbz_abyss:unstable_muonium_floor_vin" },
    interval = 1,
    chance = 1,
    action = function(pos, node, active_object_count, active_object_count_wider)
        core.after(3, function(pos)
            local node = core.get_node(pos)
            if node and node.name == "sbz_abyss:unstable_muonium_floor_vin" then
                core.set_node(pos, { name = "sbz_abyss:unstable_muonium_floor" })
            end
        end, pos)
    end,
})

do -- Muonium Blob recipe scope
    local Simple_Charged_Field = "sbz_abyss:muonium_blob"
    local MU = "sbz_abyss:muonium"
    core.register_craft({
        output = Simple_Charged_Field,
        recipe = {
            { MU, MU, MU },
            { MU, MU, MU },
            { MU, MU, MU },
        },
    })
end

core.register_node(
    "sbz_abyss:antigravity_projector",
    unifieddyes.def({
        ui_category = { "machines", "weird" },
        description = S("Antigravity Projector"),
        tiles = { "antigravity_projector.png" },
        groups = { matter = 1, cracky = 3, explody = 3, moss_growable = 1 },
        walkable = true,
        sounds = sbz_audio.matter(),
    })
)

sbz_realms.register_aoe("sbz_abyss:antigravity_projector", function(player, nodename, nodes)
    local p = player:get_pos()
    local d = 1000000000
    local dis = 20
    local power = 0
    local np = nodes[1]
    if type(np) == "table" then d = vector.distance(np, p) end
    power = (dis - d)
    if d >= dis or core.get_node(np).name ~= nodename or (dis - d) < 1 then
        player_monoids["gravity"]:del_change(player, "sbz_abyss:antigravity_projector")
    else
        local e = 1 / power
        player_monoids["gravity"]:add_change(player, e, "sbz_abyss:antigravity_projector")
    end
end)

core.register_node(
    "sbz_abyss:deep_stone",
    unifieddyes.def({
        ui_category = "nodes",
        description = S("Deep Stone"),
        tiles = { "deep_stone.png" },
        groups = { matter = 1, moss_growable = 1, charged = 1, level = 2 },
        damage_per_second = 5,
        walkable = true,
        sounds = sbz_audio.matter(),
        after_dig_node = function(pos, oldnode, oldmetadata, digger)
            if math.random(1, 20) == 1 then
                local player_name = digger:get_player_name()
                local inv = digger:get_inventory()
                local drop = ItemStack("sbz_abyss:emitter_fragment")

                if inv:room_for_item("main", drop) then
                    inv:add_item("main", drop)
                else
                    core.add_item(digger:get_pos(), drop)
                end
            end
        end,
    })
)

core.register_node("sbz_abyss:abyssal_orb_ore", {
    ui_category = { "nodes", "weird" },
    description = S("Abyssal Orb Ore"),
    sounds = sbz_audio.matter(),
    groups = { matter = 1, antimatter = 1, ore = 1, level = 2 },
    drop = "sbz_abyss:abyssal_orb",
    tiles = { "deep_stone.png^abyssal_orb.png" },
})
