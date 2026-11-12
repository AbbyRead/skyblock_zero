local function calculateLayout(window_w, window_h, columns, rows, component_w, component_h, column_gap, row_gap, margin)
    -- Calculate total layout dimensions
    local total_w = columns * component_w + (columns - 1) * column_gap + 2 * margin
    local total_h = rows * component_h + (rows - 1) * row_gap + 2 * margin

    -- Scale down only when necessary
    local scale = math.min(1, window_w / total_w, window_h / total_h)

    -- Center the layout
    local offset_x = (window_w - total_w * scale) / 2
    local offset_y = (window_h - total_h * scale) / 2

    local elements = {}

    for row = 0, rows - 1 do
        for col = 0, columns - 1 do
            local x = offset_x + (margin + col * (component_w + column_gap)) * scale
            local y = offset_y + (margin + row * (component_h + row_gap)) * scale

            table.insert(elements, {
                x = x,
                y = y,
                width = component_w * scale,
                height = component_h * scale,
            })
        end
    end

    return elements, total_w * scale
end

jumpdrive.update_formspec = function(meta)
    local formspec_w = 9
    local formspec_h = 4.5

    local layout = calculateLayout(formspec_w, formspec_h, 4, 2, 1.5, 1, 0.5, 1, 0.5)

    local fields = {
        {
            name = "x",
            label = "X",
            default = meta:get_int("x"),
        },
        {
            name = "y",
            label = "Y",
            default = meta:get_int("y"),
        },
        {
            name = "z",
            label = "Z",
            default = meta:get_int("z"),
        },
        {
            name = "radius",
            label = "Radius",
            default = meta:get_int("radius"),
        },
    }

    -- Define buttons
    local buttons = {
        {
            type = "button_exit",
            name = "jump",
            label = "Jump",
        },
        {
            type = "button_exit",
            name = "show",
            label = "Show",
        },
        {
            type = "button_exit",
            name = "save",
            label = "Save",
        },
        {
            type = "button",
            name = "reset",
            label = "Reset",
        },
    }

    local elements = {
        formspec_version = 11,
        {
            type = "size",
            w = formspec_w,
            h = formspec_h,
        },
    }

    -- Add input fields
    for i, field in ipairs(fields) do
        local pos = layout[i]

        table.insert(elements, {
            type = "field",
            name = field.name,
            label = field.label,
            default = field.default,
            x = pos.x,
            y = pos.y,
            w = pos.width,
            h = pos.height,
        })
    end

    -- Add buttons
    for i, button in ipairs(buttons) do
        local pos = layout[#fields + i]

        table.insert(elements, {
            type = button.type,
            name = button.name,
            label = button.label,
            x = pos.x,
            y = pos.y,
            w = pos.width,
            h = pos.height,
        })
    end

    local formspec = formspec_ast.ast_to_formspec(elements)

    meta:set_string("formspec", formspec)
end
