-- This source code file dynamically creates the UI element for the CNC machine,
-- along with setting the machine's definition and specifying its recipe.

local S = core.get_translator("sbz_decor")

-- Each entry describes one shape the CNC can produce from a source node.
-- `suffix` is appended to the source node's itemstring for the output
-- itemstring. `yield` is how many of that shape one source node produces.
-- Added `byproduct` and `byproduct_count` fields to match the comments.
local options = {
    { suffix = "_slab", yield = 2 },
    { suffix = "_stair", yield = 1, byproduct = "_step", byproduct_count = 1 },
    { suffix = "_half_stair", yield = 2, byproduct = "_step", byproduct_count = 1 },
    { suffix = "_corner", yield = 1, byproduct = "_half_stair", byproduct_count = 1 },
    { suffix = "_notched", yield = 1, byproduct = "_clump", byproduct_count = 1 },
    { suffix = "_hinge", yield = 2 },
    { suffix = "_checkered", yield = 2 },
    { suffix = "_sconce", yield = 2 },
    { suffix = "_step", yield = 4 },
    { suffix = "_boot", yield = 2, byproduct = "_step", byproduct_count = 1 },
    { suffix = "_cubby", yield = 1, byproduct = "_boot", byproduct_count = 1 },
    { suffix = "_clump", yield = 8 },
    { suffix = "_hateful_bow", yield = 4 },
    { suffix = "_hedgehog", yield = 2 },
    { suffix = "_triple_diagonal", yield = 2, byproduct = "_step", byproduct_count = 1 },
    { suffix = "_triple_notched", yield = 1, byproduct = "_triple_diagonal", byproduct_count = 1 },
    { suffix = "_triagonal", yield = 4 },
    { suffix = "_triagonally_notched", yield = 1, byproduct = "_triagonal", byproduct_count = 1 },
    { suffix = "_lefty", yield = 2 },
    { suffix = "_righty", yield = 2 },
    { suffix = "_rabbit", yield = 1, byproduct = "_hateful_bow", byproduct_count = 1 },
}

-- Lookup table so byproducts go to the slot where that item normally lives.
local option_index = {}

for i, option in ipairs(options) do
    option_index[option.suffix] = i
end

-- What each cut sub-block can be further cut into, keyed by shape name
-- (suffix minus the leading "_"). Same entry shape as `options`; byproducts
-- land in their normal slot, just like cutting a full/base block.
local SUB_CUTS = {
    corner = {
        { suffix = "_clump", yield = 5 },
        { suffix = "_step", yield = 2, byproduct = "_clump", byproduct_count = 1 },
        { suffix = "_hateful_bow", yield = 2, byproduct = "_clump", byproduct_count = 1 },
        { suffix = "_slab", yield = 1, byproduct = "_clump", byproduct_count = 1 },
        { suffix = "_lefty", yield = 1, byproduct = "_clump", byproduct_count = 1 },
        { suffix = "_righty", yield = 1, byproduct = "_clump", byproduct_count = 1 },
        { suffix = "_half_stair", yield = 1, byproduct = "_step", byproduct_count = 1 },
        { suffix = "_boot", yield = 1, byproduct = "_hateful_bow", byproduct_count = 1 },
        { suffix = "_triagonal", yield = 1, byproduct = "_half_stair", byproduct_count = 1 },
    },
    cubby = {
        { suffix = "_clump", yield = 5 },
        { suffix = "_step", yield = 2, byproduct = "_clump", byproduct_count = 1 },
        { suffix = "_half_stair", yield = 1, byproduct = "_step", byproduct_count = 1 },
        { suffix = "_hinge", yield = 1, byproduct = "_clump", byproduct_count = 1 },
        { suffix = "_boot", yield = 1, byproduct = "_step", byproduct_count = 1 },
        { suffix = "_hateful_bow", yield = 1, byproduct = "_half_stair", byproduct_count = 1 },
        { suffix = "_lefty", yield = 1, byproduct = "_clump", byproduct_count = 1 },
        { suffix = "_righty", yield = 1, byproduct = "_clump", byproduct_count = 1 },
    },
    rabbit = {
        { suffix = "_clump", yield = 6 },
        { suffix = "_hateful_bow", yield = 3 },
        { suffix = "_triagonal", yield = 2, byproduct = "_hateful_bow", byproduct_count = 1 },
        { suffix = "_step", yield = 2, byproduct = "_hateful_bow", byproduct_count = 1 },
        { suffix = "_half_stair", yield = 2 },
        { suffix = "_boot", yield = 2 },
        { suffix = "_slab", yield = 1, byproduct = "_hateful_bow", byproduct_count = 1 },
        { suffix = "_triple_diagonal", yield = 1, byproduct = "_half_stair", byproduct_count = 1 },
    },
    stair = {
        { suffix = "_clump", yield = 6 },
        { suffix = "_step", yield = 3 },
        { suffix = "_half_stair", yield = 2 },
        { suffix = "_hateful_bow", yield = 2, byproduct = "_step", byproduct_count = 1 },
        { suffix = "_boot", yield = 2 },
        { suffix = "_triple_diagonal", yield = 2 },
        { suffix = "_triagonal", yield = 2, byproduct = "_step", byproduct_count = 1 },
    },
    notched = {
        { suffix = "_clump", yield = 7 },
        { suffix = "_hateful_bow", yield = 3, byproduct = "_clump", byproduct_count = 1 },
        { suffix = "_triagonal", yield = 3, byproduct = "_clump", byproduct_count = 1 },
        { suffix = "_step", yield = 3, byproduct = "_clump", byproduct_count = 1 },
        { suffix = "_half_stair", yield = 2, byproduct = "_clump", byproduct_count = 1 },
        { suffix = "_triple_diagonal", yield = 2, byproduct = "_clump", byproduct_count = 1 },
        { suffix = "_slab", yield = 1, byproduct = "_half_stair", byproduct_count = 1 },
    },
    hedgehog = {
        { suffix = "_clump", yield = 4 },
        { suffix = "_hateful_bow", yield = 1, byproduct = "_step", byproduct_count = 1 },
        { suffix = "_step", yield = 1, byproduct = "_hateful_bow", byproduct_count = 1 },
        { suffix = "_triple_diagonal", yield = 1, byproduct = "_clump", byproduct_count = 1 },
        { suffix = "_half_stair", yield = 1, byproduct = "_clump", byproduct_count = 1 },
    },
    boot = {
        { suffix = "_clump", yield = 3 },
        { suffix = "_step", yield = 1, byproduct = "_clump", byproduct_count = 1 },
        { suffix = "_hateful_bow", yield = 1, byproduct = "_clump", byproduct_count = 1 },
        { suffix = "_triagonal", yield = 1, byproduct = "_clump", byproduct_count = 1 },
    },
    sconce = {
        { suffix = "_clump", yield = 4 },
        { suffix = "_half_stair", yield = 1, byproduct = "_clump", byproduct_count = 1 },
        { suffix = "_hateful_bow", yield = 1, byproduct = "_step", byproduct_count = 1 },
        { suffix = "_step", yield = 1, byproduct = "_hateful_bow", byproduct_count = 1 },
    },
    hinge = {
        { suffix = "_clump", yield = 4 },
        { suffix = "_step", yield = 2 },
        { suffix = "_hateful_bow", yield = 2 },
        { suffix = "_boot", yield = 1, byproduct = "_clump", byproduct_count = 1 },
    },
    slab = {
        { suffix = "_clump", yield = 4 },
        { suffix = "_step", yield = 2 },
        { suffix = "_hateful_bow", yield = 2 },
        { suffix = "_half_stair", yield = 1, byproduct = "_clump", byproduct_count = 1 },
    },
    triagonally_notched = {
        { suffix = "_clump", yield = 6 },
        { suffix = "_step", yield = 3 },
        { suffix = "_half_stair", yield = 2 },
        { suffix = "_boot", yield = 2 },
    },
    lefty = {
        { suffix = "_clump", yield = 4 },
        { suffix = "_step", yield = 2 },
        { suffix = "_hateful_bow", yield = 2 },
        { suffix = "_triagonal", yield = 1, byproduct = "_step", byproduct_count = 1 },
    },
    righty = {
        { suffix = "_clump", yield = 4 },
        { suffix = "_step", yield = 2 },
        { suffix = "_hateful_bow", yield = 2 },
        { suffix = "_triagonal", yield = 1, byproduct = "_step", byproduct_count = 1 },
    },
    triple_notched = {
        { suffix = "_half_stair", yield = 1, byproduct = "_hateful_bow", byproduct_count = 1 },
        { suffix = "_boot", yield = 1, byproduct = "_hateful_bow", byproduct_count = 1 },
        { suffix = "_triple_diagonal", yield = 1, byproduct = "_step", byproduct_count = 1 },
        { suffix = "_step", yield = 1, byproduct = "_triple_diagonal", byproduct_count = 1 },
    },
    half_stair = {
        { suffix = "_clump", yield = 3 },
        { suffix = "_step", yield = 1, byproduct = "_clump", byproduct_count = 1 },
        { suffix = "_hateful_bow", yield = 1, byproduct = "_clump", byproduct_count = 1 },
    },
    checkered = {
        { suffix = "_clump", yield = 4 },
        { suffix = "_hateful_bow", yield = 2 },
        { suffix = "_triple_diagonal", yield = 1, byproduct = "_clump", byproduct_count = 1 },
    },
    triple_diagonal = {
        { suffix = "_clump", yield = 3 },
        { suffix = "_hateful_bow", yield = 1, byproduct = "_clump", byproduct_count = 1 },
    },
    triagonal = {
        { suffix = "_clump", yield = 2 },
    },
    hateful_bow = {
        { suffix = "_clump", yield = 2 },
    },
    step = {
        { suffix = "_clump", yield = 2 },
    },
}

local function build_by_suffix(list)
    local t = {}
    for _, entry in ipairs(list) do
        t[entry.suffix] = entry
    end
    return t
end

local OPTIONS_BY_SUFFIX = build_by_suffix(options)

local SUB_CUTS_BY_SUFFIX = {}
for shape, list in pairs(SUB_CUTS) do
    SUB_CUTS_BY_SUFFIX[shape] = build_by_suffix(list)
end

-- Given a src itemstring, returns:
--   active_by_suffix: suffix -> {suffix, yield, byproduct, byproduct_count}
--                      describing what this item can be cut into
--                      (nil if it's not a recognized cuttable shape at all)
--   base_name: the underlying base-block name to build output itemstrings from
local function resolve_source(src_name)
    if src_name == "" then return nil, nil end

    for _, option in ipairs(options) do
        local shape = option.suffix:sub(2) -- strip leading "_"
        if core.get_item_group(src_name, shape) == 1 then
            local suffix = "_" .. shape
            local base_name = src_name:sub(1, #src_name - #suffix)
            return SUB_CUTS_BY_SUFFIX[shape], base_name
        end
    end

    -- Not a recognized sub-block shape; treat it as a full/base block.
    return OPTIONS_BY_SUFFIX, src_name
end

-- Resolves what slot `index` currently represents, based on whatever is
-- sitting in the src slot right now. Mirrors the logic in make_formspec,
-- used by the take handlers so consumption/byproducts match what's shown.
local function resolve_slot_option(meta, index)
    local inv = meta:get_inventory()
    local active_by_suffix, base_name = resolve_source(inv:get_stack("src", 1):get_name())
    local slot_suffix = options[index] and options[index].suffix

    if not (active_by_suffix and slot_suffix) then return nil, nil end

    return active_by_suffix[slot_suffix], base_name
end

--------------------------------------------------------------------------
-- Layout math
--------------------------------------------------------------------------

-- real-coordinate list[] positions slots 1 unit apart plus this gap between them (engine default).
local LIST_SLOT_SPACING = 0.25

-- The delineating gap between the output grid and the player's own inventory.
local ROW_SPACING = 0.5

-- Inset applied to all four sides of the window, in slot units.
local WINDOW_MARGIN = 0.3

local PLAYER_COLS, PLAYER_ROWS = 8, 4

-- Width/height, in slot units, of a rect that is `n` slots wide/tall,
-- accounting for LIST_SLOT_SPACING.
local function span(n)
    return n + (n - 1) * LIST_SLOT_SPACING
end

local function rect_right(rect)
    return rect.x + span(rect.cols or rect.w)
end

local function rect_bottom(rect)
    return rect.y + span(rect.rows or rect.h)
end

-- Row layout for the staircase-shaped choices grid: each row starts one
-- slot further left than the one above, until it hits the margin.
local function choice_row_geometry(row_index)
    local x = WINDOW_MARGIN + math.max(0, span(2 - row_index) + LIST_SLOT_SPACING)
    local y = WINDOW_MARGIN + row_index * (1 + LIST_SLOT_SPACING)
    local max_cols = math.min(6 + row_index, PLAYER_COLS)
    return x, y, max_cols
end

-- Splits `count` slots into as many staircase rows as needed.
local function build_choice_rows(count)
    local rows = {}
    local remaining = count
    local row_index = 0
    while remaining > 0 do
        local x, y, max_cols = choice_row_geometry(row_index)
        local cols = math.min(remaining, max_cols)
        rows[#rows + 1] = {
            x = x,
            y = y,
            cols = cols,
            rows = 1,
            start_index = count - remaining,
        }
        remaining = remaining - cols
        row_index = row_index + 1
    end
    return rows
end

-- Builds the LAYOUT table, currently with slots for all unique 2x2x2 shapes
-- but able to grow or shrink with the amount of output slots if it changes.
-- The player inventory region appears below the input and output slots.
--[[
┌─────────────────────────────────────────────────┐
│                                                 │
│ ┌───┐       ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ │
│ │ S │   🞂   │   │ │   │ │   │ │   │ │   │ │   │ │
│ └───┘       └───┘ └───┘ └───┘ └───┘ └───┘ └───┘ │
│       ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ │
│   ▼   │   │ │   │ │   │ │   │ │   │ │   │ │   │ │
│       └───┘ └───┘ └───┘ └───┘ └───┘ └───┘ └───┘ │
│ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ │
│ │   │ │   │ │   │ │   │ │   │ │   │ │   │ │   │ │
│ └───┘ └───┘ └───┘ └───┘ └───┘ └───┘ └───┘ └───┘ │
│                                                 │
│ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ │
│ │   │ │   │ │   │ │   │ │   │ │   │ │   │ │   │ │
│ └───┘ └───┘ └───┘ └───┘ └───┘ └───┘ └───┘ └───┘ │
│ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ │
│ │   │ │   │ │   │ │   │ │   │ │   │ │   │ │   │ │
│ └───┘ └───┘ └───┘ └───┘ └───┘ └───┘ └───┘ └───┘ │
│ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ │
│ │   │ │   │ │   │ │   │ │   │ │   │ │   │ │   │ │
│ └───┘ └───┘ └───┘ └───┘ └───┘ └───┘ └───┘ └───┘ │
│ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ ┌───┐ │
│ │   │ │   │ │   │ │   │ │   │ │   │ │   │ │   │ │
│ └───┘ └───┘ └───┘ └───┘ └───┘ └───┘ └───┘ └───┘ │
│                                                 │
└─────────────────────────────────────────────────┘
]]
local function build_layout()
    local src_slot = { x = WINDOW_MARGIN, y = WINDOW_MARGIN, w = 1, h = 1 }

    -- Decorative arrows showing the src -> choices flow (right, then down).
    local arrow = { x = WINDOW_MARGIN + span(1) + LIST_SLOT_SPACING, y = WINDOW_MARGIN, w = 1, h = 1 }
    local arrow2 = { x = WINDOW_MARGIN, y = WINDOW_MARGIN + span(1) + LIST_SLOT_SPACING, w = 1, h = 1 }

    local choice_rows = build_choice_rows(#options)

    local content_bottom = rect_bottom(src_slot)
    for _, row in ipairs(choice_rows) do
        content_bottom = math.max(content_bottom, rect_bottom(row))
    end

    return {
        src_slot = src_slot,
        arrow = arrow,
        arrow2 = arrow2,
        choice_rows = choice_rows,
        player_inv = {
            x = WINDOW_MARGIN,
            y = content_bottom + ROW_SPACING,
            cols = PLAYER_COLS,
            rows = PLAYER_ROWS,
        },
    }
end

local LAYOUT = build_layout()

-- Smallest window that fits every rect in `layout`, plus `margin`.
local function compute_window_size(layout, margin)
    local max_x, max_y = 0, 0
    for _, rect in pairs(layout) do
        if rect.x then
            -- a single rect
            max_x = math.max(max_x, rect_right(rect))
            max_y = math.max(max_y, rect_bottom(rect))
        else
            -- a list of rects (choice_rows)
            for _, sub_rect in ipairs(rect) do
                max_x = math.max(max_x, rect_right(sub_rect))
                max_y = math.max(max_y, rect_bottom(sub_rect))
            end
        end
    end
    return max_x + margin, max_y + margin
end

--------------------------------------------------------------------------
-- Formspec helpers
--------------------------------------------------------------------------
local fs = {}

function fs.version(v)
    return string.format("formspec_version[%d]", v)
end

function fs.size(w, h)
    return string.format("size[%g,%g]", w, h)
end

-- Puts every element declared after this into the real-coordinate system,
-- where 1 unit = 1 rendered slot pitch (LIST_SLOT_SPACING aside).
function fs.real_coordinates(enabled)
    return string.format("real_coordinates[%s]", tostring(enabled))
end

function fs.item_image(pos, itemname)
    return string.format("item_image[%g,%g;%g,%g;%s]", pos.x, pos.y, pos.w, pos.h, itemname)
end

-- location: "context" or "current_player". start_index: 0-based, optional.
function fs.list(location, listname, rect, start_index)
    local cols = rect.cols or rect.w
    local rows = rect.rows or rect.h
    if start_index then
        return string.format("list[%s;%s;%g,%g;%g,%g;%d]", location, listname, rect.x, rect.y, cols, rows, start_index)
    else
        return string.format("list[%s;%s;%g,%g;%g,%g]", location, listname, rect.x, rect.y, cols, rows)
    end
end

-- Items shift-clicked in one ring member are sent to the next list in the ring.
function fs.listring(location, listname)
    return string.format("listring[%s;%s]", location, listname)
end

function fs.build_listring_chain(entries)
    local elements = {}
    for _, entry in ipairs(entries) do
        elements[#elements + 1] = fs.listring(entry[1], entry[2])
    end
    return table.concat(elements, "\n")
end

function fs.image(pos, texture_name)
    return string.format("image[%g,%g;%g,%g;%s]", pos.x, pos.y, pos.w, pos.h, texture_name)
end

--------------------------------------------------------------------------
-- Formspec assembly
--------------------------------------------------------------------------
local function make_formspec(meta)
    local inv = meta:get_inventory()
    local src = inv:get_stack("src", 1)
    local src_name = src:get_name()

    -- Populate the choices grid, blending pending byproducts and fresh yields
    local active_by_suffix, base_name = resolve_source(src_name)

    for i, option in ipairs(options) do
        local bp_name = meta:get_string("bp_name_" .. i)
        local bp_count = meta:get_int("bp_count_" .. i)

        local active = active_by_suffix and active_by_suffix[option.suffix]
        local out_name = ""
        local out_count = 0

        -- Calculate potential fresh yield first
        if active and ItemStack(base_name .. option.suffix):is_known() then
            out_name = base_name .. option.suffix
            out_count = src:get_count() * active.yield
        end

        -- Layer the banked byproduct on top
        if bp_name ~= "" and bp_count > 0 then
            if out_name == bp_name then
                -- Same item, add banked amount to fresh yield
                out_count = out_count + bp_count
            else
                -- Different item (or no fresh yield), banked byproduct completely overrides the slot
                out_name = bp_name
                out_count = bp_count
            end
        end

        if out_name ~= "" and out_count > 0 then
            local max_stack = ItemStack(out_name):get_stack_max()
            out_count = math.min(out_count, max_stack)
            inv:set_stack("choices", i, out_name .. " " .. out_count)
        else
            inv:set_stack("choices", i, "")
        end
    end

    -- Shift-clicking cycles through: player inventory <-> src, and choices -> player inventory.
    local listring_chain = fs.build_listring_chain({
        { "current_player", "main" },
        { "context", "src" },
        { "current_player", "main" },
        { "context", "choices" },
        { "current_player", "main" },
    })

    local window_w, window_h = compute_window_size(LAYOUT, WINDOW_MARGIN)

    local choice_lists = {}
    for _, row in ipairs(LAYOUT.choice_rows) do
        choice_lists[#choice_lists + 1] = fs.list("context", "choices", row, row.start_index)
    end

    local formspec = table.concat({
        fs.version(7),
        fs.size(window_w, window_h),
        fs.real_coordinates(true),

        -- Only show the hint image if nothing is in the input slot
        src:is_empty() and fs.item_image(LAYOUT.src_slot, "unifieddyes:airlike_antiblock") or "",

        fs.list("context", "src", LAYOUT.src_slot),

        fs.image(LAYOUT.arrow, "prev_icon.png^[transformR180^[contrast:0:-110"),
        fs.image(LAYOUT.arrow2, "prev_icon.png^[transformR90^[contrast:0:-110"),

        table.concat(choice_lists, "\n"),

        listring_chain,

        fs.list("current_player", "main", LAYOUT.player_inv),
    }, "\n")

    meta:set_string("formspec", formspec)
end

--------------------------------------------------------------------------
-- CNC Node Definition
--------------------------------------------------------------------------

local cost = 100

sbz_api.register_machine("sbz_decor:cnc", {
    _after_dig_drop = false,
    description = S("CNC Machine"),
    info = S("Use it to cut stairs/slabs out of nodes."),
    tiles = { "cnc_top.png", "cnc_top.png", "cnc_side.png" },
    inner_tiles = {
        "cnc_inner_side_y.png",
        "cnc_inner_side_y.png",
        "cnc_inner_side_x.png",
        "cnc_inner_side_x.png",
        "cnc_inner_side_z.png",
        "cnc_inner_side_z.png",
    },
    groups = { matter = 1 },
    sounds = sbz_audio.machine(),
    input_inv = "src",
    output_inv = "choices",
    action = function(pos, node, meta, supply, demand)
        if supply < (demand + cost) then
            meta:set_int("is_powered", 0)
            meta:set_string("infotext", S("Not enough power. Requires: @1", cost))
            return cost
        else
            meta:set_int("is_powered", 1)
            meta:set_string("infotext", S("Running (@1)", sbz_api.format_power(cost)))
            core.sound_play({ name = "sbz_cnc_hum" }, { pos = pos, max_hear_distance = 8, fade = 4.0 })
            return cost
        end
    end,
    on_construct = function(pos)
        local meta = core.get_meta(pos)
        local inv = meta:get_inventory()
        inv:set_size("src", 1)
        inv:set_size("choices", #options)
        meta:set_int("is_powered", 0)
        make_formspec(meta)
    end,

    -- Handle dropping internal contents properly when successfully broken
    after_dig_node = function(pos, oldnode, oldmetadata, digger)
        local drops = {}

        -- Extract unprocessed items in 'src' inventory list
        if oldmetadata and oldmetadata.inventory and oldmetadata.inventory.src then
            for _, itemstring in ipairs(oldmetadata.inventory.src) do
                local stack = ItemStack(itemstring)
                if not stack:is_empty() then table.insert(drops, stack) end
            end
        end

        -- Extract banked byproducts hidden in custom metadata fields
        if oldmetadata and oldmetadata.fields then
            for i = 1, #options do
                local bp_name = oldmetadata.fields["bp_name_" .. i]
                local bp_count_str = oldmetadata.fields["bp_count_" .. i]

                if bp_name and bp_name ~= "" and bp_count_str then
                    local bp_count = tonumber(bp_count_str) or 0
                    if bp_count > 0 then table.insert(drops, ItemStack(bp_name .. " " .. bp_count)) end
                end
            end
        end

        -- Attempt direct transfer to player inventory, drop remainder on the ground
        local player_inv = (digger and digger:is_player()) and digger:get_inventory()

        for _, stack in ipairs(drops) do
            local leftover = stack
            if player_inv then leftover = player_inv:add_item("main", stack) end
            if not leftover:is_empty() then core.add_item(pos, leftover) end
        end
    end,

    allow_metadata_inventory_move = function(pos, from_list, from_index, to_list, to_index, count, player)
        return 0
    end,

    allow_metadata_inventory_put = function(pos, listname, index, stack, player)
        -- Prevent unauthorized insertion in protected areas
        local player_name = player and player:get_player_name() or ""
        if core.is_protected(pos, player_name) then
            core.record_protection_violation(pos, player_name)
            return 0
        end

        if listname == "src" and core.get_item_group(stack:get_name(), "cnc") == 1 then return stack:get_count() end
        return 0
    end,

    on_metadata_inventory_put = function(pos)
        make_formspec(core.get_meta(pos))
    end,

    on_metadata_inventory_move = function(pos)
        make_formspec(core.get_meta(pos))
    end,

    allow_metadata_inventory_take = function(pos, listname, index, stack, player)
        -- Prevent unauthorized extraction in protected areas (theft)
        local player_name = player and player:get_player_name() or ""
        if core.is_protected(pos, player_name) then
            core.record_protection_violation(pos, player_name)
            return 0
        end

        local meta = core.get_meta(pos)
        if meta:get_int("is_powered") == 0 then
            if player and player:is_player() then
                core.sound_play({ name = "gen_error_fart" })
                core.chat_send_player(
                    player_name,
                    S("The CNC machine requires @1 of power.", sbz_api.format_power(cost))
                )
            end
            return 0
        end

        if stack:is_known() == false then return 0 end

        if listname == "choices" then
            local inv = meta:get_inventory()

            local bp_name = meta:get_string("bp_name_" .. index)
            local bp_count = meta:get_int("bp_count_" .. index)

            local requested = stack:get_count()
            local needed_from_src = requested

            -- Fulfill from banked byproduct first, if applicable
            if bp_name ~= "" and bp_count > 0 and bp_name == stack:get_name() then
                needed_from_src = math.max(0, requested - bp_count)
            end

            if needed_from_src > 0 then
                local srcstack = inv:get_stack("src", 1)
                local option = resolve_slot_option(meta, index)

                if option then
                    local src_cost = needed_from_src
                    if option.yield > 1 then src_cost = math.ceil(needed_from_src / option.yield) end

                    if srcstack:get_count() < src_cost then return 0 end
                else
                    return 0
                end
            end
        end

        return stack:get_count()
    end,

    -- State Mutation happens here
    on_metadata_inventory_take = function(pos, listname, index, stack, player)
        local meta = core.get_meta(pos)
        local inv = meta:get_inventory()

        if listname == "choices" then
            local bp_name = meta:get_string("bp_name_" .. index)
            local bp_count = meta:get_int("bp_count_" .. index)

            local requested = stack:get_count()
            local needed_from_src = requested
            local used_bp = 0

            -- Debit from the banked byproduct first
            if bp_name ~= "" and bp_count > 0 and bp_name == stack:get_name() then
                used_bp = math.min(requested, bp_count)
                needed_from_src = requested - used_bp

                local remaining_bp = bp_count - used_bp
                if remaining_bp > 0 then
                    meta:set_int("bp_count_" .. index, remaining_bp)
                else
                    meta:set_string("bp_name_" .. index, "")
                    meta:set_int("bp_count_" .. index, 0)
                end
            end

            -- Debit the rest from the live source block
            if needed_from_src > 0 then
                -- Play the pop/cut sound here since a fresh source block was just cut:
                core.sound_play(
                    { name = "sbz_cnc_pop_cut" },
                    { pos = pos, max_hear_distance = 8, pitch = 2.0, gain = 0.4 }
                )
                local srcstack = inv:get_stack("src", 1)
                local option, base_name = resolve_slot_option(meta, index)

                local src_cost = needed_from_src
                if option.yield > 1 then src_cost = math.ceil(needed_from_src / option.yield) end

                srcstack:set_count(srcstack:get_count() - src_cost)
                inv:set_stack("src", 1, srcstack)

                -- Bank leftover primary if yield > 1
                local total_produced = src_cost * option.yield
                local leftover_primary = total_produced - needed_from_src

                if leftover_primary > 0 then
                    local primary_itemstring = base_name .. option.suffix
                    local existing_name = meta:get_string("bp_name_" .. index)
                    local existing_count = meta:get_int("bp_count_" .. index)

                    if existing_name == "" or existing_name == primary_itemstring then
                        meta:set_string("bp_name_" .. index, primary_itemstring)
                        meta:set_int("bp_count_" .. index, existing_count + leftover_primary)
                    end
                end

                -- Bank the new byproducts generated by this cut
                if option.byproduct then
                    local byproduct_itemstring = base_name .. option.byproduct
                    local target = option_index[option.byproduct]

                    if target and ItemStack(byproduct_itemstring):is_known() then
                        local existing_name = meta:get_string("bp_name_" .. target)
                        local existing_count = meta:get_int("bp_count_" .. target)

                        if existing_name == "" or existing_name == byproduct_itemstring then
                            meta:set_string("bp_name_" .. target, byproduct_itemstring)
                            meta:set_int("bp_count_" .. target, existing_count + (src_cost * option.byproduct_count))
                        end
                    end
                end
            end
        end

        make_formspec(meta)
    end,

    tube = {
        insert_object = function(pos, _, stack, _)
            local meta = core.get_meta(pos)
            local inv = meta:get_inventory()
            local leftover = inv:add_item("src", stack)

            make_formspec(meta)
            return leftover
        end,
        can_insert = function(pos, _, stack, _)
            local meta = core.get_meta(pos)
            local inv = meta:get_inventory()
            stack = stack:peek_item(1)
            return inv:room_for_item("src", stack)
        end,
        input_inventory = "choices",
        connect_sides = { left = 1, right = 1, back = 1, front = 1, top = 1, bottom = 1 },
        ignore_metadata_inventory_take = false,
    },
})
sbz_stairs.register("sbz_decor:cnc")

do -- CNC Machine recipe scope
    local CNC = "sbz_decor:cnc"
    local RM = "sbz_resources:reinforced_matter"
    local MA = "sbz_resources:matter_annihilator"
    local EC = "sbz_resources:emittrium_circuit"
    core.register_craft({
        output = CNC,
        recipe = {
            { RM, RM, RM },
            { MA, EC, MA },
            { RM, RM, RM },
        },
    })
end
