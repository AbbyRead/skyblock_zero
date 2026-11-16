local S = core.get_translator("sbz_abyss")
local PF = core.get_modpath("sbz_abyss") .. "/prefabs/"

--Don't delete a container using on_player_exit it causes issues

--Loot pool set up
sbz_realms.loot_tables["main"] = {
    {
        name = "sbz_resources:raw_emittrium",
        how_many = { floor = 0, ceil = 3, shift = -1.1, scale = 1 / 2, { min = 0, max = 3 }, { min = 0, max = 3 } },
        how_much = { floor = 1, ceil = 24, { min = 1, max = 12 }, { min = 1, max = 12 } },
    },
    {
        name = "sbz_resources:phlogiston",
        how_many = { floor = 0, ceil = 3, shift = -2.1, scale = 1 / 2, { min = 0, max = 3 }, { min = 0, max = 3 } },
        how_much = { floor = 1, ceil = 6, shift = -5.1, { min = 1, max = 6 }, { min = 1, max = 3 } },
    },
}

-- Super Jetpack parts are realm-specific loot: they appear in loot containers
-- inside realms (mines, parkour), but not in the loot containers that form
-- around obelisks, which use the "main" pool.  how_many rolls 0-9 and subtracts
-- 9, negative rolls drop nothing; only a roll of 9 drops a part (~10% chance).
-- ceil = 0 caps the drop at exactly one part, and keep_at_most_one_part in
-- actions.lua strips any that would end up in a container, so at most one part
-- exists per container. This is a terrible hack, but I cant get loot containers
-- to behave how I want them to.
local super_jetpack_loot = {
    {
        name = "sbz_abyss:super_jetpack_harness",
        how_many = { shift = -9, ceil = 0, { min = 0, max = 9 } },
        how_much = { floor = 1, ceil = 1, { min = 1, max = 1 } },
    },
    {
        name = "sbz_abyss:super_jetpack_thruster",
        how_many = { shift = -9, ceil = 0, { min = 0, max = 9 } },
        how_much = { floor = 1, ceil = 1, { min = 1, max = 1 } },
    },
}
for _, realm_type in ipairs({ "sbz_abyss_mines", "sbz_abyss_parkour" }) do
    sbz_realms.loot_tables[realm_type] = super_jetpack_loot
end

--due to reasons the realm_type e.g. "sbz_abyss_factory" the separator between the two has to be _
--so if you mod is foo and the realm_type is bar you would get foo_bar
local factory_types = {
    { name = "sbz_abyss_factory", size = vector.new(32, 32, 32) },
    { name = "sbz_abyss_factory_small", size = vector.new(16, 16, 16) },
    { name = "sbz_abyss_factory_very_small", size = vector.new(8, 8, 8) },
    { name = "sbz_abyss_factory_tiny", size = vector.new(4, 4, 4) },
    { name = "sbz_abyss_factory_big", size = vector.new(64, 64, 64) },
    { name = "sbz_abyss_factory_very_big", size = vector.new(128, 128, 128) },
    { name = "sbz_abyss_factory_super_big", size = vector.new(256, 256, 256) },
}
for k, v in pairs(factory_types) do
    sbz_realms.register_realm(v.name, {
        --Required sets the roomsize
        room_size = v.size,

        --Required sets the default spawn point
        room_spawn_pos = vector.new(2, 1, 1),

        --Required sets the block to search for to place the player on
        entry_point = "sbz_abyss:entry_point",

        --Sets the pool when a rift is searching for a target for no pool leave out
        pool = "factory",

        --The block for the build in generateor to set the wall to if it is nil it will not generate
        set_wall = "sbz_abyss:border",

        --The block for the build in generateor to set the floor to if it is nil it will not generate
        set_floor = "sbz_abyss:factory_floor_tiling",

        --Sets the skybox anything here gets passed to player:set_sky auto reset when the player leaves
        skybox = { type = "plain", base_color = "#4F9DE8", clouds = false },

        --sets the internal light level ranges from 0 to 14
        light = 14,
        prefabs = {
            {
                name = "test",
                base64 = "KLUv/QB4LQ8AJtI3GWDPAxB/IvIAgaV1QAMAaBRIWNf+MwmCFB4wADAALwASuzbXr2K+PtunQrBtB3ItyfhzSzxfO3302T2O6ONVA/VS+W9z5SHLsbUvQEQbGwXKlhLRjt+x1W3scsLzTPtnEHbPq4Xw/eoNjDGGzmtt9CwSBV0b2cbA31zK4r9LxuBxFtKfahvXgAZlMOFQTELCB1/cCuK2duxEDz3aaX7JbSJCf85fotUFDiV66aRde3tTN0+h5QrZacFurv9gDIYgPvjehIV8xCBhfEGcgoxBY+jzd1omamFhIARYDA8+IXKoEb0kEiRJQVElrQGgKJCRIlEegoGGAGEQhoBBCBKChMBBCBiCEQKEIEEQBEEIaD/VAWeWAH4o7QFRuszg9kERrSPJIqLoY7v+baLjE4S3LaoBCP+8XES7BE7+QB8iqbEIKZDeG6+y65Y9iuUMo1VoN3uXWhi88mPZXzkkic+2vLUj4DoHoXs9rDZ3QYhqyAXIBrQYWHXUUOv7PesVuxKAfacN77ptsKl3CDtv/+PbdtJv8uUDEKB+LAIViwezkdA0LI0hrKtivPqD89eudRs9aYps9f3mhTuNUhKWozdVh+FSxeWub2beB8iFMvtSEHxPgCQnzWE6EHrG83POVqgep1U",
            },
        },
    })
end

sbz_realms.register_realm("sbz_abyss_phy", {
    pool = "testing",
    room_size = vector.new(32, 32, 32),
    room_spawn_pos = vector.new(2, 1, 1),
    gravity = 9.8,
    light = 14,
    no_protect = true,
    no_teleport = true,
    no_teleport_items = true,
    no_fly = true,
    sneak_glitch = false,
    entry_point = "sbz_abyss:entry_point",
    set_wall = "sbz_abyss:border",
    set_floor = "sbz_abyss:factory_floor_tiling",
    skybox = { type = "plain", base_color = "#4F9DE8", clouds = false },
})

sbz_realms.register_realm("sbz_abyss_parkour", {
    pool = "main",
    room_size = vector.new(32, 32, 32),
    room_spawn_pos = vector.new(2, 1, 1),
    gravity = 9.8,
    light = 14,
    protect = true,
    no_protect = true,
    no_teleport = true,
    no_teleport_items = true,
    no_fly = true,
    sneak_glitch = false,
    timer = { length = 60 * 60 },
    prefab_load = { type = "random" },
    prefabs = {
        { name = "level1", file = PF .. "parkour_level1.prefab" },
        { name = "level2", file = PF .. "parkour_level2.prefab" },
        { name = "level3", file = PF .. "parkour_level3.prefab" },
    },
    entry_point = "sbz_abyss:entry_point",
    set_wall = "sbz_abyss:border",
    set_floor = "sbz_abyss:factory_floor_tiling",
    skybox = { type = "plain", base_color = "#4F9DE8", clouds = false },
})

--     skybox = { type = "skybox",textures = {"sky.jpg","sky.jpg","sky.jpg","sky.jpg","sky.jpg","sky.jpg"}, fog = {fog_distance = 1,fog_start = 0, fog_color = "#ffffff"} ,clouds = false , auto_dim_skybox = false},

local blocks = {
    "sbz_resources:antimatter_blob",
    "sbz_resources:antimatter_platform",
    "sbz_resources:black_sand",
    "sbz_resources:bomb",
    "sbz_resources:bricks",
    "sbz_resources:clay",
    "sbz_resources:clear_colorium_glass",
    "sbz_resources:colorium_glass",
    "sbz_resources:compressed_core_dust",
    "sbz_resources:dark_sand",
    "sbz_resources:dust",
    "sbz_resources:emitter_imitator",
    "sbz_resources:emittrium_block",
    "sbz_resources:emittrium_block_bounce",
    "sbz_resources:emittrium_glass",
    "sbz_resources:fission_bomb",
    "sbz_resources:gravel",
    "sbz_resources:matter_blob",
    "sbz_resources:matter_platform",
    "sbz_resources:movable_emitter",
    "sbz_resources:phlogiston_blob",
    "sbz_resources:red_sand",
    "sbz_resources:reinforced_antimatter",
    "sbz_resources:reinforced_matter",
    "sbz_resources:sand",
    "sbz_resources:stained_colorium_glass",
    "sbz_resources:stone",
    "sbz_resources:the_core",
    "sbz_resources:white_sand",
    "unifieddyes:airlike_antiblock",
    "unifieddyes:antiblock",
    "unifieddyes:colorium_blob",
    "unifieddyes:colorium_ground_line",
    "unifieddyes:power_ground_line",
}

sbz_realms.register_realm("sbz_abyss_chaos", {
    pool = "testing",
    room_size = vector.new(64, 64, 64),
    room_spawn_pos = vector.new(32, 32, 32),
    light = 14,
    entry_point = "sbz_abyss:entry_point",
    bulk = { blocks = blocks },
    protect = true,
    timer = { length = 60 * 60 },
    generate_area = function(pos, maxpos, id, realm)
        local blocks = realm.bulk.blocks

        core.load_area(pos, maxpos)
        for z = pos.z, maxpos.z do
            for y = pos.y, maxpos.y - 32 do
                for x = pos.x, maxpos.x do
                    if
                        x ~= pos.x
                        and x ~= maxpos.x
                        and y ~= pos.y
                        and y ~= maxpos.y
                        and z ~= pos.z
                        and z ~= maxpos.z
                    then
                        if x ~= 32 or y ~= 32 or y ~= 33 or z ~= 32 then
                            if math.random(1, 3) == 1 then
                                core.set_node(vector.new(x, y, z), { name = blocks[math.random(#blocks)] })
                            end
                        end
                    end
                end
            end
        end
    end,
    set_wall = "sbz_abyss:border",
    set_floor = "sbz_abyss:border",
    skybox = { type = "plain", base_color = "#000000", clouds = false },
})

sbz_realms.register_realm("sbz_abyss_mines", {
    pool = "main",
    room_size = vector.new(64, 64, 64),
    room_spawn_pos = vector.new(33, 31, 33),
    light = 0,
    entry_point = "sbz_abyss:entry_point",
    timer = { length = 60 * 30 },
    generate_area = function(pos, maxpos, id, realm)
        local pos_min = vector.add(pos, vector.new(1, 1, 1))
        local pos_max = vector.subtract(maxpos, vector.new(1, 1, 1))
        local room_size = vector.add(vector.subtract(pos_max, pos_min), vector.new(1, 1, 1))
        local fill = "sbz_resources:stone"
        local ore_list = {
            "silver",
            "gold",
            "iron",
            "copper",
            "aluminum",
            "tin",
            "nickel",
            "cobalt",
            "titanium",
            "lithium",
            "silicon",
            "thorium",
            "uranium",
        }
        local ore = {}
        for _, ore_name in pairs(ore_list) do
            table.insert(ore, {
                ore = "sbz_chem:" .. ore_name .. "_block",
                clust_scarcity = 12 ^ 3,
                clust_num_ores = math.random(1, 12),
                clust_size = 3,
                wherein = fill,
            })
        end
        table.insert(ore, {
            ore = "sbz_abyss:loot_container",
            clust_scarcity = 20 ^ 3,
            clust_num_ores = 1,
            clust_size = 1,
            wherein = fill,
        })

        local settings = {
            fill = {
                { pos1 = vector.new(0, 0, 0), pos2 = room_size, node = fill },
            },
            carve = {
                { type = "cubic", point = vector.new(32, 32, 32), radius = 2, node = "air" },
                { type = "cubic", point = vector.new(32, 29, 32), radius = 0, node = "sbz_abyss:entry_point" },
            },
            ore = ore,
        }

        sbz_realms.mapgen(pos_min, pos_max, math.random(1, 10000000), settings, realm)
    end,
    set_wall = "sbz_abyss:border",
    set_floor = "sbz_abyss:border",
    skybox = { type = "plain", base_color = "#000000", clouds = false },
})

-- Ore density on gravity well peaks: only columns whose hash falls below the
-- cutoff get ore.
local ORB_ORE_CHANCE = 0.01
local ORB_ORE_NOISE_MIN = 0.3 -- only terrain above this noise level counts as peaks

sbz_realms.register_realm("sbz_abyss_gravity_well", {
    pool = "main",
    room_size = vector.new(128, 128, 128),
    room_spawn_pos = vector.new(33, 12, 33),
    light = 0,
    gravity = 9.8 * 6,
    entry_point = "sbz_abyss:entry_point",
    timer = { length = 15 * 60 },
    generate_area = function(pos, maxpos, id, realm)
        local pos_min = vector.add(pos, vector.new(1, 1, 1))
        local pos_max = vector.subtract(maxpos, vector.new(1, 1, 1))
        local room_size = vector.add(vector.subtract(pos_max, pos_min), vector.new(1, 1, 1))
        local settings = {
            noise_gen = {
                yarv = 70,
                ydiff = 45,
                settings = { scale = 50, octaves = 3, gain = 0.5, lacunarity = 2 },
                nodes = {
                    { depth = 6, node = "sbz_resources:stone" },
                    { node = "sbz_abyss:deep_stone" },
                },
            },
            carve = {
                { type = "cubic", point = vector.new(32, 15, 32), radius = 2, node = "air" },
                { type = "cubic", point = vector.new(32, 12, 32), radius = 0, node = "sbz_abyss:entry_point" },
            },
            ore = {
                {
                    ore = "sbz_meteorites:neutronium",
                    clust_scarcity = 12 ^ 3,
                    clust_num_ores = 5,
                    clust_size = 3,
                    wherein = "sbz_abyss:deep_stone",
                },
                {
                    ore = "sbz_meteorites:antineutronium",
                    clust_scarcity = 12 ^ 3,
                    clust_num_ores = 5,
                    clust_size = 3,
                    wherein = "sbz_abyss:deep_stone",
                },
            },
        }

        local seed = math.random(1, 514651651651)
        sbz_realms.mapgen(pos_min, pos_max, seed, settings, realm)

        -- place abyssal orb ore sparsely on the peaks of the noise terrain
        local function column_rnd(sx, sz, seed)
            local h = (sx * 374761393 + sz * 668265263 + seed) % 2147483647
            h = (h * 1274126177) % 2147483647
            h = (h * 48271) % 2147483647
            return (h % 1000) / 1000
        end

        local ns = settings.noise_gen
        for z = pos_min.z, pos_max.z do
            for x = pos_min.x, pos_max.x do
                local noise = sbz_realms.simplex_noise(x - pos_min.x, z - pos_min.z, ns.settings, seed)
                local peak_y = math.floor(noise * ns.ydiff + ns.yarv + 0.5)
                if noise > ORB_ORE_NOISE_MIN and column_rnd(x - pos_min.x, z - pos_min.z, seed) < ORB_ORE_CHANCE then
                    local top = vector.new(x, pos_min.y + peak_y, z)
                    if core.get_node(top).name == "sbz_resources:stone" then
                        core.set_node(top, { name = "sbz_abyss:abyssal_orb_ore" })
                    end
                end
            end
        end
    end,
    set_wall = "sbz_abyss:border",
    set_floor = "sbz_abyss:border",
    skybox = {
        type = "regular",
        base_color = "#4F9DE8",
        clouds = true,
        auto_dim_skybox = false,
        sky_color = { night_sky = "#61b5f5" },
    },
})
