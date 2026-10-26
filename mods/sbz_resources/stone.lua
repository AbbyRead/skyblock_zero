-- A place for stone, rock, pebbles, gravel, and enhanced varieties thereof

local S = core.get_translator("sbz_resources")

-- Back-crafting from Stone Sub-Blocks
local basic_sub_blocks = { "clump", "slab", "stair" }

-- component_amount refers to amount of rocks or clumps
--stylua: ignore
local component_amounts = {
    -- listed by component amount
    clump = 1,
    step = 2, hateful_bow = 2, triagonal = 2,
    chevron = 3, boot = 3, triple_diagonal = 3,
    slab = 4, hinge = 4, checkered = 4, sconce = 4, hedgehog = 4, lefty = 4, righty = 4,
    corner = 5, cubby = 5, triple_notched = 5,
    stair = 6, triagonally_notched = 6, rabbit = 6,
    notched = 7,
}

--------------------------------------------------------------------------------
-- Aliases
--------------------------------------------------------------------------------

core.register_alias("sbz_resources:pebble", "sbz_resources:rock")
core.register_alias("sbz_chem:enhanced_pebble", "sbz_resources:enhanced_rock")

--------------------------------------------------------------------------------
-- Item & Node Registrations: Base Materials
--------------------------------------------------------------------------------

core.register_craftitem("sbz_resources:rock", {
    description = S("Rock"),
    inventory_image = "rock.png",
    stack_max = 128,
})

core.register_craftitem("sbz_resources:pebbles", {
    description = S("Pebbles"),
    inventory_image = "pebbles.png",
    stack_max = 256,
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
sbz_api.register_recycle_recipe("sbz_resources:gravel")

core.register_node(
    "sbz_resources:stone",
    unifieddyes.def({
        description = S("Stone"),
        tiles = { "stone.png" },
        groups = { matter = 1, moss_growable = 1, charged = 1 },
        walkable = true,
        sounds = sbz_audio.matter(),
        recycle_into = "sbz_resources:rock 8",
    })
)
sbz_api.register_recycle_recipe("sbz_resources:stone")

--------------------------------------------------------------------------------
-- Item & Node Registrations: Enhanced Materials
--------------------------------------------------------------------------------

core.register_craftitem("sbz_resources:enhanced_rock", {
    description = S("Enhanced Rock"),
    inventory_image = "enhanced_rock.png",
    stack_max = 128,
})

core.register_craftitem("sbz_resources:enhanced_pebbles", {
    description = S("Enhanced Pebbles"),
    inventory_image = "enhanced_pebbles.png",
    stack_max = 256,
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
sbz_api.register_recycle_recipe("sbz_resources:enhanced_gravel")

-- Radioactive Stone (Not for stairs or painting; basically compact storage)
core.register_node("sbz_resources:enhanced_stone", {
    description = S("Enhanced Stone"),
    tiles = { "stone.png^[colorize:#7f0099:30" },
    groups = { matter = 1, moss_growable = 1, charged = 1 },
    walkable = true,
    sounds = sbz_audio.matter(),
    recycle_into = "sbz_resources:enhanced_rock 8",
})
sbz_api.register_recycle_recipe("sbz_resources:enhanced_stone")

--------------------------------------------------------------------------------
-- Crafting & Processing Recipes: Base Materials
--------------------------------------------------------------------------------

sbz_api.recipe.register_craft({
    type = "compressing",
    output = "sbz_resources:rock",
    items = { "sbz_resources:matter_blob 4" },
})

sbz_api.recipe.register_craft({
    type = "compressing",
    output = "sbz_resources:rock",
    items = { "sbz_resources:pebbles 2" },
})

sbz_api.recipe.register_craft({
    type = "compressing",
    output = "sbz_resources:stone",
    items = { "sbz_resources:rock 8" },
})

sbz_api.recipe.register_craft({
    output = "sbz_resources:gravel 2",
    type = "crushing",
    items = { "sbz_resources:stone" },
})

sbz_api.recipe.register_craft({
    output = "sbz_resources:pebbles 2",
    type = "crushing",
    items = { "sbz_resources:rock" },
})

do -- Gravel Recipe
    local Gravel = "sbz_resources:gravel"
    local Pe = "sbz_resources:pebbles"

    -- No octant-based recipes, so as to promote
    -- layered type sub-block increments.
    -- Maybe slab as a half-way later on.

    core.register_craft({
        output = Gravel,
        type = "shapeless",
        --stylua: ignore
        recipe = {
            Pe, Pe, Pe, Pe,
            Pe, Pe, Pe, Pe,
        },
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

do -- Stone Clump-Based Recipes
    local Stone_Step = "sbz_resources:stone_step"
    local Stone_Chevron = "sbz_resources:stone_chevron"
    local Stone_Slab = "sbz_resources:stone_slab"
    local Stone = "sbz_resources:stone"
    local Ro = "sbz_resources:rock"

    sbz_sub_blocks.register(Stone) -- for flexible merging of clumps and CNC support

    core.register_craft({
        output = Stone_Step,
        recipe = { { Ro, Ro } },
    })

    core.register_craft({
        output = Stone_Chevron,
        recipe = {
            { "", Ro },
            { Ro, Ro },
        },
    })

    core.register_craft({
        output = Stone_Slab,
        recipe = {
            { Ro, Ro },
            { Ro, Ro },
        },
    })
end

for _, sub_block_type in ipairs(basic_sub_blocks) do
    local item = core.registered_items["sbz_resources:stone_" .. sub_block_type]
    if item and item.groups then item.groups.not_in_creative_inventory = 0 end
end

for sub_block_type, component_amount in pairs(component_amounts) do
    local variant = "sbz_resources:stone" .. "_" .. sub_block_type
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

--------------------------------------------------------------------------------
-- Crafting & Processing Recipes: Enhanced Materials
--------------------------------------------------------------------------------

sbz_api.recipe.register_craft({
    output = "sbz_resources:enhanced_pebbles",
    type = "pebble_enhancing",
    items = { "sbz_resources:pebbles" },
})

sbz_api.recipe.register_craft({
    output = "sbz_resources:enhanced_rock",
    type = "pebble_enhancing",
    items = { "sbz_resources:rock" },
})

sbz_api.recipe.register_craft({
    type = "compressing",
    output = "sbz_resources:enhanced_stone",
    items = { "sbz_resources:enhanced_rock 8" },
})

sbz_api.recipe.register_craft({
    type = "compressing",
    output = "sbz_resources:enhanced_stone",
    items = { "sbz_resources:enhanced_gravel 2" },
})

sbz_api.recipe.register_craft({
    output = "sbz_resources:enhanced_gravel 2",
    type = "crushing",
    items = { "sbz_resources:enhanced_stone" },
})

do -- Enhanced Gravel Recipes
    local Enhanced_Gravel = "sbz_resources:enhanced_gravel"
    local EP = "sbz_resources:enhanced_pebbles"

    core.register_craft({
        output = Enhanced_Gravel,
        type = "shapeless",
        --stylua: ignore
        recipe = {
            EP, EP, EP, EP,
            EP, EP, EP, EP,
        },
    })
end

do -- Enhanced Stone Recipes
    local Enhanced_Stone = "sbz_resources:enhanced_stone"
    local ER = "sbz_resources:enhanced_rock"

    core.register_craft({
        output = ER .. " 8",
        type = "shapeless",
        recipe = { Enhanced_Stone },
    })
end

sbz_api.recipe.register_craft({
    output = "sbz_resources:enhanced_stone_clump",
    type = "compressing",
    items = { "sbz_resources:enhanced_rock" },
})

do -- Enhanced Stone Clump-Based Recipes
    local Enhanced_Stone_Clump = "sbz_resources:enhanced_stone_clump"
    local Enhanced_Stone_Step = "sbz_resources:enhanced_stone_step"
    local Enhanced_Stone_Chevron = "sbz_resources:enhanced_stone_chevron"
    local Enhanced_Stone_Slab = "sbz_resources:enhanced_stone_slab"
    local Enhanced_Stone = "sbz_resources:enhanced_stone"
    local ER = "sbz_resources:enhanced_rock"

    sbz_sub_blocks.register(Enhanced_Stone)

    core.register_craft({
        output = Enhanced_Stone_Clump,
        type = "shapeless",
        recipe = { ER },
    })

    sbz_api.recipe.register_craft({
        output = Enhanced_Stone_Clump,
        type = "compressing",
        items = { ER },
    })

    core.register_craft({
        output = Enhanced_Stone_Step,
        recipe = { { ER, ER } },
    })

    core.register_craft({
        output = Enhanced_Stone_Chevron,
        recipe = {
            { "", ER },
            { ER, ER },
        },
    })

    core.register_craft({
        output = Enhanced_Stone_Slab,
        recipe = {
            { ER, ER },
            { ER, ER },
        },
    })
end

for _, sub_block_type in ipairs(basic_sub_blocks) do
    local item = core.registered_items["sbz_resources:enhanced_stone_" .. sub_block_type]
    if item and item.groups then item.groups.not_in_creative_inventory = 0 end
end

for sub_block_type, component_amount in pairs(component_amounts) do
    local variant = "sbz_resources:enhanced_stone" .. "_" .. sub_block_type
    if core.registered_items[variant] then
        -- Back-craft the enhanced stone sub-blocks
        core.register_craft({
            output = "sbz_resources:enhanced_rock " .. tostring(component_amount),
            type = "shapeless",
            recipe = { variant },
        })
        -- Crush into enhanced pebbles instead of enhanced rocks
        sbz_api.recipe.register_craft({
            output = "sbz_resources:enhanced_pebbles " .. tostring(component_amount * 2),
            type = "crushing",
            items = { variant },
        })
    end
end
