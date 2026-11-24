-- Window layout shared by the inventory shell and the Player Settings window: the full/lite
-- style choice and the minimum window size. Neither window depends on the other.

local metrics = sbz_ui.metrics

--------------------------------------------------------------------------------
-- Layout styles
--------------------------------------------------------------------------------

-- Only leaf sizes live here: Flow works the window size out from them.
local STYLES = {
    full = {
        is_lite_mode = false,
        pagecols = 8,
        pagerows = 9,
        btn_size = 0.75,
        tab_cols = 12,
        tab_rows = 1,
    },
    lite = {
        is_lite_mode = true,
        -- 6 columns = the nav row (4 page buttons + 2 sort buttons), so the
        -- grid, categories and tabs are as wide as the controls below
        pagecols = 6,
        pagerows = 6,
        btn_size = 0.7,
        tab_cols = 6,
        tab_rows = 2,
    },
}
for _, style in pairs(STYLES) do
    style.items_per_page = style.pagecols * style.pagerows
end

-- Takes the flag instead of a player so this foundation file reads no settings;
-- `sbz_ui.get_style(player)` in inventory/settings.lua adds that lookup.
function sbz_ui.get_layout_style(lite)
    return lite and STYLES.lite or STYLES.full
end

-- One-off adjustments, not derived: in lite mode the width they imply is narrower than the item
-- grid it frames, so they cannot be a content measure. Change them only against the real window.
local MIN_SIZE_ADJUSTMENT = {
    full = { width = 2.6, height = 0.3 },
    lite = { width = 2.9, height = 0.15 },
}

function sbz_ui.window_min_size(style)
    if style.is_lite_mode then
        return {
            w = metrics.slots_span(metrics.inv_cols)
                + metrics.column_gap
                + metrics.slots_span(style.pagecols)
                - MIN_SIZE_ADJUSTMENT.lite.width,
            h = metrics.slots_span(style.pagerows)
                + metrics.slots_span(style.tab_rows)
                + metrics.gap
                + (2 * metrics.panel_pad)
                + MIN_SIZE_ADJUSTMENT.lite.height,
        }
    else
        return {
            w = metrics.slots_span(metrics.inv_cols)
                + metrics.column_gap
                + metrics.slots_span(style.pagecols)
                - MIN_SIZE_ADJUSTMENT.full.width,
            h = metrics.slots_span(style.pagerows) + (2 * metrics.panel_pad) + MIN_SIZE_ADJUSTMENT.full.height,
        }
    end
end
