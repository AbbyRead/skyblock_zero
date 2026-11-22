-- Layout constants and textures shared by the inventory shell and its pages.
-- Sizes are in formspec units (1 = one item slot).

---@type sbz_ui.Metrics
local metrics
metrics = {
    slot_gap = 0.25, -- Default spacing between list[] slots
    slot_size = 1.25, -- Slot size (1) plus slot_gap
    btn_gap = 0.1, -- Between small icon buttons
    gap = 0.2, -- Between stacked sections; Flow's default box spacing
    column_gap = 0.4, -- Between the page column and the browser column
    panel_pad = 0.1, -- Per side, added by sbz_ui.panel
    inv_cols = 8, -- Main inventory width, in slots
    inv_rows = 4, -- Main inventory height, in slots
    page_w = 0, -- Assigned below, once `metrics.slots` exists
    span = function(count, size, gap)
        return count * (size + gap) - gap
    end,
    slots = function(count)
        return metrics.span(count, 1, metrics.slot_gap)
    end,
}

-- The page column is as wide as the main inventory
metrics.page_w = metrics.slots(metrics.inv_cols)

sbz_ui.metrics = metrics

-- Aliases for callers written before the metrics table existed
sbz_ui.slot_pitch = metrics.slot_size
sbz_ui.INV_COLS = metrics.inv_cols
sbz_ui.INV_ROWS = metrics.inv_rows
sbz_ui.BTN_SPACING = metrics.btn_gap

-- Textures used by more than one file

---@type sbz_ui.Icons
local icons
icons = {
    prev = "ui_dir_icon.png^[transformFX",
    next = "ui_dir_icon.png",
    first = "ui_skip_icon.png^[transformFX",
    last = "ui_skip_icon.png",
    arrow = "ui_crafting_arrow.png",
    trash = "ui_trash_icon.png",
    dim_modifier = "^[hsl:0:-50:-50",
    dimmed = function(texture, dimmed)
        return dimmed and (texture .. icons.dim_modifier) or texture
    end,
}

sbz_ui.icons = icons
