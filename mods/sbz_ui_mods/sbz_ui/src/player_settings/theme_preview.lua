local S = core.get_translator("sbz_ui")
local gui = flow.widgets

-- Layout constants
local SECTION_SPACING = 0.5
local ROW_SPACING = 0.3
local FIELD_H = 1
local BUTTON_H = 1
local TEXT_H = 3.5
local TEXTAREA_H = 2
local LIST_H = 3
local SWATCH_W = 0.8
local SWATCH_H = 0.5
-- Matches the lookup slot on the craft page
local LOOKUP_ICON_SIZE = 1.2

local DEMO_LOOKUP = "lookup"
local DEMO_TRASH = "trash"
local LIST_COLOR_NAMES = { "slot", "slot hover", "slot border", "tooltip bg", "tooltip text" }

-- The window that builds the preview hands it a redraw request (through its ctx); the preview
-- stores what a drop must do here, so it never has to find its parent window.
---@type fun(player: PlayerRef|string): { on_drop: fun()|nil }
local demo_of = sbz_ui.player_store.register("theme_preview.demo", function()
    return {}
end)

-- Demo slots take no items for good: anything dropped on them comes straight back,
-- so they only prove that drops reach the list under an icon.
core.register_on_joinplayer(function(player)
    local player_name = player:get_player_name()
    local inv = core.create_detached_inventory(player_name .. "_theme_demo_slots", {
        allow_put = function(_, _, _, stack)
            return stack:get_count()
        end,
        allow_take = function()
            return 0
        end,
        on_put = function(demo_inv, listname, index, stack, user)
            demo_inv:set_stack(listname, index, ItemStack(""))
            if not user then return end

            local leftover = user:get_inventory():add_item("main", stack)
            if not leftover:is_empty() then core.item_drop(leftover, user, user:get_pos()) end

            local on_drop = demo_of(user).on_drop
            if on_drop then on_drop() end
        end,
    }, player_name)
    inv:set_size(DEMO_LOOKUP, 1)
    inv:set_size(DEMO_TRASH, 1)
end)

core.register_on_leaveplayer(function(player)
    core.remove_detached_inventory(player:get_player_name() .. "_theme_demo_slots")
end)

---Engine defaults. Scrollbar options persist across the form, so earlier scrollbars
---(like the config sliders) would otherwise leak their range into later ones.
---@return table widget
local function default_scrollbar_options()
    return gui.ScrollbarOptions {
        opts = { min = 0, max = 1000, smallstep = 10, largestep = 100, thumbsize = 1 },
    }
end

---@param name string
---@param color ColorString
---@return table widget
local function swatch(name, color)
    return gui.HBox {
        gui.Image { w = SWATCH_W, h = SWATCH_H, texture_name = sbz_ui.solid_texture(color) },
        gui.Label { label = name .. " " .. tostring(color) },
    }
end

---@param title string
---@param content table[]
---@return table widget
local function section(title, content)
    local box = gui.VBox { spacing = ROW_SPACING, gui.Label { label = title } }
    for _, widget in ipairs(content) do
        box[#box + 1] = widget
    end
    return box
end

---@param player PlayerRef
---@param theme ThemeDef
---@return table widget
local function info_section(player, theme)
    local config = sbz_ui.get_theme_config(player, true)
    local keys = {}
    for key in pairs(theme.settings or {}) do
        keys[#keys + 1] = key
    end
    table.sort(keys)

    local values = {}
    for _, key in ipairs(keys) do
        values[#values + 1] = key .. "=" .. tostring(config[key])
    end

    local protocol = sbz_ui.get_theme_config(player).protocol_version
    return section(S("Theme"), {
        gui.Label { label = S("@1 (id: @2)", theme.name, sbz_ui.get_theme_id(player)) },
        gui.Label { label = S("Settings: @1", #values > 0 and table.concat(values, ", ") or S("none")) },
        gui.Label { label = S("Client protocol version: @1", tostring(protocol)) },
    })
end

---@param player PlayerRef
---@param theme ThemeDef
---@return table widget
local function text_section(player, theme)
    local tags = theme.hypertext_tags or {}
    local lines = {}
    if tags.big then lines[#lines + 1] = "<big>" .. S("Big tag") .. "</big>" end
    if tags.bigger then lines[#lines + 1] = "<bigger>" .. S("Bigger tag") .. "</bigger>" end
    lines[#lines + 1] = S("Plain hypertext")
    if tags.mono then lines[#lines + 1] = "<mono>" .. S("Mono tag") .. "</mono>" end
    lines[#lines + 1] = core.hypertext_escape(S("Escaped: <not a tag> and a \\ backslash"))

    return section(S("Text"), {
        gui.Label { label = S("Label") },
        sbz_ui.big_hypertext(player, { w = 1, h = 1.1, text = S("Heading (big_hypertext)") }),
        sbz_ui.hypertext(player, { w = 1, h = TEXT_H, text = table.concat(lines, "\n") }),
    })
end

---@param player PlayerRef
---@return table widget
local function input_section(player)
    return section(S("Inputs"), {
        gui.HBox {
            spacing = ROW_SPACING,
            sbz_ui.themed_field(player, {
                name = "preview_themed_field",
                label = S("Themed field"),
                default = S("Sample text"),
                w = 1,
                h = FIELD_H,
                expand = true,
            }),
            gui.Field {
                name = "preview_field",
                label = S("Plain field"),
                default = S("Sample text"),
                w = 1,
                h = FIELD_H,
                expand = true,
            }
        },
        gui.HBox {
            spacing = ROW_SPACING,
            gui.Pwdfield { name = "preview_pwdfield", label = S("Password field"), w = 1, h = FIELD_H, expand = true },
            gui.Dropdown {
                name = "preview_dropdown",
                items = { S("Option one"), S("Option two"), S("Option three") },
                selected_idx = 1,
                w = 1,
                h = FIELD_H,
                expand = true,
            }
        },
        gui.HBox {
            spacing = ROW_SPACING,
            gui.Checkbox { name = "preview_checked", label = S("Checked"), selected = true },
            gui.Checkbox { name = "preview_unchecked", label = S("Unchecked"), selected = false }
        },
        default_scrollbar_options(),
        gui.Scrollbar { name = "preview_scrollbar", orientation = "horizontal", w = 1, h = 0.5, value = 300 },
        gui.Textarea {
            name = "preview_textarea",
            label = S("Textarea"),
            default = S("Sample text"),
            w = 1,
            h = TEXTAREA_H,
        },
    })
end

---@param player PlayerRef
---@param ctx table
---@return table widget
local function button_section(player, ctx)
    local pal = sbz_ui.get_theme(player).palette or sbz_ui.default_palette
    local item = (sbz_ui.items_list or {})[1] or "unknown"

    return section(S("Buttons"), {
        gui.HBox {
            spacing = ROW_SPACING,
            gui.Button {
                label = S("Clicked @1 times", tostring(ctx.clicks or 0)),
                w = 1,
                h = BUTTON_H,
                expand = true,
                on_event = sbz_ui.clicking(function(_, c)
                    c.clicks = (c.clicks or 0) + 1
                    return true
                end),
            },
            gui.Button {
                label = S("Selected style"),
                w = 1,
                h = BUTTON_H,
                expand = true,
                style = { bgcolor = pal.neutral_green },
            }
        },
        gui.HBox {
            spacing = ROW_SPACING,
            gui.ButtonExit { label = S("Exit button (closes)"), w = 1, h = BUTTON_H, expand = true },
            gui.ImageButton {
                name = "preview_image_button",
                texture_name = sbz_ui.icons.trash,
                w = BUTTON_H,
                h = BUTTON_H,
            },
            gui.ItemImageButton { name = "preview_item_button", item_name = item, w = BUTTON_H, h = BUTTON_H }
        },
    })
end

---@param player PlayerRef
---@param ctx table
---@return table widget
local function slot_section(player, ctx)
    local player_name = player:get_player_name()
    local demo = "detached:" .. player_name .. "_theme_demo_slots"
    local metrics = sbz_ui.metrics

    demo_of(player).on_drop = function()
        ctx.drops = (ctx.drops or 0) + 1
        if ctx.request_redraw then ctx.request_redraw(player_name) end
    end

    return section(S("Slots"), {
        gui.HBox {
            spacing = ROW_SPACING,
            gui.VBox {
                spacing = 0,
                gui.Label { label = S("Lookup icon") },
                sbz_ui.icon_slot(player, {
                    tooltip = S("Demo slot: the item comes straight back."),
                    inventory_location = demo,
                    list_name = DEMO_LOOKUP,
                    icon = "sbz_lookup_slot_icon.png",
                    icon_size = LOOKUP_ICON_SIZE,
                }),
            },
            gui.VBox {
                spacing = 0,
                gui.Label { label = S("Trash icon") },
                sbz_ui.icon_slot(player, {
                    tooltip = S("Demo slot: the item comes straight back."),
                    inventory_location = demo,
                    list_name = DEMO_TRASH,
                    icon = "ui_trash_slot_icon.png",
                    icon_size = metrics.slot_size,
                }),
            }
        },
        gui.Label {
            label = S("Drag items from the list below onto the demo slots.")
                .. "\n"
                .. S("Accepted drops: @1", tostring(ctx.drops or 0)),
        },
        sbz_ui.list(player, {
            inventory_location = "current_player",
            list_name = "main",
            w = metrics.inv_cols, -- One inventory row as the drag source
            h = 1,
        }),
    })
end

---@return table widget
local function list_section()
    local rows = { S("Row one"), S("Row two"), S("Row three"), S("Row four") }

    return section(S("Table and text list"), {
        gui.HBox {
            spacing = ROW_SPACING,
            gui.Table { name = "preview_table", cells = rows, selected_idx = 2, w = 1, h = LIST_H, expand = true },
            gui.Textlist {
                name = "preview_textlist",
                listelems = rows,
                selected_idx = 2,
                w = 1,
                h = LIST_H,
                expand = true,
            }
        },
    })
end

---@param player PlayerRef
---@return table widget
local function box_section(player)
    local panel = sbz_ui.panel(player, gui.VBox { min_h = 1.5, gui.Label { label = S("Panel") } })
    panel.expand = true
    return section(S("Panels and boxes"), {
        gui.HBox {
            spacing = ROW_SPACING,
            panel,
            gui.Stack {
                expand = true,
                gui.Box { w = 0, h = 0, color = "#ff00ff" },
                gui.Label { label = S("Magenta box") },
            }
        },
        gui.Label {
            label = S("If that box is not magenta,") .. "\n" .. S("the theme's box style overrides") .. "\n" .. S(
                "explicit box colors."
            ),
        },
    })
end

---@param player PlayerRef
---@return table widget
local function color_section(player)
    local swatches = {}

    local colors = sbz_ui.get_theme_colors(player)
    local keys = {}
    for key in pairs(colors) do
        keys[#keys + 1] = key
    end
    table.sort(keys)
    for _, key in ipairs(keys) do
        swatches[#swatches + 1] = swatch(key, colors[key])
    end

    for i, color in ipairs(sbz_ui.get_theme_list_colors(player)) do
        swatches[#swatches + 1] = swatch("list: " .. (LIST_COLOR_NAMES[i] or tostring(i)), color)
    end

    local border = sbz_ui.get_theme_box_border(player)
    if border then swatches[#swatches + 1] = swatch("box border (" .. border.width .. ")", border.color) end

    return section(S("Colors"), swatches)
end

---Scrollable sample widgets, slots and colors in the player's theme. Meant to be
---embedded in a form that is redrawn whenever the theme or its config changes.
---The preview takes whatever room its parent gives it (mark the parent `expand = true`).
---@param player PlayerRef
---@param ctx table Context of the embedding form: the click and drop counters, and `request_redraw(player_name)` from the window
---@return table widget
function sbz_ui.theme_preview(player, ctx)
    local theme = sbz_ui.get_theme(player)

    return gui.VBox {
        spacing = 0,
        default_scrollbar_options(),
        gui.ScrollableVBox {
            name = "preview_body",
            w = 1,
            h = 1, -- Only a floor: the preview expands into its panel
            expand = true,
            spacing = SECTION_SPACING,
            info_section(player, theme),
            text_section(player, theme),
            input_section(player),
            button_section(player, ctx),
            slot_section(player, ctx),
            list_section(),
            box_section(player),
            color_section(player),
        },
    }
end
