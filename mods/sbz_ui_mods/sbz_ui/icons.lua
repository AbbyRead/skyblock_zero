-- Textures used by more than one file.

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
