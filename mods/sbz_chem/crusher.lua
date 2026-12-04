local S = core.get_translator("sbz_chem")

local POWER_REQUIRED = 5
local EMPTY_CELL = "sbz_chem:empty_fluid_cell"
local WATER_CELL = "sbz_chem:water_fluid_cell"

--stylua: ignore
local CRUSHER_GUI = formspec_ast.ast_to_formspec({
    formspec_version = 7,
    { type = "size", w = 8.2, h = 9},
    {
        type = "style_type",
        props = { size = ".8", spacing = ".2" },
        selectors = { "list" },
    },
    { type = "list",     inventory_location = "context",        list_name = "output", w = 4, h = 4, x = 3.5, y = 0.5 },
    { type = "list",     inventory_location = "context",        list_name = "input",  w = 1, h = 1, x = 1,   y = 2   },
    { type = "list",     inventory_location = "current_player", list_name = "main",   w = 8, h = 4, x = 0.2, y = 5   },
    { type = "listring", inventory_location = "current_player", list_name = "main"   },
    { type = "listring", inventory_location = "context",        list_name = "input"  },
    { type = "listring", inventory_location = "current_player", list_name = "main"   },
    { type = "listring", inventory_location = "context",        list_name = "output" },
    { type = "listring", inventory_location = "current_player", list_name = "main"   },
})

local try_consolidate_pebbles = _sbz_chem.try_consolidate_pebbles

sbz_api.recipe.register_craft_type({
    type = "crushing",
    description = S("Crushing"),
    icon = "crusher_top.png^[verticalframe:4:1",
    single = true,
})

for k, v in pairs(sbz_api.crusher_drops) do
    sbz_api.recipe.register_craft({
        output = v,
        type = "crushing",
        items = {
            "sbz_resources:pebbles",
        },
    })
end

-- Convert enhanced rock to enhanced pebbles
-- TODO: At some point this should also unleash radiation.
--   the idea is that you can radiate more efficiently by
--   doing so while the item is its larger version.
--   so there should be an extra difficulty as a trade-off.
sbz_api.recipe.register_craft({
    output = "sbz_resources:enhanced_pebbles 2",
    type = "crushing",
    items = {
        "sbz_resources:enhanced_rock",
    },
})

for k, v in pairs(sbz_api.crusher_drops_enhanced) do
    sbz_api.recipe.register_craft({
        output = v,
        type = "crushing",
        items = {
            "sbz_resources:enhanced_pebbles",
        },
    })
end

-- stone -> 2 gravel
-- gravel -> 2 sand
-- centrifuging sand: 90% chance of 4 Silicon, 10% chance of 1 gold
sbz_api.recipe.register_craft({
    output = "sbz_resources:gravel 2",
    type = "crushing",
    items = {
        "sbz_resources:stone",
    },
})

sbz_api.recipe.register_craft({
    output = "sbz_resources:sand 2",
    type = "crushing",
    items = {
        "sbz_resources:gravel",
    },
})

sbz_api.recipe.register_craft({
    output = "sbz_resources:dust 2",
    type = "crushing",
    items = {
        "sbz_resources:sand",
    },
})

local function resolve_crusher_input(stack)
    if not stack or stack:is_empty() then return nil end
    local out, _, decremented = sbz_api.recipe.resolve_single_craft(stack, "crushing", false)
    if out == nil then return nil end
    return {
        source_name = stack:get_name(),
        output = out,
        decremented = decremented or 1,
    }
end

local function collect_outputs(resolved)
    local stacks = {}
    if type(resolved.output) == "table" then
        for _, entry in ipairs(resolved.output) do
            if type(entry) == "table" and entry.item then
                local chance = entry.chance or 1
                if math.random() <= chance then table.insert(stacks, ItemStack(entry.item)) end
            elseif entry then
                table.insert(stacks, ItemStack(entry))
            end
        end
    elseif resolved.output then
        table.insert(stacks, ItemStack(resolved.output))
    end
    return stacks
end

-- Add all stacks or none; restore the list on failure.
local function try_add_all(inv, listname, stacks)
    local snapshot = {}
    for i = 1, inv:get_size(listname) do
        snapshot[i] = inv:get_stack(listname, i)
    end

    for _, stack in ipairs(stacks) do
        if not inv:room_for_item(listname, stack) then
            for i, prev in ipairs(snapshot) do
                inv:set_stack(listname, i, prev)
            end
            return false
        end
        inv:add_item(listname, stack)
    end

    return true
end

-- Swap an empty fluid cell in the output for a water cell.
local function fill_cell(inv, pos)
    if not inv:contains_item("output", EMPTY_CELL) then return end
    inv:remove_item("output", EMPTY_CELL)
    if inv:room_for_item("output", WATER_CELL) then
        inv:add_item("output", WATER_CELL)
    else
        core.add_item(pos, WATER_CELL)
    end
end

local function crusher_action(pos, _, meta, supply, demand)
    local inv = meta:get_inventory()
    local src_stack = inv:get_stack("input", 1)
    local resolved = resolve_crusher_input(src_stack)

    if not resolved then
        meta:set_string("infotext", S("Inactive"))
        return 0
    end

    if demand + POWER_REQUIRED > supply then
        meta:set_string("infotext", S("Not enough power"))
        return POWER_REQUIRED, false
    end

    if not try_add_all(inv, "output", collect_outputs(resolved)) then
        meta:set_string("infotext", S("Output inventory full"))
        return 0
    end

    -- Convert overflowing pebbles to gravel
    try_consolidate_pebbles(inv, "output")

    src_stack:set_count(src_stack:get_count() - resolved.decremented)
    inv:set_stack("input", 1, src_stack)

    if resolved.source_name == "sbz_resources:pebbles" then fill_cell(inv, pos) end

    meta:set_string("infotext", S("Crushing..."))
    core.sound_play({ name = "mix_crusher_loop_extra" }, { pos = pos, max_hear_distance = 8, gain = 0.8, fade = 4.0 })

    return POWER_REQUIRED
end

sbz_api.register_stateful_machine("sbz_chem:crusher", {
    description = S("Crusher"),
    tiles = {
        "crusher_top.png^[verticalframe:4:1",
        "crusher_side.png",
    },
    groups = { matter = 1 },
    sounds = sbz_audio.machine(),
    paramtype2 = "facedir",

    on_construct = function(pos)
        local meta = core.get_meta(pos)
        local inv = meta:get_inventory()
        inv:set_size("input", 1)
        inv:set_size("output", 16)

        meta:set_string("formspec", CRUSHER_GUI)
    end,
    info_power_consume = POWER_REQUIRED,
    autostate = true,
    action = crusher_action,
    input_inv = "input",
    output_inv = "output",
}, {
    tiles = {
        { name = "crusher_top.png", animation = { type = "vertical_frames", length = 0.5 } },
        "crusher_side.png",
    },
    light_source = 3,
})

do -- Crusher recipe scope
    local Crusher = "sbz_chem:crusher"
    local RM = "sbz_resources:reinforced_matter"
    local MP = "sbz_resources:matter_plate"
    local MB = "sbz_resources:matter_blob"
    local RC = "sbz_resources:retaining_circuit"
    local SC = "sbz_resources:simple_circuit"
    core.register_craft({
        output = Crusher,
        recipe = {
            { RM, MP, RM },
            { MB, SC, MB },
            { MB, RC, MB },
        },
    })
end
