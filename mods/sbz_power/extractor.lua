local S = core.get_translator("sbz_power")

-- Extractor API. Field docs: lua_ls/sbz/extractor.d.lua

local OUTPUT_INV = "main"
local DEFAULT_SECONDARY_CHANCE = 1 / 25
local DEFAULT_POWER = 10
local DEFAULT_INTERVAL = 10

-- Formspec layout (slot pitch = SLOT_SIZE + SLOT_SPACING = 1.0)
local FORM_WIDTH = 8.2
local SIDE_MARGIN = 0.2
local SLOT_SIZE = 0.8
local SLOT_SPACING = 0.2
local MIN_ROWS = 3 -- keep window height stable for small outputs

local function fail(name, msg)
    error(("register_extractor(%q): %s"):format(name, msg), 3)
end

local function is_positive_int(n)
    return type(n) == "number" and n >= 1 and n % 1 == 0
end

-- Resolve defaults and validate. `interval`/`size` are legacy fallbacks.
local function resolve_config(name, def, interval, size)
    if type(def) ~= "table" then fail(name, "def must be a table") end
    local cfg = {
        creates = def.creates,
        count = def.count or 1,
        secondary = def.secondary,
        secondary_count = def.secondary_count or 1,
        secondary_chance = def.secondary_chance or DEFAULT_SECONDARY_CHANCE,
        size = def.size or size or 1,
        interval = def.interval or interval or DEFAULT_INTERVAL,
        power = def.power or DEFAULT_POWER,
    }

    if type(cfg.creates) ~= "string" or cfg.creates == "" then
        fail(name, "def.creates must be a non-empty item name")
    end
    if not is_positive_int(cfg.count) then fail(name, "def.count must be an integer >= 1") end
    if not is_positive_int(cfg.size) then fail(name, "size must be an integer >= 1") end
    if type(cfg.interval) ~= "number" or cfg.interval <= 0 then
        fail(name, "interval must be a number > 0")
    end
    if type(cfg.power) ~= "number" or cfg.power < 0 then
        fail(name, "def.power must be a number >= 0")
    end
    if cfg.secondary ~= nil then
        if type(cfg.secondary) ~= "string" or cfg.secondary == "" then
            fail(name, "def.secondary must be a non-empty item name")
        end
        if not is_positive_int(cfg.secondary_count) then
            fail(name, "def.secondary_count must be an integer >= 1")
        end
        if type(cfg.secondary_chance) ~= "number" or cfg.secondary_chance < 0 or cfg.secondary_chance > 1 then
            fail(name, "def.secondary_chance must be between 0 and 1")
        end
    end
    return cfg
end

local function get_grid_dimensions(size)
    local pitch = SLOT_SIZE + SLOT_SPACING
    local usable_width = FORM_WIDTH - 2 * SIDE_MARGIN
    -- Maximum slots that fit across usable_width: (cols * pitch - SLOT_SPACING) <= usable_width
    local max_cols = math.max(1, math.floor((usable_width + SLOT_SPACING) / pitch))
    local cols = math.min(size, max_cols)
    local rows = math.ceil(size / cols)
    return cols, rows
end

local function build_formspec(pos, size)
    local pitch = SLOT_SIZE + SLOT_SPACING
    local cols, rows = get_grid_dimensions(size)
    local x = (FORM_WIDTH - (cols * pitch - SLOT_SPACING)) / 2
    local list_y = 1.35
    local list_bottom = list_y + math.max(rows, MIN_ROWS) * pitch - SLOT_SPACING
    local inv_label_y = list_bottom + 0.8
    local inv_y = inv_label_y + 0.2
    local height = inv_y + 4 * pitch

    return ("formspec_version[7]"
        .. "size[%.2f,%.2f]"
        .. "style_type[list;spacing=%.2f;size=%.2f]"
        .. "label[%.2f,1;Output]"
        .. "list[nodemeta:%d,%d,%d;%s;%.2f,%.2f;%d,%d;]"
        .. "label[%.2f,%.2f;Inventory]"
        .. "list[current_player;main;%.2f,%.2f;8,4;]"
        .. "listring[]"):format(
        FORM_WIDTH, height,
        SLOT_SPACING, SLOT_SIZE,
        x,
        pos.x, pos.y, pos.z, OUTPUT_INV, x, list_y, cols, rows,
        SIDE_MARGIN, inv_label_y,
        SIDE_MARGIN, inv_y
    )
end

local function roll_drop(cfg)
    if cfg.secondary and math.random() < cfg.secondary_chance then
        return ItemStack({ name = cfg.secondary, count = cfg.secondary_count })
    end
    return ItemStack({ name = cfg.creates, count = cfg.count })
end

local function spawn_particles(pos, texture)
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
        texture = texture or "blank.png",
        glow = 10,
    })
end

---Register an extractor machine. See `sbz.ExtractorDef` for the fields of `def`.
---`interval` and `size` are legacy positional fallbacks; prefer `def.interval`
---and `def.size`, which win when both are given.
function sbz_api.register_extractor(name, def, interval, size)
    local cfg = resolve_config(name, def, interval, size)

    local frame_overlay = ""
    if def.color then frame_overlay = "^(block_frame_white.png^[multiply:" .. def.color .. ")" end
    local base_tile = "extractor.png^" .. (def.texture or "blank.png") .. frame_overlay

    -- Items may register after this mod; check once everything is loaded.
    core.register_on_mods_loaded(function()
        for _, item in ipairs({ cfg.creates, cfg.secondary or false }) do
            if item and not core.registered_items[item] and not core.registered_aliases[item] then
                core.log("warning", ("[sbz_power] extractor %s: unknown item %q"):format(name, item))
            end
        end
    end)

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
            core.show_formspec(player_name, name .. "_formspec", build_formspec(pos, cfg.size))
            core.sound_play("machine_open", {
                to_player = player_name,
                gain = 1.0,
                pos = pos,
            })
        end,
        on_construct = function(pos)
            core.get_meta(pos):get_inventory():set_size(OUTPUT_INV, cfg.size)
        end,
        action = function(pos, node, meta)
            local inv = meta:get_inventory()
            local stack = roll_drop(cfg)

            -- room_for_item is all-or-nothing: a partial fit counts as full.
            if inv:room_for_item(OUTPUT_INV, stack) then
                inv:add_item(OUTPUT_INV, stack)
                spawn_particles(pos, def.particle)
            end
        end,
        power_needed = cfg.power,
        action_interval = cfg.interval,
        output_inv = OUTPUT_INV,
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

-- Fast Matter Extractor
sbz_api.register_extractor("sbz_power:fast_matter_extractor", {
    description = S("Fast Matter Extractor"),
    color = "#A86032",
    texture = "matter_dust.png",
    creates = "sbz_resources:matter_dust",
    count = 8,
    size = 4,
    power = 8,
    interval = 4,
})

do -- Fast Matter Extractor recipe scope
    local Fast_Matter_Extractor = "sbz_power:fast_matter_extractor"
    local MA = "group:annihilator_ingredient"
    local RM = "sbz_resources:reinforced_matter"
    local ME = "sbz_power:simple_matter_extractor"
    local SC = "sbz_resources:simple_circuit"
    core.register_craft({
        output = Fast_Matter_Extractor,
        recipe = {
            { SC, RM, SC },
            { RM, ME, RM },
            { SC, RM, SC },
        },
    })
end
