local S = core.get_translator("sbz_ui")
local gui = flow.widgets

-- Equipment pages (logic lives in equipment.lua, which must load first).
local eq = sbz_ui.equipment
local EQUIPMENT_SLOTS = eq.SLOTS
local STORAGE_SLOTS_PER_ROW = eq.SLOTS_PER_ROW
local BAG_PREFIX = eq.BAG_PREFIX
local slot_list = eq.slot_list
local storinator_page = eq.storinator_page
local inv_name = eq.inv_name
local get_equipment_stack = eq.get_stack
local equipment_def = eq.get_def
local get_storage_slots = eq.get_storage_slots
local is_disabled = eq.is_disabled
local slot_bag_list = eq.slot_bag_list
local toggle_slot = eq.toggle_slot

---@param player PlayerRef
---@param ctx PlayerUIState
---@param i integer
---@return boolean redraw
local function open_storinator(player, ctx, i)
    if not get_storage_slots(get_equipment_stack(player, i)) then return false end
    sbz_ui.change_page(player, ctx, storinator_page(i))
    return true
end

local SLOT_COLUMN_MIN_W = 1.9 -- So that Open, On, Off and Empty columns are about as wide

---One slot with its button underneath ("Open" for storage, "On"/"Off" for utility).
---@param player PlayerRef
---@param location string
---@param i integer
---@return table widget
local function slot_column(player, location, i)
    local list = slot_list(i)
    local stack = get_equipment_stack(player, i)
    local def = equipment_def(stack)

    local control
    if def and def.kind == "storage" then
        control = gui.Button({
            label = S("Open"),
            on_event = sbz_ui.clicking(function(p, ctx)
                return open_storinator(p, ctx, i)
            end),
        })
    elseif def and def.toggleable ~= false then
        local off = is_disabled(stack)
        control = gui.Button({
            label = off and S("Off") or S("On"),
            tooltip = off and S("Turn on") or S("Turn off"),
            on_event = sbz_ui.clicking(function(p)
                return toggle_slot(p, list)
            end),
        })
    else
        control = gui.Label({
            align_h = "center",
            w = 1.1,
            label = def and "" or S("Empty"),
        })
    end

    -- Each equipment slot gets its own vertical group.
    return gui.VBox({
        min_w = SLOT_COLUMN_MIN_W,
        align_h = "center",
        gui.Label({
            align_h = "center",
            w = 1.1,
            label = S("Slot @1", tostring(i)),
        }),
        sbz_ui.list(player, {
            inventory_location = location,
            list_name = list,
            w = 1,
            h = 1,
        }),
        control,
    })
end

sbz_ui.register_page("equipment", {
    build = function(player)
        local location = "detached:" .. inv_name(player)
        local columns = gui.HBox({ align_h = "center", spacing = 0.5, padding = 0.2 })

        for i = 1, EQUIPMENT_SLOTS do
            columns[#columns + 1] = slot_column(player, location, i)
        end

        return gui.VBox({
            align_h = "start",
            gui.Label({ label = S("Equipment") }),
            columns,
        })
    end,
})

---Buttons for switching between Portable Storinators, labelled with their fill level.
---@param player PlayerRef
---@return table widget
local function storinator_switcher(player)
    local inv = player:get_inventory()
    local row = gui.HBox({ spacing = 0.25 })

    for i = 1, EQUIPMENT_SLOTS do
        local stack = get_equipment_stack(player, i)
        local def = stack:get_definition()

        if get_storage_slots(stack) then
            local contents = slot_bag_list(player, i)
            local used, size = 0, 0

            if contents then
                size = inv:get_size(contents)
                for si = 1, size do
                    if not inv:get_stack(contents, si):is_empty() then used = used + 1 end
                end
            end
        end
    end

    return row
end

---The contents of a worn storage item: `full_rows` complete rows plus a partial last row of `last_row` slots.
---@param player PlayerRef
---@param contents string Inventory list name
---@param full_rows integer
---@param last_row integer
---@return table widget
local function storage_list(player, contents, full_rows, last_row)
    local fields = {
        inventory_location = "current_player",
        list_name = contents,
        w = STORAGE_SLOTS_PER_ROW,
        h = full_rows,
        remainder = last_row,
        remainder_v = true,
        remainder_align = "left",
        align_h = "left",
    }

    if full_rows == 0 then
        -- No whole row to hang the remainder on.
        if last_row == 0 then return gui.Nil({}) end

        fields.w, fields.h, fields.remainder = last_row, 1, nil
    end

    return sbz_ui.list(player, fields)
end

for slot_i = 1, EQUIPMENT_SLOTS do
    sbz_ui.register_page(storinator_page(slot_i), {
        build = function(player, ctx, style)
            local stack = get_equipment_stack(player, slot_i)
            local slots = get_storage_slots(stack) or 0

            -- Whole rows as one list, the partial last row as the remainder below it.
            local full_rows = math.floor(slots / STORAGE_SLOTS_PER_ROW)
            local last_row = slots % STORAGE_SLOTS_PER_ROW
            local contents = slot_bag_list(player, slot_i) or BAG_PREFIX .. "none"

            local close = gui.Button({
                label = S("Close"),
                align_h = "center",
                on_event = sbz_ui.clicking(function(p, c)
                    sbz_ui.change_page(p, c, "equipment")
                    return true
                end),
            })

            -- The label takes the slack, which puts the trash slot above the list's last column.
            local header = gui.HBox({
                gui.Label({
                    label = S("Equipment Slot @1", tostring(slot_i)),
                    expand = true,
                    align_h = "left",
                }),
            })

            -- The switcher and trash slot share the header row, and Close joins it when there is no room below.
            if style.is_lite_mode then
                header[#header + 1] = close
            else
                header[#header + 1] = storinator_switcher(player)
            end

            local trash = gui.Nil({})
            if sbz_ui.can_use_trash(player) then trash = sbz_ui.trash_slot(player) end

            return gui.VBox({
                align_h = "center",
                gui.Stack({
                    gui.HBox({
                        align_h = "start",
                        header,
                    }),
                    gui.HBox({
                        align_h = "end",
                        trash,
                        not style.is_lite_mode and close or gui.Nil({}),
                    }),
                }),
                storage_list(player, contents, full_rows, last_row),
                gui.Listring({
                    inventory_location = "current_name",
                    list_name = contents,
                }),
                gui.Listring({
                    inventory_location = "current_player",
                    list_name = "main",
                }),
            })
        end,
    })
end
