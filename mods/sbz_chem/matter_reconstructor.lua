local S = core.get_translator("sbz_chem")

local PEBBLES_ITEM = "sbz_resources:pebbles"
local MATTER_BLOB_ITEM = "sbz_resources:matter_blob"
local PEBBLES_PER_CYCLE = 16
local BLOBS_PER_CYCLE = 4
local CYCLE_SECONDS = 1 -- seconds between actions
local POWER_USAGE = 150

local FACE_FRAMES = 6
local FACE_OFF = "matter_reconstructor_face.png^[verticalframe:" .. FACE_FRAMES .. ":0"

sbz_api.recipe.register_craft_type({
    type = "matter_reconstructing",
    description = S("Matter Reconstructing"),
    icon = FACE_OFF,
    single = true,
})

sbz_api.recipe.register_craft({
    type = "matter_reconstructing",
    items = { PEBBLES_ITEM .. " " .. PEBBLES_PER_CYCLE },
    output = MATTER_BLOB_ITEM .. " " .. BLOBS_PER_CYCLE,
})

local function allow_metadata_inventory_put(pos, listname, index, stack, player)
    if listname == "dst" then return 0 end
    return stack:get_count()
end

local function allow_metadata_inventory_move(pos, from_list, from_index, to_list, to_index, count, player)
    if to_list == "dst" then return 0 end
    return count
end

-- Proper handling needed for actual looping of a 2-second audio clip
local active_sounds = {}
local function pos_hash(pos)
    return core.hash_node_position(pos)
end

local function start_active_sound(pos)
    local key = pos_hash(pos)

    if active_sounds[key] then return end

    local handle = core.sound_play({ name = "mix_active_hum_loop", gain = 0.1, pitch = 0.8 }, {
        pos = pos,
        gain = 0.0, -- start silent to allow fade-in
        max_hear_distance = 8.0,
        loop = true,
    })

    if handle then
        active_sounds[key] = handle
        core.sound_fade(handle, 0.5, 0.8)
    end
end

local function stop_active_sound(pos)
    local key = pos_hash(pos)
    local handle = active_sounds[key]

    if not handle then return end

    core.sound_fade(handle, -1.2, 0)

    -- Stop sound after fade finishes
    core.after(1.0, function()
        core.sound_stop(handle)
    end)

    active_sounds[key] = nil
end

sbz_api.register_stateful_machine("sbz_chem:matter_reconstructor", {
    description = S("Matter Reconstructor"),
    sounds = sbz_audio.machine(),
    info_power_consume = POWER_USAGE,
    tiles = {
        FACE_OFF,
        "matter_reconstructor_side.png",
    },
    groups = { matter = 1 },
    paramtype2 = "facedir",
    allow_metadata_inventory_move = allow_metadata_inventory_move,
    allow_metadata_inventory_put = allow_metadata_inventory_put,

    input_inv = "src",
    output_inv = "dst",
    on_construct = function(pos)
        local meta = core.get_meta(pos)
        local inv = meta:get_inventory()
        inv:set_size("src", 4)
        inv:set_size("dst", 4)

        meta:set_string(
            "formspec",
            formspec_ast.ast_to_formspec({
                formspec_version = 7,
                {
                    type = "size",
                    h = 9,
                    w = 8.2,
                },
                {
                    type = "style_type",
                    props = {
                        size = ".8",
                        spacing = ".2",
                    },
                    selectors = {
                        "list",
                    },
                },
                {
                    type = "list",
                    h = 4,
                    inventory_location = "current_player",
                    list_name = "main",
                    w = 8,
                    x = 0.2,
                    y = 5,
                },
                {
                    type = "list",
                    h = 2,
                    inventory_location = "context",
                    list_name = "src",
                    w = 2,
                    x = 1.5,
                    y = 1,
                },
                {
                    type = "listring",
                },
                {
                    type = "list",
                    h = 2,
                    inventory_location = "context",
                    list_name = "dst",
                    w = 2,
                    x = 4.5,
                    y = 1,
                },
                {
                    type = "listring",
                    inventory_location = "current_player",
                    list_name = "main",
                },
                {
                    type = "listring",
                    inventory_location = "context",
                    list_name = "dst",
                },
            }) or ""
        )
    end,
    after_place_node = pipeworks.after_place,
    after_dig_node = function(pos, oldnode, oldmetadata, digger)
        stop_active_sound(pos)
        return pipeworks.after_dig(pos)
    end,
    autostate = true,
    action = function(pos, _, meta, supply, demand)
        local inv = meta:get_inventory()

        if demand + POWER_USAGE > supply then
            meta:set_string("infotext", S("Not enough power"))
            stop_active_sound(pos)
            return POWER_USAGE, false
        end

        local src = inv:get_list("src") or {}
        local out, _, decremented, index = sbz_api.recipe.resolve_single_craft(src, "matter_reconstructing", true)
        if out == nil or not index then
            meta:set_string("infotext", S("Invalid/no recipe"))
            meta:set_int("progress", 0)
            stop_active_sound(pos)
            return 0
        end

        if not inv:room_for_item("dst", out) then
            meta:set_string("infotext", S("Full"))
            stop_active_sound(pos)
            return 0
        end

        local progress = meta:get_int("progress") + 1
        if progress < CYCLE_SECONDS then
            meta:set_int("progress", progress)
            meta:set_string("infotext", S("Reconstructing... (@1/@2)", progress, CYCLE_SECONDS))
            start_active_sound(pos)
            return POWER_USAGE
        end

        meta:set_int("progress", 0)
        meta:set_string("infotext", S("Reconstructing..."))

        local input = inv:get_stack("src", index)
        input:set_count(input:get_count() - decremented)
        inv:set_stack("src", index, input)
        inv:add_item("dst", out)

        start_active_sound(pos)
        core.sound_play({ name = "mix_crystallization_effect", pitch = 1.2 }, { pos = pos, max_hear_distance = 8 })
        return POWER_USAGE
    end,
}, {
    tiles = {
        -- Placeholder: active animation not set up yet
        {
            name = "matter_reconstructor_face.png",
            animation = { type = "vertical_frames", aspect_w = 16, aspect_h = 16, length = 0.5 },
        },
        "matter_reconstructor_side.png",
    },
    light_source = 14,
})

do -- Matter Reconstructor recipe scope
    local Matter_Reconstructor = "sbz_chem:matter_reconstructor"
    local Ph = "sbz_resources:phlogiston"
    local An = "sbz_meteorites:antineutronium"
    local RM = "sbz_resources:reinforced_matter"
    local Ne = "sbz_meteorites:neutronium"
    local DO = "sbz_planets:dwarf_orb_ore"
    local TB = "sbz_chem:titanium_block"
    core.register_craft({
        output = Matter_Reconstructor,
        recipe = {
            { Ph, An, Ph },
            { RM, Ne, RM },
            { DO, TB, DO },
        },
    })
end
