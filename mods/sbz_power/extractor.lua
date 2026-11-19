local S = core.get_translator("sbz_power")

-- Extractor API
function sbz_api.register_extractor(name, def, interval, size)
    local frame_overlay = ""
    if def.color then frame_overlay = "^(block_frame_white.png^[multiply:" .. def.color .. ")" end
    local base_tile = "extractor.png^" .. (def.texture or "blank.png") .. frame_overlay

    sbz_api.register_machine(name, {
        description = def.description,
        tiles = { base_tile },
        groups = { matter = 1, pipe_connects = 1, not_in_encyclopedia = def.not_in_encyclopedia },
        sunlight_propagates = true,
        walkable = true,
        use_texture_alpha = "clip",
        sounds = sbz_audio.machine(),
        drawtype = "glasslike_framed_optional",
        on_rightclick = function(pos, node, player, pointed_thing)
            local player_name = player:get_player_name()
            local slot_offset = 3.5
            if def.size == 3 or def.size == 6 or def.size == 9 then slot_offset = 2.5 end
            core.show_formspec(
                player_name,
                name .. "_formspec",
                "formspec_version[7]"
                    .. "size[8.2,9]"
                    .. "style_type[list;spacing=.2;size=.8]"
                    .. "label["
                    .. slot_offset
                    .. ",1;Output]"
                    .. "list[nodemeta:"
                    .. pos.x
                    .. ","
                    .. pos.y
                    .. ","
                    .. pos.z
                    .. ";main;"
                    .. slot_offset
                    .. ",1.2;3,"
                    .. tostring(def.size or 1)
                    .. ";]"
                    .. "label[0.2,4.8;Inventory]"
                    .. "list[current_player;main;0.2,5;8,4;]"
                    .. "listring[]"
            )

            core.sound_play("machine_open", {
                to_player = player_name,
                gain = 1.0,
                pos = pos,
            })
        end,
        on_construct = function(pos)
            local meta = core.get_meta(pos)
            local inv = meta:get_inventory()
            inv:set_size("main", def.size or 1)
        end,
        action = function(pos, node, meta)
            local inv = meta:get_inventory()
            local itemstack

            if math.random(25) == 1 then
                -- 1/25 chance to create `def.secondary_count`
                itemstack = ItemStack(def.secondary or "")
                itemstack:set_count(def.secondary_count or 1)
            else
                -- 24/25 chance to create `def.creates`
                itemstack = ItemStack(def.creates or "")
                itemstack:set_count(def.count or 0)
            end

            if inv:room_for_item("main", itemstack) then
                inv:add_item("main", itemstack)

                core.add_particlespawner({
                    amount = 5,
                    time = 1,
                    minpos = { x = pos.x - 0.5, y = pos.y - 0.5, z = pos.z - 0.5 },
                    maxpos = { x = pos.x + 0.5, y = pos.y + 0.5, z = pos.z + 0.5 },
                    minvel = { x = -2, y = -2, z = -2 },
                    maxvel = { x = 2, y = 2, z = 2 },
                    minacc = { x = 0, y = 0, z = 0 },
                    maxacc = { x = 0, y = 0, z = 0 },
                    minexptime = 5,
                    maxexptime = 10,
                    minsize = 0.5,
                    maxsize = 1.0,
                    collisiondetection = false,
                    vertical = false,
                    texture = def.particle or "blank.png",
                    glow = 10,
                })
            end
        end,
        power_needed = def.power or 10,
        action_interval = def.interval or 10,
        output_inv = "main",
    })
end

-- Simple Extractor Node
sbz_api.register_extractor("sbz_power:simple_matter_extractor", {
    description = S("Simple Matter Extractor"),
    color = "#854544",
    texture = "matter_dust.png",
    creates = "sbz_resources:matter_dust",
    count = 1,
    power = 3,
    interval = 5,
})

do -- Simple Matter Extractor recipe scope
    local Simple_Matter_Extractor = "sbz_power:simple_matter_extractor"
    local CD = "sbz_resources:core_dust"
    local MB = "sbz_resources:matter_blob"
    local MA = "group:annihilator_ingredient"
    core.register_craft({
        output = Simple_Matter_Extractor,
        recipe = {
            { CD, MB, CD },
            { MB, MA, MB },
            { CD, MB, CD },
        },
    })
end

-- Advanced Extractor Node
sbz_api.register_extractor("sbz_power:advanced_matter_extractor", {
    description = S("Advanced Matter Extractor"),
    color = "#70A535",
    texture = "matter_dust.png",
    creates = "sbz_resources:matter_dust",
    count = 3,
    secondary = "sbz_resources:core_dust",
    secondary_count = 1,
    size = 3,
    power = 5,
    interval = 5,
})

do -- Advanced Matter Extractor recipe scope
    local Advanced_Matter_Extractor = "sbz_power:advanced_matter_extractor"
    local MA = "group:annihilator_ingredient"
    local MB = "sbz_resources:matter_blob"
    local SM = "sbz_power:simple_matter_extractor"
    core.register_craft({
        output = Advanced_Matter_Extractor,
        recipe = {
            { MA, MB, MA },
            { MB, SM, MB },
            { MA, MB, MA },
        },
    })
end
