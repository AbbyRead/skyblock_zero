local S = core.get_translator("sbz_decor")

local modpath = core.get_modpath("sbz_decor")

core.register_node("sbz_decor:photonlamp", {
    description = S("Photon Lamp"),
    drawtype = "mesh",
    mesh = "photonlamp.obj",
    tiles = { "photonlamp.png" },
    groups = {
        matter = 1,
    },
    light_source = 14,
    selection_box = {
        type = "fixed",
        fixed = { -0.2, -0.2, -0.2, 0.2, 0.2, 0.2 },
    },
    collision_box = {
        type = "fixed",
        fixed = { -0.2, -0.2, -0.2, 0.2, 0.2, 0.2 },
    },
    use_texture_alpha = "clip",
})
do -- Photon Lamp recipe scope
    local Photon_Lamp = "sbz_decor:photonlamp"
    local MP = "sbz_resources:matter_plate"
    local EI = "sbz_resources:emitter_imitator"
    local MB = "sbz_resources:matter_blob"
    core.register_craft({
        output = Photon_Lamp,
        recipe = {
            { MP, EI, MP },
            { EI, MB, EI },
            { MP, EI, MP },
        },
    })
end

core.register_node(
    "sbz_decor:factory_floor",
    unifieddyes.def({
        description = S("Factory Floor"),
        tiles = { "factory_floor.png" },
        groups = { matter = 1, cracky = 3, explody = 3, moss_growable = 1 },
        sounds = {
            footstep = { name = "mix_factory_metal_hit", gain = 0.2, pitch = 1.0, fade = 0.0 },
            dig = { name = "mix_metal_hit", gain = 0.7, pitch = 0.6, fade = 0.0 },
            dug = { name = "mix_thunk_slightly_metallic", gain = 1.0, pitch = 0.6, fade = 0.0 },
            place = { name = "mix_metal_hit", gain = 0.5, pitch = 0.8, fade = 0.0 },
        },
        sunlight_propagates = true,
        walkable = true,
        recycle_into = "sbz_resources:matter_dust 16",
          -- 4 blobs per 2 factory floors (2:1 ratio); 8 dust per blob; 2 blobs = 16 dust
        recycle_type = "crushing"
    })
)

do -- Factory Floor recipe scope
    local Factory_Floor = "sbz_decor:factory_floor"
    local MB = "sbz_resources:matter_blob"
    core.register_craft({
        output = Factory_Floor .. " 2",
        type = "shapeless",
        recipe = { MB, MB, MB, MB }
    })
end

do -- Factory Floor recipe scope
    local Factory_Floor = "sbz_decor:factory_floor"
    local MB = "sbz_resources:matter_blob"
    core.register_craft({
        output = Factory_Floor .. " 2",
        type = "shapeless",
        recipe = { MB, MB, MB, MB }
    })
    sbz_api.register_recycle_recipe(Factory_Floor)
end

sbz_sub_blocks.register("sbz_decor:factory_floor", {
    stair_front = "factory_floor_sf.png",
    stair_side = "factory_floor_ss.png",
    stair_cross = "factory_floor_sc.png",
})

core.register_node(
    "sbz_decor:factory_floor_tiling",
    unifieddyes.def({
        description = S("Factory Floor (Tiled)"),
        tiles = { "factory_floor_tiling.png" },
        groups = { matter = 1, cracky = 3, explody = 3, moss_growable = 1, ud_param2_colorable = 1 },
        sounds = {
            footstep = { name = "mix_factory_metal_hit", gain = 0.2, pitch = 1.0, fade = 0.0 },
            dig = { name = "mix_metal_hit", gain = 0.7, pitch = 0.6, fade = 0.0 },
            dug = { name = "mix_thunk_slightly_metallic", gain = 1.0, pitch = 0.6, fade = 0.0 },
            place = { name = "mix_metal_hit", gain = 0.5, pitch = 0.8, fade = 0.0 },
        },
        sunlight_propagates = true,
        walkable = true,
        recycle_into = "sbz_resources:matter_dust 16",
          -- 2 blobs per factory floor (tiling 1:1 with regular); 8 dust per blob; 2 blobs = 16 dust
        recycle_type = "crushing"
    })
)

sbz_sub_blocks.register("sbz_decor:factory_floor_tiling")

do -- Factory Floor (Tiled) recipe scope
    local Factory_Floor_Tiled = "sbz_decor:factory_floor_tiling"
    local FF = "sbz_decor:factory_floor"
    core.register_craft({
        output = Factory_Floor_Tiled .. " 4",
        type = "shapeless",
        recipe = { FF, FF, FF, FF, },
    })
    sbz_api.register_recycle_recipe(Factory_Floor_Tiled)
end

core.register_node("sbz_decor:factory_ventilator", {
    description = S("Factory Ventilator"),
    tiles = {
        { name = "factory_ventilator.png", animation = { type = "vertical_frames", length = 1 } },
    },
    groups = { matter = 1, cracky = 3, explody = 3, moss_growable = 1 },
    sounds = {
        footstep = { name = "mix_factory_metal_hit", gain = 0.2, pitch = 1.0, fade = 0.0 },
        dig = { name = "mix_metal_hit", gain = 0.7, pitch = 0.6, fade = 0.0 },
        dug = { name = "mix_thunk_slightly_metallic", gain = 1.0, pitch = 0.6, fade = 0.0 },
        place = { name = "mix_metal_hit", gain = 0.5, pitch = 0.8, fade = 0.0 },
    },
    on_construct = function(pos)
        local meta = core.get_meta(pos)

        local handle = core.sound_play({ name = "foley_bathroom_fan_loop", fade = 0.5 }, {
            pos = pos,
            gain = 0.2,
            pitch = 0.8,
            max_hear_distance = 16,
            loop = true,
        })

        meta:set_int("factory_fan_handle", handle)
    end,
    on_destruct = function(pos)
        local meta = core.get_meta(pos)
        local handle = meta:get_int("factory_fan_handle")

        if handle then core.sound_stop(handle) end
    end,

    sunlight_propagates = true,
    walkable = true,
})

do -- Factory Ventilator recipe scope
    local Factory_Ventilator = "sbz_decor:factory_ventilator"
    local FF = "sbz_decor:factory_floor"
    local LP = "sbz_chem:lithium_powder"
    local CP = "sbz_chem:cobalt_powder"
    core.register_craft({
        output = Factory_Ventilator,
        type = "shapeless",
        recipe = { FF, FF, LP, CP },
    })
end

core.register_node(
    "sbz_decor:factory_warning",
    unifieddyes.def({
        description = S("Factory Warning"),
        tiles = { "factory_warning.png" },
        groups = { matter = 1, cracky = 3, explody = 3, moss_growable = 1 },
        sunlight_propagates = true,
        walkable = true,
        sounds = sbz_audio.matter(),
    })
)
sbz_sub_blocks.register("sbz_decor:factory_warning")
core.register_craft({
    output = "sbz_decor:factory_warning 4",
    type = "shapeless",
    recipe = { "sbz_decor:factory_floor", "sbz_decor:factory_floor", "sbz_chem:gold_powder", "sbz_chem:gold_powder" },
})

core.register_node("sbz_decor:mystery_terrarium", {
    description = S("Mystery Terrarium"),
    tiles = {
        { name = "mystery_terrarium.png", animation = { type = "vertical_frames", length = 1 } },
    },
    groups = { matter = 1, cracky = 3, explody = 3 },
    sunlight_propagates = true,
    walkable = true,
    sounds = sbz_audio.matter(),
})

do -- Mystery Terrarium recipe scope
    local Mystery_Terrarium = "sbz_decor:mystery_terrarium"
    local HR = "sbz_bio:habitat_regulator"
    local IP = "sbz_bio:screen_inverter_potion"
    local TP = "sbz_chem:thorium_powder"
    core.register_craft({
        output = Mystery_Terrarium,
        type = "shapeless",
        recipe = { HR, IP, TP },
    })
end

core.register_node(
    "sbz_decor:large_server_rack",
    unifieddyes.def({
        description = S("Large Server Rack"),
        info_extra = S("Just decoration."),
        tiles = {
            { name = "large_server_rack_back.png" },
            { name = "large_server_rack_back.png" },
            { name = "large_server_rack.png", animation = { type = "vertical_frames", length = 3 } },
            { name = "large_server_rack_back.png" },
            { name = "large_server_rack_back.png" },
            { name = "large_server_rack_back.png" },
        },
        paramtype2 = "colorfacedir",
        groups = { matter = 1, cracky = 3, explody = 3 },
        light_source = 10,
        sunlight_propagates = true,
        sounds = sbz_audio.matter(),
    })
)

do -- Large Server Rack recipe scope
    local Large_Server_Rack = "sbz_decor:large_server_rack"
    local MB = "sbz_resources:matter_blob"
    local Lu = "sbz_resources:luanium"
    core.register_craft({
        output = Large_Server_Rack,
        type = "shapeless",
        recipe = { MB, Lu },
    })
end

local MP = core.get_modpath("sbz_decor")
dofile(MP .. "/signs.lua")
dofile(MP .. "/cnc.lua")
-- Ladder placement/extension functionality inspired by Minetest Game's ladders.

local LADDER_AUTOPLACE_LIMIT = 16
local LADDER_UP = vector.new(0, 1, 0)

---@param ladder_name string
---@return LadderPlaceCallback
local function get_ladder_on_place(ladder_name)
    ---@type LadderPlaceCallback
    local function on_place(stack, placer, pointed, recursed)
        recursed = recursed or 0
        if recursed > LADDER_AUTOPLACE_LIMIT then return end

        if pointed.type ~= "node" then
            return core.item_place_node(stack, placer, pointed)
        end

        local target = pointed.under
        local node = core.get_node(target)

        if node.name ~= ladder_name then
            return core.item_place_node(stack, placer, pointed)
        end

        pointed.under = vector.add(target, LADDER_UP)
        pointed.above = vector.add(pointed.above, LADDER_UP)

        if core.get_node(pointed.under).name == ladder_name then
            local next_on_place =
                core.registered_nodes[ladder_name].on_place --[[@as LadderPlaceCallback]]

            return next_on_place(stack, placer, pointed, recursed + 1)
        end

        return core.item_place_node(stack, placer, pointed, node.param2)
    end

    return sbz_api.on_place_precedence(on_place)
end

core.register_node(
    "sbz_decor:ladder",
    unifieddyes.def({
        description = S("Matter Ladder"),
        sounds = sbz_audio.matter(),
        drawtype = "nodebox",
        node_box = { -- nodebox inspired by that one 3d ladders mod, but i made this myself with nodebox editor
            type = "fixed",
            -- stylua: ignore
            fixed = {
                { -0.5,   -0.5,    0.375, -0.375,  0.5,    0.5 }, -- NodeBox1
                {  0.375, -0.5,    0.375,  0.5,    0.5,    0.5 }, -- NodeBox3
                { -0.375,  0.3125, 0.375,  0.375,  0.4375, 0.5 }, -- NodeBox5
                { -0.375,  0.0625, 0.375,  0.375,  0.1875, 0.5 }, -- NodeBox8
                { -0.375, -0.1875, 0.375,  0.375, -0.0625, 0.5 }, -- NodeBox9
                { -0.375, -0.4375, 0.375,  0.375, -0.3125, 0.5 }, -- NodeBox10
            },
        },
        selection_box = {
            type = "fixed",
            -- stylua: ignore
            fixed = {
                -8 / 16,
                -8 / 16,
                 3 / 16,
                 8 / 16,
                 8 / 16,
                 8 / 16,
            },
        },
        tiles = { "matter_blob.png" },
        inventory_image = "ladder.png",
        groups = {
            matter = 3,
            explody = 3,
        },
        paramtype = "light",
        paramtype2 = "facedir",
        sunlight_propagates = true,
        on_place = get_ladder_on_place("sbz_decor:ladder"),
        node_placement_prediction = "",
        climbable = true,
        recycle_into = "sbz_resources:matter_dust 4",
        -- 7 blobs per 14 ladders; 8 dust per 1 blob; 8 * 7 / 14 = 4.
        recycle_type = "crushing",
    })
)

do -- Matter Ladder recipe scope
    local Matter_Ladder = "sbz_decor:ladder"
    local MB = "sbz_resources:matter_blob"
    core.register_craft({
        output = Matter_Ladder .. " 14",
        recipe = {
            { MB, "", MB },
            { MB, MB, MB },
            { MB, "", MB },
        },
    })
    sbz_api.register_recycle_recipe(Matter_Ladder)
end

core.register_node(
    "sbz_decor:antimatter_ladder",
    unifieddyes.def({
        description = S("Antimatter Ladder"),
        sounds = sbz_audio.antimatter(),
        drawtype = "nodebox",
        node_box = { -- nodebox inspired by that one 3d ladders mod, but i made this myself with nodebox editor
            type = "fixed",
            -- stylua: ignore
            fixed = {
                { -0.5,   -0.5,    0.375, -0.375,  0.5,    0.5 }, -- NodeBox1
                {  0.375, -0.5,    0.375,  0.5,    0.5,    0.5 }, -- NodeBox3
                { -0.375,  0.3125, 0.375,  0.375,  0.4375, 0.5 }, -- NodeBox5
                { -0.375,  0.0625, 0.375,  0.375,  0.1875, 0.5 }, -- NodeBox8
                { -0.375, -0.1875, 0.375,  0.375, -0.0625, 0.5 }, -- NodeBox9
                { -0.375, -0.4375, 0.375,  0.375, -0.3125, 0.5 }, -- NodeBox10
            },
        },
        selection_box = {
            type = "fixed",
            fixed = {
                -8 / 16,
                -8 / 16,
                3 / 16,
                8 / 16,
                8 / 16,
                8 / 16,
            },
        },
        tiles = { "antimatter_blob.png" },
        inventory_image = "antimatter_ladder.png",
        groups = {
            matter = 3,
            explody = 3,
        },
        light_source = 3,
        paramtype = "light",
        paramtype2 = "colorfacedir", --"facedir",
        sunlight_propagates = true,
        on_place = get_ladder_on_place("sbz_decor:antimatter_ladder"),
        node_placement_prediction = "",
        climbable = true,
        recycle_into = "sbz_resources:antimatter_dust 4",
        -- 7 blobs per 14 ladders; 8 dust per 1 blob; 8 * 7 / 14 = 4.
        recycle_type = "crushing",
    })
)

core.register_alias("sbz_decor:anitmatter_ladder", "sbz_decor:antimatter_ladder")

do -- Antimatter Ladder recipe scope
    local Antimatter_Ladder = "sbz_decor:antimatter_ladder"
    local amount = 14
    local AB = "sbz_resources:antimatter_blob"
    core.register_craft({
        output = Antimatter_Ladder .. " 14",
        recipe = {
            { AB, "", AB },
            { AB, AB, AB },
            { AB, "", AB },
        },
    })
    sbz_api.register_recycle_recipe(Antimatter_Ladder)
end
