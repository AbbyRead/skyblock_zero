local S = core.get_translator("sbz_chem")

sbz_api.recipe.register_craft_type({
    type = "centrifuging",
    description = S("Separating"),
    icon = "centrifuge.png^[verticalframe:12:1",
    single = true,
})

local function allow_metadata_inventory_put(pos, listname, index, stack, player)
    if listname == "dst" then return 0 end
    return stack:get_count()
end

local function allow_metadata_inventory_move(pos, from_list, from_index, to_list, to_index, count, player)
    if to_list == "dst" then return 0 end
    return count
end

-- sand recipes
-- sand => 50% Silicon 2, 10% Gold, 100% white sand
sbz_api.recipe.register_craft({
    output = "sbz_chem:silicon_powder 2",
    type = "centrifuging",
    chance = 50, -- 50%
    items = {
        "sbz_resources:sand",
    },
})
sbz_api.recipe.register_craft({
    output = "sbz_chem:gold_powder",
    type = "centrifuging",
    chance = 10, -- 10%
    items = {
        "sbz_resources:sand",
    },
})
sbz_api.recipe.register_craft({
    output = "sbz_resources:white_sand",
    type = "centrifuging",
    items = {
        "sbz_resources:sand",
    },
})

-- white sand => 100% dark sand, 5% silver

sbz_api.recipe.register_craft({
    output = "sbz_resources:dark_sand",
    type = "centrifuging",
    items = {
        "sbz_resources:white_sand",
    },
})

sbz_api.recipe.register_craft({
    output = "sbz_chem:silver_powder",
    chance = 5,
    type = "centrifuging",
    items = {
        "sbz_resources:white_sand",
    },
})

-- dark sand => 100% black sand, 1% silver

sbz_api.recipe.register_craft({
    output = "sbz_resources:black_sand",
    type = "centrifuging",
    items = {
        "sbz_resources:dark_sand",
    },
})

sbz_api.recipe.register_craft({
    output = "sbz_chem:silver_powder",
    chance = 1,
    type = "centrifuging",
    items = {
        "sbz_resources:dark_sand",
    },
})

-- gravel => 10% cobalt, 10% titanium, 10% lithium, 100% 1 pebble, 75% pebble, 50% pebble, 25% pebble, 5% pebble, 1% pebble
sbz_api.recipe.register_craft({
    output = "sbz_chem:cobalt_powder",
    chance = 10,
    type = "centrifuging",
    items = {
        "sbz_resources:gravel",
    },
})
sbz_api.recipe.register_craft({
    output = "sbz_chem:lithium_powder",
    chance = 10,
    type = "centrifuging",
    items = {
        "sbz_resources:gravel",
    },
})
sbz_api.recipe.register_craft({
    output = "sbz_chem:titanium_powder",
    chance = 10,
    type = "centrifuging",
    items = {
        "sbz_resources:gravel",
    },
})

for k, v in ipairs({
    100,
    75,
    50,
    25,
    1,
}) do
    sbz_api.recipe.register_craft({
        output = "sbz_resources:pebbles 2",
        chance = v,
        type = "centrifuging",
        items = { "sbz_resources:gravel" },
    })
end

-- enhanced gravel => small chances of charged particles, antimatter, and strange dust, plus enhanced pebbles
sbz_api.recipe.register_craft({
    output = "sbz_resources:charged_particle",
    chance = 10,
    type = "centrifuging",
    items = {
        "sbz_resources:enhanced_gravel",
    },
})
sbz_api.recipe.register_craft({
    output = "sbz_resources:antimatter_dust",
    chance = 5,
    type = "centrifuging",
    items = {
        "sbz_resources:enhanced_gravel",
    },
})
sbz_api.recipe.register_craft({
    output = "sbz_resources:strange_dust",
    chance = 5,
    type = "centrifuging",
    items = {
        "sbz_resources:enhanced_gravel",
    },
})

for _, chance in ipairs({
    100,
    75,
    50,
    25,
    1,
}) do
    sbz_api.recipe.register_craft({
        output = "sbz_resources:enhanced_pebbles 2",
        chance = chance,
        type = "centrifuging",
        items = { "sbz_resources:enhanced_gravel" },
    })
end
local POWER_NEEDED = 16

local PEBBLE_TO_GRAVEL = {
    ["sbz_resources:pebbles"] = "sbz_resources:gravel",
    ["sbz_resources:enhanced_pebbles"] = "sbz_resources:enhanced_gravel",
}

local function build_formspec()
    return formspec_ast.ast_to_formspec({
        formspec_version = 7,
        { type = "size", w = 8.2, h = 9 },
        { type = "style_type", selectors = { "list" }, props = { size = ".8", spacing = ".2" } },
        { type = "list", inventory_location = "context", list_name = "dst", x = 3.5, y = 0.5, w = 4, h = 4 },
        { type = "list", inventory_location = "context", list_name = "src", x = 1, y = 2, w = 1, h = 1 },
        { type = "list", inventory_location = "current_player", list_name = "main", x = 0.2, y = 5, w = 8, h = 4 },
        { type = "listring", inventory_location = "current_player", list_name = "main" },
        { type = "listring", inventory_location = "context", list_name = "src" },
        { type = "listring", inventory_location = "current_player", list_name = "main" },
        { type = "listring", inventory_location = "context", list_name = "dst" },
        { type = "listring", inventory_location = "current_player", list_name = "main" },
    }) or ""
end

local function resolve_centrifuge_input(input_stack)
    local gravel_name = PEBBLE_TO_GRAVEL[input_stack:get_name()]
    if gravel_name and input_stack:get_count() >= 8 then return ItemStack(gravel_name), 8 end
    return input_stack, 1
end

local function roll_outputs(crafts)
    local outputs = {}
    for _, craft in pairs(crafts) do
        if not craft.chance or math.random() <= craft.chance / 100 then
            outputs[#outputs + 1] = ItemStack(craft.output[1])
        end
    end
    return outputs
end

local function try_add_all(inv, list_name, stacks)
    for i, stack in ipairs(stacks) do
        if not inv:room_for_item(list_name, stack) then
            for j = 1, i - 1 do
                inv:remove_item(list_name, stacks[j])
            end
            return false
        end
        inv:add_item(list_name, stack)
    end
    return true
end

local function compact_pebbles(inv)
    local dst = inv:get_list("dst") or {}
    for i, stack in ipairs(dst) do
        local gravel_name = PEBBLE_TO_GRAVEL[stack:get_name()]
        local max_stack = stack:get_stack_max()
        if gravel_name and stack:get_count() >= max_stack then
            local full_stacks = math.floor(stack:get_count() / max_stack)
            local pebbles_to_convert = full_stacks * max_stack
            local gravel_gain = full_stacks * (max_stack / 8)
            local gravel_stack = ItemStack(gravel_name .. " " .. tostring(gravel_gain))

            local remainder = ItemStack(stack)
            remainder:take_item(pebbles_to_convert)
            inv:set_stack("dst", i, remainder)

            if inv:room_for_item("dst", gravel_stack) then
                inv:add_item("dst", gravel_stack)
            else
                inv:set_stack("dst", i, stack)
            end
        end
    end
end

local function centrifuge_action(pos, _, meta, supply, demand)
    if demand + POWER_NEEDED > supply then
        meta:set_string("infotext", S("Not enough power"))
        return POWER_NEEDED, false
    end

    local inv = meta:get_inventory()
    local src = inv:get_list("src") or {}
    local input_stack = ItemStack(src[1])
    local lookup_stack, consume_count = resolve_centrifuge_input(input_stack)

    local crafts, success = sbz_api.recipe.resolve_craft_raw_single(lookup_stack, "centrifuging", false)
    if not success then
        meta:set_string("infotext", "Invalid/no recipe")
        return 0
    end

    local outputs = roll_outputs(crafts)
    if not try_add_all(inv, "dst", outputs) then
        meta:set_string("infotext", "Full")
        return 0
    end

    meta:set_string("infotext", "Working...")
    compact_pebbles(inv)

    input_stack:take_item(consume_count)
    inv:set_stack("src", 1, input_stack)

    core.sound_play({ name = "mix_machine_spin_muffled", gain = 0.8 }, {
        pos = pos,
        max_hear_distance = 6.0,
    })
    return POWER_NEEDED
end

local base_tiles = {
    "centrifuge.png^[verticalframe:12:1",
    "centrifuge_side.png",
    "centrifuge_side.png",
    "centrifuge_side.png",
    "centrifuge_side.png",
    "centrifuge_side.png",
}

local active_tiles = {
    { name = "centrifuge.png", animation = { type = "vertical_frames", length = 0.6 } },
    "centrifuge_side.png",
    "centrifuge_side.png",
    "centrifuge_side.png",
    "centrifuge_side.png",
    "centrifuge_side.png",
}

sbz_api.register_stateful_machine("sbz_chem:centrifuge", {
    description = S("Centrifuge"),
    tiles = base_tiles,
    groups = { matter = 1 },
    sounds = {
        footstep = { name = "mix_thunk_slightly_metallic", gain = 0.2, pitch = 0.5, fade = 0.0 },
        dig = { name = "mix_thunk_slightly_metallic", gain = 0.8, pitch = 1.0, fade = 0.0 },
        dug = { name = "mix_machine_dug", gain = 1.0, pitch = 0.8, fade = 0.0 },
        place = { name = "mix_metal_cabinet_hit", gain = 1.0, pitch = 1.0, fade = 0.0 },
    },
    paramtype2 = "facedir",
    allow_metadata_inventory_move = allow_metadata_inventory_move,
    allow_metadata_inventory_put = allow_metadata_inventory_put,
    input_inv = "src",
    output_inv = "dst",
    on_construct = function(pos)
        local meta = core.get_meta(pos)
        local inv = meta:get_inventory()
        inv:set_size("src", 1)
        inv:set_size("dst", 16)
        meta:set_string("formspec", build_formspec())
    end,
    after_place_node = pipeworks.after_place,
    after_dig_node = pipeworks.after_dig,
    autostate = true,
    action = centrifuge_action,
}, {
    tiles = active_tiles,
    light_source = 14,
})

do -- Centrifuge recipe scope
    local Centrifuge = "sbz_chem:centrifuge_off"
    local II = "sbz_chem:iron_ingot"
    local Ch = "sbz_power:simple_charged_field"
    local EC = "sbz_resources:emittrium_circuit"
    local CI = "sbz_chem:copper_ingot"
    local BI = "sbz_chem:bronze_ingot"
    core.register_craft({
        output = Centrifuge,
        recipe = {
            { II, II, II },
            { Ch, EC, Ch },
            { CI, BI, CI },
        },
    })
end
