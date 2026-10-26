-- A place for stone, rock, pebbles, gravel, and enhanced varieties thereof

local S = core.get_translator("sbz_resources")

core.register_alias("sbz_resources:pebble", "sbz_resources:rock")
core.register_alias("sbz_chem:enhanced_pebble", "sbz_resources:enhanced_rock")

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

core.register_node("sbz_resources:gravel", {
    description = S("Gravel"),
    tiles = { "gravel.png" },
    groups = { matter = 1, charged = 1, sand = 1, falling_node = 1, explody = 40 },
    walkable = true,
    sounds = sbz_audio.sand(),
    light_source = 3,
    recycle_into = "sbz_resources:pebbles 8",
})

do -- Gravel recipe scope
    local Gravel = "sbz_resources:gravel"
    local Pe = "sbz_resources:pebbles"
    core.register_craft({
        output = Gravel,
        type = "shapeless",
        --stylua: ignore
        recipe = {
            Pe, Pe, Pe, Pe,
            Pe, Pe, Pe, Pe,
        },
    })
    sbz_api.register_recycle_recipe(Gravel)
end

core.register_node(
    "sbz_resources:stone",
    unifieddyes.def({
        description = S("Stone"),
        tiles = { "stone.png" },
        groups = { matter = 1, moss_growable = 1, charged = 1 },
        walkable = true,
        sounds = sbz_audio.matter(),
        recycle_into = "sbz_resources:gravel 2",
        recycle_type = "crushing",
    })
)

do -- Stone recipe scope
    local Stone = "sbz_resources:stone"
    local Ro = "sbz_resources:rock"
    core.register_craft({
        output = Stone,
        type = "shapeless",
        --stylua: ignore
        recipe = {
            Ro, Ro, Ro, Ro,
            Ro, Ro, Ro, Ro,
        },
    })
    sbz_api.register_recycle_recipe(Stone)
    sbz_sub_blocks.register(Stone)
end

local basic_sub_blocks = { "clump", "slab", "stair" }
-- component_amount refers to amount of rocks or clumps
--stylua: ignore
local component_amounts = {
    clump = 1,
    step = 2, hateful_bow = 2, triagonal = 2,
    half_stair = 3, boot = 3, triple_diagonal = 3,
    slab = 4, hinge = 4, checkered = 4, sconce = 4, hedgehog = 4, lefty = 4, righty = 4,
    corner = 5, cubby = 5, triple_notched = 5,
    stair = 6, triagonally_notched = 6, rabbit = 6,
    notched = 7,
}

for _, sub_block_type in ipairs(basic_sub_blocks) do
    local item = core.registered_items["sbz_resources:stone_" .. sub_block_type]
    if item and item.groups then item.groups.not_in_creative_inventory = 0 end
end

do -- Back-crafting from stone
    local stone = "sbz_resources:stone"
    for sub_block_type, component_amount in pairs(component_amounts) do
        local variant = stone .. "_" .. sub_block_type
        if core.registered_items[variant] then
            -- Back-craft the stone sub-blocks
            core.register_craft({
                output = "sbz_resources:rock " .. tostring(component_amount),
                type = "shapeless",
                recipe = { variant },
            })
            -- Crush into pebbles instead of rocks to be akin to making gravel
            sbz_api.recipe.register_craft({
                output = "sbz_resources:pebbles " .. tostring(component_amount * 2),
                type = "crushing",
                items = { variant },
            })
        end
    end
    -- Back-craft the full stone block
    core.register_craft({
        output = "sbz_resources:rock 8",
        type = "shapeless",
        recipe = { stone },
    })
end

-- Make stone clumps directly from rocks
core.register_craft({
    output = "sbz_resources:stone_clump",
    type = "shapeless",
    recipe = { "sbz_resources:rock" },
})
sbz_api.recipe.register_craft({
    output = "sbz_resources:stone_clump",
    type = "compressing",
    items = { "sbz_resources:rock" },
})

do -- Stone Clump-Based recipes scope
    local Stone_Step = "sbz_resources:stone_step"
    local Stone_Half_Stair = "sbz_resources:stone_half_stair"
    local Stone_Slab = "sbz_resources:stone_slab"
    local Stone = "sbz_resources:stone"
    local SC = "sbz_resources:stone_clump"
    local Ro = "sbz_resources:rock"
    core.register_craft({
        output = Stone_Step,
        recipe = { { SC, SC } },
    })
    core.register_craft({
        output = Stone_Step,
        recipe = { { Ro, Ro } },
    })
    core.register_craft({
        output = Stone_Half_Stair,
        recipe = {
            { "", SC },
            { SC, SC },
        },
    })
    core.register_craft({
        output = Stone_Half_Stair,
        recipe = {
            { "", Ro },
            { Ro, Ro },
        },
    })
    core.register_craft({
        output = Stone_Slab,
        recipe = {
            { SC, SC },
            { SC, SC },
        },
    })
    core.register_craft({
        output = Stone_Slab,
        recipe = {
            { Ro, Ro },
            { Ro, Ro },
        },
    })
    core.register_craft({
        output = Stone,
        type = "shapeless",
        --stylua: ignore
        recipe = {
            SC, SC, SC, SC,
            SC, SC, SC, SC,
        },
    })
    core.register_craft({
        output = Stone,
        type = "shapeless",
        --stylua: ignore
        recipe = {
            Ro, Ro, Ro, Ro,
            Ro, Ro, Ro, Ro,
        },
    })
end

do -- Other Stone Sub-Block recipes scope
    local Stone_Stair = "sbz_resources:stone_stair"
    local Stone_Slab = "sbz_resources:slab"
    local half_stair = "sbz_resources:stone_half_stair"
    local Sp = "sbz_resources:stone_step"
    core.register_craft({
        output = Stone_Stair,
        recipe = { { half_stair, half_stair } },
    })
    core.register_craft({
        output = Stone_Stair,
        recipe = {
            { "", Sp },
            { Sp, Sp },
        },
    })
    core.register_craft({
        output = Stone_Slab,
        recipe = {
            { Sp },
            { Sp },
        },
    })
end

-- Enhanced Versions of the Above

core.register_craftitem("sbz_resources:enhanced_rock", {
    description = S("Enhanced rock"),
    inventory_image = "enhanced_rock.png",
})

core.register_craftitem("sbz_resources:enhanced_pebbles", {
    description = S("Enhanced Pebbles"),
    inventory_image = "enhanced_pebbles.png",
    stack_max = 256,
})

sbz_api.recipe.register_craft({
    output = "sbz_resources:enhanced_pebbles",
    type = "pebble_enhancing",
    items = {
        "sbz_resources:pebbles",
    },
})

sbz_api.recipe.register_craft({
    output = "sbz_resources:enhanced_rock",
    type = "pebble_enhancing",
    items = {
        "sbz_resources:rock",
    },
})

core.register_node("sbz_resources:enhanced_gravel", {
    description = S("Enhanced Gravel"),
    tiles = { "gravel.png^[colorize:#7f0099:20" },
    groups = { matter = 1, charged = 1, sand = 1, falling_node = 1, explody = 40 },
    walkable = true,
    sounds = sbz_audio.sand(),
    light_source = 8,
    recycle_into = "sbz_resources:enhanced_pebbles 8",
})

do -- Enhanced Gravel recipe scope
    local Enhanced_Gravel = "sbz_resources:enhanced_gravel"
    local EP = "sbz_resources:enhanced_pebbles" -- old, singular "pebble" is now "rock"
    core.register_craft({
        output = Enhanced_Gravel,
        type = "shapeless",
        recipe = {
            EP, EP, EP, EP,
            EP, EP, EP, EP,
        },
    })
    sbz_api.register_recycle_recipe(Enhanced_Gravel)
end

-- Radioactive Stone
-- Not for stairs or painting.  Basically just compact storage.
core.register_node("sbz_resources:enhanced_stone", {
        description = S("Enhanced Stone"),
        tiles = { "stone.png^[colorize:#7f0099:30" },
        groups = { matter = 1, moss_growable = 1, charged = 1 },
        walkable = true,
        sounds = sbz_audio.matter(),
    recycle_into = "sbz_resources:enhanced_gravel 2",
    recycle_type = "crushing",
    }
)

do -- Enhanced Gravel recipe scope
    local Enhanced_Stone = "sbz_resources:enhanced_stone"
    sbz_api.recipe.register_craft({
        type = "compressing",
        output = Enhanced_Stone,
        items = { "sbz_resources:enhanced_gravel 2" }
    })
    sbz_api.register_recycle_recipe(Enhanced_Stone)
end
