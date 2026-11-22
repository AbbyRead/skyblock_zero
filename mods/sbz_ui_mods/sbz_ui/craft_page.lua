local S = core.get_translator("sbz_ui")
local gui = flow.widgets
local craft_actions = sbz_ui.craft_actions

-------------------------------------------------------------------------------
-- Configuration
-------------------------------------------------------------------------------

local enable_craft_organize = core.settings:get_bool("sbz_ui_enable_craft_organize", true)
local enable_craft_rotate = core.settings:get_bool("sbz_ui_enable_craft_rotate", true)
local enable_craft_clear = core.settings:get_bool("sbz_ui_enable_craft_clear", true)
local enable_craft_all = core.settings:get_bool("sbz_ui_enable_craft_all", true)

-- Stamina level needed for use of the Craft All button
local craft_all_min_saturation = tonumber(core.settings:get("sbz_ui_craft_all_min_saturation")) or 1

-- Uniform width and height of the window across pages
local width, height = sbz_ui.CRAFT_GRID_WIDTH, sbz_ui.CRAFT_GRID_HEIGHT

-------------------------------------------------------------------------------
-- GUI Builders
-------------------------------------------------------------------------------

local PATTERN_BTN = 1 / 3
local PATTERN_GAP = 1 / 6
local PATTERNS_PER_ROW = 6 -- Full layout

local function pattern_toolbar(style)
    local buttons = {}

    for index, pattern in ipairs(craft_actions.patterns) do
        buttons[index] = gui.ImageButton {
            w = PATTERN_BTN,
            h = PATTERN_BTN,
            texture_name = pattern.ico,
            on_event = function(player)
                local error_text = craft_actions.organize(player, index)
                if error_text then
                    sbz_ui.show_error(player, error_text)
                    return true
                end
                return false
            end,
        }
    end

    local per_row = style.is_lite_mode and #craft_actions.patterns or PATTERNS_PER_ROW
    return sbz_ui.grid(buttons, per_row, PATTERN_BTN, { spacing = PATTERN_GAP })
end

local function crafting_zone(player, style)
    local player_name = player:get_player_name()
    local button_size = 0.8
    local buttons_rotate_clear = { spacing = 0.2, padding = 0.2 }

    if enable_craft_rotate then
        table.insert(
            buttons_rotate_clear,
            gui.ImageButton {
                w = button_size,
                h = button_size,
                texture_name = "pattern_rotate.png",
                on_event = sbz_ui.clicking(function(p)
                    local error_text = craft_actions.rotate_clockwise(p)
                    if not error_text then return end

                    sbz_ui.show_error(p, error_text)
                    -- show_error only stores the notice; the banner needs a redraw
                    return true
                end),
            }
        )
    end

    if enable_craft_clear then
        table.insert(
            buttons_rotate_clear,
            gui.ImageButton {
                w = button_size,
                h = button_size,
                texture_name = "pattern_clear.png",
                on_event = sbz_ui.clicking(craft_actions.clear),
            }
        )
    end

    local arrow = enable_craft_all
            and gui.Stack {
                gui.Image {
                    w = 1,
                    h = 1,
                    align_v = "fill",
                    texture_name = "ui_crafting_long_arrow.png",
                },
                gui.Button {
                    label = S("All"),
                    align_h = "center",
                    align_v = "center",
                    w = 0.9,
                    on_event = craft_actions.craft_all,
                },
            }
        or gui.Image {
            w = 1,
            h = 1,
            texture_name = sbz_ui.icons.arrow,
            align_v = "top",
        }

    return gui.HBox {
        spacing = 0.15,
        padding = 0.1,
        #buttons_rotate_clear > 0 and gui.VBox(buttons_rotate_clear) or gui.Nil {},
        sbz_ui.list(player, {
            inventory_location = "current_player",
            list_name = "craft",
            w = width,
            h = height,
        }),
        arrow,
        sbz_ui.list(player, {
            inventory_location = "current_player",
            list_name = "craftpreview",
            w = 1,
            h = 1,
            align_v = "top",
        }),
        gui.Spacer {},
        gui.VBox {
            align_h = "end",
            align_v = "end",
            gui.Label {
                label = S("Lookup"),
                align_h = "end",
                align_v = "end",
            },
            -- sbz_ui.list inlined as a reference example
            flow_extras.List {
                inventory_location = "detached:" .. player_name .. "_lookup_slot",
                list_name = "main",
                tooltip = S("Drop an item here to look up its recipes."),
                w = 1,
                h = 1,
                bgimg = sbz_ui.get_slot_icon_texture(player, "sbz_lookup_slot_icon.png"),
                align_h = "end",
                align_v = "end",
            },
        },
    }
end

-------------------------------------------------------------------------------
-- Registration
-------------------------------------------------------------------------------

-- "To Crafting Grid" button
sbz_ui.register_button("craft", {
    image = "ui_craft_icon.png",
    tooltip = S("Crafting Grid"),
})

sbz_ui.register_page("craft", {
    build = function(player, _, style)
        -- Slots that only some players get
        local trash_slot = sbz_ui.can_use_trash(player) and sbz_ui.trash_slot(player) or nil
        local refill_slot = core.is_creative_enabled(player:get_player_name()) and sbz_ui.build_refill_slot(player)
            or nil

        return gui.VBox {
            padding = 0,
            gui.Label {
                label = S("Crafting"),
            },

            enable_craft_organize and pattern_toolbar(style) or nil,

            gui.VBox {
                spacing = 0.1,
                padding = 0,
                gui.HBox {
                    spacing = 0,
                    padding = 0,
                    gui.VBox {
                        spacing = 0.1,
                        trash_slot,
                        gui.Spacer {},
                        refill_slot,
                    },
                    crafting_zone(player, style),
                },
            },
            gui.Listring {
                inventory_location = "current_player",
                list_name = "main",
            },
            gui.Listring {
                inventory_location = "current_player",
                list_name = "craft",
            },
        }
    end,
})
