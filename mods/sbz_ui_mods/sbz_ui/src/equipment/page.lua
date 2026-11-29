local S = core.get_translator("sbz_ui")
local gui = flow.widgets

-- Equipment pages. The logic lives in equipment/*.lua, which loads first and
-- shares its helpers through `sbz_ui.equipment`.
local eq = sbz_ui.equipment

local EQUIPMENT_PAGE = "equipment"
local STORAGE_PAGE_PREFIX = "storinator"

-- Storage page id by slot, and the slot by page id (nil for any other page)
local storage_page_ids = {}
local storage_page_slots = {}
for slot = 1, eq.SLOTS do
    storage_page_ids[slot] = STORAGE_PAGE_PREFIX .. slot
    storage_page_slots[storage_page_ids[slot]] = slot
end

-- The logic reports changes; this layer owns the page names and decides what to redraw.
eq.register_on_changed(function(player, emptied_slot)
    local ctx = sbz_ui.get_context(player)
    local open_slot = storage_page_slots[ctx.page]
    if emptied_slot == eq.ALL_SLOTS then
        if ctx.page == EQUIPMENT_PAGE or open_slot then sbz_ui.set_page(player, EQUIPMENT_PAGE) end
    elseif emptied_slot and open_slot == emptied_slot then
        -- The storage item that page showed is gone
        sbz_ui.set_page(player, EQUIPMENT_PAGE)
    elseif ctx.page == EQUIPMENT_PAGE then
        sbz_ui.refresh(player)
    end
end)

eq.register_on_take_refused(function(player, text)
    sbz_ui.show_error(player, text)
    sbz_ui.refresh(player)
end)

---@param player PlayerRef
---@param ctx PlayerUIState
---@param i integer
---@return boolean redraw
local function open_storinator(player, ctx, i)
    if not eq.get_storage_slots(eq.get_stack(player, i)) then return false end
    sbz_ui.change_page(player, ctx, storage_page_ids[i])
    return true
end

local SLOT_COLUMN_MIN_W = 1.9 -- So that Open, On, Off and Empty columns are about as wide

---One slot with its button underneath ("Open" for storage, "On"/"Off" for utility).
---@param player PlayerRef
---@param location string
---@param i integer
---@return table widget
local function slot_column(player, location, i)
    local list = eq.slot_list(i)
    local stack = eq.get_stack(player, i)
    local def = eq.get_def(stack)

    local control
    if def and def.kind == "storage" then
        control = gui.Button {
            label = S("Open"),
            on_event = sbz_ui.clicking(function(p, ctx)
                return open_storinator(p, ctx, i)
            end),
        }
    elseif def and def.toggleable ~= false then
        local off = eq.is_disabled(stack)
        control = gui.Button {
            label = off and S("Off") or S("On"),
            tooltip = off and S("Turn on") or S("Turn off"),
            on_event = sbz_ui.clicking(function(p)
                return eq.toggle_slot(p, list)
            end),
        }
    else
        control = gui.Label {
            align_h = "center",
            w = 1.1,
            label = stack:is_empty() and S("Empty") or "",
        }
    end

    -- Each equipment slot gets its own vertical group.
    return gui.VBox {
        min_w = SLOT_COLUMN_MIN_W,
        align_h = "center",
        gui.Label {
            align_h = "center",
            w = 1.1,
            label = S("Slot @1", tostring(i)),
        },
        sbz_ui.list(player, {
            inventory_location = location,
            list_name = list,
            w = 1,
            h = 1,
        }),
        control,
    }
end

sbz_ui.register_page(EQUIPMENT_PAGE, {
    build = function(player)
        local location = "detached:" .. eq.inv_name(player)
        local columns = gui.HBox { align_h = "center", spacing = 0.5, padding = 0.2 }

        for i = 1, eq.SLOTS do
            columns[#columns + 1] = slot_column(player, location, i)
        end

        return gui.VBox {
            align_h = "start",
            gui.Label { label = S("Equipment") },
            columns,
        }
    end,
})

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
        w = eq.SLOTS_PER_ROW,
        h = full_rows,
        remainder = last_row,
        remainder_v = true,
        remainder_align = "left",
        align_h = "left",
    }

    if full_rows == 0 then
        -- No whole row to hang the remainder on.
        if last_row == 0 then return gui.Nil {} end

        fields.w, fields.h, fields.remainder = last_row, 1, nil
    end

    return sbz_ui.list(player, fields)
end

-- One page per equipment slot, opened by the slot's Open button
for slot_i = 1, eq.SLOTS do
    sbz_ui.register_page(storage_page_ids[slot_i], {
        build = function(player, ctx, style)
            local stack = eq.get_stack(player, slot_i)
            local slots = eq.get_storage_slots(stack) or 0

            -- Whole rows as one list, the partial last row as the remainder below it.
            local full_rows = math.floor(slots / eq.SLOTS_PER_ROW)
            local last_row = slots % eq.SLOTS_PER_ROW
            local contents = eq.slot_bag_list(player, slot_i) or eq.BAG_PREFIX .. "none"

            local close = gui.Button {
                label = S("Close"),
                align_h = "center",
                on_event = sbz_ui.clicking(function(p, c)
                    sbz_ui.change_page(p, c, EQUIPMENT_PAGE)
                    return true
                end),
            }

            -- The label takes the slack, which puts the trash slot above the list's last column.
            local header = gui.HBox {
                gui.Label {
                    label = S("Equipment Slot @1", tostring(slot_i)),
                    expand = true,
                    align_h = "left",
                },
            }

            -- Close joins the header in lite mode, where there is no room for it beside the trash slot
            if style.is_lite_mode then header[#header + 1] = close end

            local trash = gui.Nil {}
            if sbz_ui.can_use_trash(player) then trash = sbz_ui.trash_slot(player) end

            return gui.VBox {
                align_h = "center",
                gui.Stack {
                    gui.HBox {
                        align_h = "start",
                        header,
                    },
                    gui.HBox {
                        align_h = "end",
                        trash,
                        not style.is_lite_mode and close or gui.Nil {},
                    },
                },
                storage_list(player, contents, full_rows, last_row),
                gui.Listring {
                    inventory_location = "current_name",
                    list_name = contents,
                },
                gui.Listring {
                    inventory_location = "current_player",
                    list_name = "main",
                },
            }
        end,
    })
end
