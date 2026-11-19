-- Built-in craft types, display layouts and crafting tools.
local S = core.get_translator("sbz_ui")

local DEFAULT_GRID_SIZE = 3
local SINGLE_SLOT_SIZE = 1

-- Square display grids a recipe may be shown in, smallest first. Add layouts
-- here (e.g. for 2x2 crafting grids) rather than special-casing recipes.
local DISPLAY_GRID_SIZES = { 2, 3 }

---@param item string|ItemStack|nil
---@return boolean
local function has_item(item)
    return item ~= nil and item ~= ""
end

---Smallest display grid that holds a footprint; larger than all sizes means square.
---@param w integer
---@param h integer
---@return integer
local function display_grid_size(w, h)
    local need = math.max(w, h, 1)
    for _, size in ipairs(DISPLAY_GRID_SIZES) do
        if need <= size then return size end
    end
    return need
end

---Shaped recipes are cropped to their bounding box (position inside the grid is
---irrelevant for matching) and drawn top-left in the smallest fitting grid.
---@param craft UiCraftRecipe
---@return CraftDisplaySize
local function shaped_display(craft)
    local width = math.max(1, craft.width or 1)
    local min_x, max_x, min_y, max_y
    for i = 1, table.maxn(craft.items) do
        if has_item(craft.items[i]) then
            local x, y = (i - 1) % width + 1, math.floor((i - 1) / width) + 1
            min_x, max_x = math.min(min_x or x, x), math.max(max_x or x, x)
            min_y, max_y = math.min(min_y or y, y), math.max(max_y or y, y)
        end
    end
    if not min_x then
        local size = display_grid_size(1, 1)
        return { width = size, height = size, items = {} }
    end

    local size = display_grid_size(max_x - min_x + 1, max_y - min_y + 1)
    local cells = {}
    for i = 1, table.maxn(craft.items) do
        local item = craft.items[i]
        if has_item(item) then
            local x, y = (i - 1) % width + 1, math.floor((i - 1) / width) + 1
            cells[(y - min_y) * size + (x - min_x) + 1] = item
        end
    end
    return { width = size, height = size, items = cells }
end

---Shapeless recipes are packed row-major into the smallest fitting grid.
---@param craft UiCraftRecipe
---@return CraftDisplaySize
local function shapeless_display(craft)
    local cells = {}
    for i = 1, table.maxn(craft.items) do
        if has_item(craft.items[i]) then cells[#cells + 1] = craft.items[i] end
    end

    local side = 1
    while side * side < #cells do
        side = side + 1
    end
    local size = display_grid_size(side, side)
    return { width = size, height = size, items = cells }
end

sbz_ui.register_craft_type("normal", {
    description = S("Crafting"),
    icon = "ui_craftgrid_icon.png",
    width = DEFAULT_GRID_SIZE,
    height = DEFAULT_GRID_SIZE,
    get_shaped_craft_width = function(craft)
        return craft.width
    end,
    dynamic_display_size = shaped_display,
    uses_crafting_grid = true,
})

sbz_ui.register_craft_type("shapeless", {
    description = S("Mixing"),
    icon = "ui_craftgrid_icon.png",
    width = DEFAULT_GRID_SIZE,
    height = DEFAULT_GRID_SIZE,
    dynamic_display_size = shapeless_display,
    uses_crafting_grid = true,
})

---Returns the value for the first key in `t` that names an installed mod.
---@param t table<string, string>
---@return string|nil
local function pick_by_mod(t)
    for k, v in pairs(t) do
        if core.get_modpath(k) then return v end
    end
    return nil
end

sbz_ui.register_craft_type("fuel", {
    description = S("Burning"),
    icon = pick_by_mod {
        ["sbz_bio"] = "burner.png",
    },
    width = SINGLE_SLOT_SIZE,
    height = SINGLE_SLOT_SIZE,
})

sbz_ui.register_craft_type("cooking", {
    description = S("Cooking"),
    icon = pick_by_mod {
        -- Modifier is [verticalframe:<frame count>:<frame index, 0-based>
        ["sbz_chem"] = "hpef_front.png^[verticalframe:5:1",
    },
    width = SINGLE_SLOT_SIZE,
    height = SINGLE_SLOT_SIZE,
})

sbz_ui.register_craft_type("mapgen_deco", {
    description = S("Mapgen Decoration"),
    icon = nil,
    width = DEFAULT_GRID_SIZE,
    height = DEFAULT_GRID_SIZE,
})

sbz_ui.register_craft_type("mapgen_ore", {
    description = S("Mapgen Ore"),
    icon = "uranium_ore.png",
    width = DEFAULT_GRID_SIZE,
    height = DEFAULT_GRID_SIZE,
})

sbz_ui.register_craft_type("digging", {
    description = S("Digging"),
    icon = "robotic_arm.png",
    width = SINGLE_SLOT_SIZE,
    height = SINGLE_SLOT_SIZE,
})

sbz_ui.register_craft_type("digging_chance", {
    description = "Digging (by chance)",
    icon = "robotic_arm.png^[transformFY",
    width = SINGLE_SLOT_SIZE,
    height = SINGLE_SLOT_SIZE,
})
