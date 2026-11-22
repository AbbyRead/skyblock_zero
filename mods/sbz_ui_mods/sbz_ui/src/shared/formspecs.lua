-- Shared Flow widgets and helpers used by the inventory shell and its pages.
local S = core.get_translator("sbz_ui")
local gui = flow.widgets
local metrics = sbz_ui.metrics

-- Outline thickness of a themed field, in formspec units
local FIELD_OUTLINE = 0.04

-- Keys of an icon_slot definition that are not Stack fields
local ICON_SLOT_OWN = { icon = true, icon_size = true, inventory_location = true, list_name = true }

-- Error banner geometry, in formspec units
local NOTICE = { color = "#ff7070", bg = "#1c1c1ce8", char_w = 0.23, line_h = 0.5, pad = 0.15, margin = 0.1 }

--------------------------------------------------------------------------------
-- Inventory & Slots
--------------------------------------------------------------------------------

---Background of slot `index` out of a theme `list_bg` (string, per-slot table or nil).
local function slot_bg(bg, index)
    if type(bg) == "table" then return #bg > 0 and bg[(index - 1) % #bg + 1] or false end
    return bg or false
end

---`flow_extras.List` that draws the player's theme `list_bg` behind each slot, or nothing when the theme has none (an explicit `fields.bgimg` wins)
---@param player PlayerRef
---@param fields flow_extras.List_fields
function sbz_ui.list(player, fields)
    local bg = sbz_ui.get_theme(player).list_bg
    assert(
        bg == nil or bg == false or type(bg) == "string" or type(bg) == "table",
        "sbz_ui.list: theme list_bg must be a string, table or nil"
    )
    if fields.bgimg == nil then fields.bgimg = bg or false end
    local widget = flow_extras.List(fields)
    -- flow_extras only applies alignment to its wrapper box (when it makes one)
    widget.align_h = widget.align_h or fields.align_h
    widget.align_v = widget.align_v or fields.align_v
    return widget
end

-- Equivalent inline of sbz_ui.list:
--[[
return flow_extras.List({
    inventory_location = "detached:" .. player_name .. "_lookup_slot",
    list_name = "main",
    w = 1,
    h = 1,
    bgimg = false,
    align_h = "end",
    align_v = "end",
})
]]

---Main inventory list; with a theme `list_bg_hotbar`, the first N slots (N = the hotbar size) get that texture
---@param player PlayerRef
function sbz_ui.main_inventory(player)
    local theme = sbz_ui.get_theme(player)
    local count = metrics.inv_cols * metrics.inv_rows
    local bgimg -- nil = the theme's list_bg for every slot
    if theme.list_bg_hotbar then
        -- The hotbar is the first N slots, N being the player's hotbar size
        local hotbar = math.min(player:hud_get_hotbar_itemcount(), count)
        bgimg = {}
        for i = 1, count do
            bgimg[i] = i <= hotbar and theme.list_bg_hotbar or slot_bg(theme.list_bg, i)
        end
    end
    return sbz_ui.list(player, {
        inventory_location = "current_player",
        list_name = "main",
        w = metrics.inv_cols,
        h = metrics.inv_rows,
        bgimg = bgimg,
    })
end

---Single list slot with an icon drawn above it (for slots that never keep an item). The icon is tinted by the theme's `slot_icon_color`
---@param player PlayerRef
---@param def IconSlotDef
function sbz_ui.icon_slot(player, def)
    local stack = {}
    for key, value in pairs(def) do
        if not ICON_SLOT_OWN[key] then stack[key] = value end
    end
    stack[1] = sbz_ui.list(player, {
        inventory_location = def.inventory_location,
        list_name = def.list_name or "main",
        w = 1,
        h = 1,
        bgimg = false,
        align_h = "center",
        align_v = "center",
    })
    stack[2] = gui.Image {
        w = def.icon_size,
        h = def.icon_size,
        -- Overhang the slot without growing the stack
        padding = -(def.icon_size - 1) / 2,
        texture_name = sbz_ui.get_slot_icon_texture(player, def.icon),
    }
    return gui.Stack(stack)
end

-- Shared single-slot detached inventory: anything placed into it is deleted
-- immediately and a sound plays, giving the "trash slot" UI its function.
local trash = core.create_detached_inventory("trash", {
    on_put = function(inv, listname, index, _, player)
        inv:set_stack(listname, index, ItemStack(""))
        if not player then return end
        core.sound_play({ name = "trash_remix" }, { to_player = player:get_player_name(), gain = 0.5 }, true)
    end,
})
trash:set_size("main", 1)

function sbz_ui.trash_slot(player)
    return gui.VBox {
        spacing = 0.1,
        padding = 0,
        align_h = "start",
        align_v = "end",

        gui.Label {
            label = S("Trash"),
            align_h = "start",
        },
        sbz_ui.list(player, {
            inventory_location = "detached:trash",
            list_name = "main",
            w = 1,
            h = 1,
            tooltip = S("Drop an item stack here to destroy it completely."),
            bgimg = sbz_ui.get_slot_icon_texture(player, "ui_trash_slot_icon.png"),
            align_h = "start",
            align_v = "center",
        }),
    }
end

--------------------------------------------------------------------------------
-- Textures & Backdrops
--------------------------------------------------------------------------------

---Flat one-color texture, ignoring any alpha.
---@param color ColorString
---@return string
function sbz_ui.solid_texture(color)
    local text = tostring(color)
    if text:match("^#%x%x%x%x%x%x%x%x$") then text = text:sub(1, 7) end
    return "blank.png^[invert:rgba^[multiply:" .. text
end

---One flat color filling a Stack. An image rather than a box.
local function stack_fill(color, inset)
    return gui.Image {
        w = 0,
        h = 0,
        align_h = "fill",
        align_v = "fill",
        padding = inset,
        texture_name = sbz_ui.solid_texture(color),
    }
end

--------------------------------------------------------------------------------
-- UI Elements & Widgets
--------------------------------------------------------------------------------

---Field (`def` is a gui.Field definition) with a themed box behind it when the theme defines one
---@param player PlayerRef
---@param def table
function sbz_ui.themed_field(player, def)
    local box_color = sbz_ui.get_theme_color(player, "box")
    if not box_color then return gui.Field(def) end

    local expand, align_h, align_v = def.expand, def.align_h, def.align_v
    def.expand, def.align_h, def.align_v = nil, nil, nil
    def.style = { border = false }
    local fill = sbz_ui.get_theme_color(player, "field_bg")
    local outline = sbz_ui.get_theme_color(player, "field_border")

    local stack
    if outline then
        -- Opaque ring, then the fill inset by the outline width
        stack = gui.Stack {
            stack_fill(outline),
            stack_fill(fill or box_color, FIELD_OUTLINE),
            gui.Field(def),
        }
    elseif fill then
        stack = gui.Stack { bgcolor = box_color, stack_fill(fill), gui.Field(def) }
    else
        stack = gui.Stack { bgcolor = box_color, gui.Field(def) }
    end
    stack.expand, stack.align_h, stack.align_v = expand, align_h, align_v
    return stack
end

---Container background and padding replace a hand-built backdrop. A container draws its
---`bgcolor` behind its padding, so the panel's margin is tinted too.
---@param player PlayerRef
---@param content table
function sbz_ui.panel(player, content)
    return gui.Stack {
        bgcolor = sbz_ui.get_theme_color(player, "box"),
        padding = metrics.panel_pad,
        content,
    }
end

---Error banner overlay (see `sbz_ui.show_error`)
---@param player PlayerRef
---@param notice string
---@param max_w number
function sbz_ui.notice_banner(player, notice, max_w)
    local plain = sbz_ui.plain_text(player, notice)
    local inner_max = max_w - 2 * (NOTICE.pad + NOTICE.margin)
    local per_line = math.max(1, math.floor(inner_max / NOTICE.char_w))
    local lines = math.ceil(#plain / per_line)
    local text = sbz_ui.hypertext(player, {
        w = math.min(inner_max, #plain * NOTICE.char_w),
        h = lines * NOTICE.line_h,
        text = core.hypertext_escape(plain),
    }, ("<center><style color=%s>%%s</style></center>"):format(NOTICE.color))

    return gui.Stack {
        align_h = "center",
        align_v = "top",
        padding = NOTICE.margin,
        -- The margin stays outside the tinted stack, as a container tints its own padding
        gui.Stack { bgcolor = NOTICE.bg, gui.VBox { padding = NOTICE.pad, text } },
    }
end

---Hypertext with the theme tags prepended
---@param player PlayerRef
---@param def table
---@param wrap? string
function sbz_ui.hypertext(player, def, wrap)
    local prepend = sbz_ui.get_hypertext_prepend(player)
    local text = def.text
    def.text = prepend .. (wrap or "%s"):gsub("%%s", function()
        return text
    end)
    return gui.Hypertext(def)
end

---Heading; uses the theme's `big` tag when it defines one
---@param player PlayerRef
---@param def table
function sbz_ui.big_hypertext(player, def)
    local tags = sbz_ui.get_theme(player).hypertext_tags
    return sbz_ui.hypertext(player, def, tags and tags.big and "<big>%s</big>" or "%s")
end

---Fixed-column grid of `widgets`. The last row is padded with blank cells of `cell_size`,
---and with `rows` set, so are missing rows, so the grid never changes size.
---@param widgets table[]
---@param cols integer
---@param cell_size number Size of a blank cell
---@param opts { rows: integer?, spacing: number? }|nil
---@return table widget
function sbz_ui.grid(widgets, cols, cell_size, opts)
    opts = opts or {}
    local spacing = opts.spacing or metrics.btn_gap
    local rows = math.max(opts.rows or 0, math.ceil(#widgets / cols))
    if rows == 0 then return gui.Nil {} end
    local function spaced(constructor)
        return function(children)
            children.spacing = spacing
            return constructor(children)
        end
    end
    return flow_extras.Grid {
        w = cols,
        h = rows,
        VBox = spaced(gui.VBox),
        HBox = spaced(gui.HBox),
        children_by_index = function(i)
            return widgets[i] or gui.Spacer { expand = false, min_w = cell_size, min_h = cell_size }
        end,
    }
end
