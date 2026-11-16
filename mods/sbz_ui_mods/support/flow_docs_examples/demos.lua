-- Gives invisible helper elements (styles, colors, ...) something to affect.

local gui = flow.widgets
local M = {}

local function sample(kind, name)
    if kind == "label" then
        return
    elseif kind == "button" then
        return gui.Button({ name = name, label = name or "Button" })
    elseif kind == "image_button" then
        return gui.ImageButton({
            name = name,
            w = 2,
            h = 1,
            texture_name = "air.png",
            label = "Image button",
        })
    elseif kind == "field" then
        return gui.Field({ name = name, label = "Field" })
    elseif kind == "checkbox" then
        return gui.Checkbox({ name = name, label = "Checkbox" })
    elseif kind == "list" then
        return gui.List({
            inventory_location = "current_player",
            list_name = "main",
            w = 4,
            h = 1,
        })
    elseif kind == "list_craft" then
        return gui.List({
            inventory_location = "current_player",
            list_name = "craft",
            w = 3,
            h = 1,
        })
    elseif kind == "scrollbar" then
        return gui.Scrollbar({
            name = "demo_scrollbar",
            orientation = "horizontal",
            w = 6,
            h = 0.6,
        })
    elseif kind == "table2" then
        return gui.Table({
            name = "demo_table",
            w = 6,
            h = 2,
            cells = { "Alice", "10", "Bob", "7", "Carol", "3" },
        })
    elseif kind == "table1" then
        return gui.Table({
            name = "demo_table",
            w = 6,
            h = 2,
            cells = { "Alice", "Bob", "Carol" },
        })
    end
end

local function style_kinds(selectors)
    local kinds = {}
    for _, sel in ipairs(selectors or {}) do
        local base = sel:match("^[^:]*")
        if base == "image_button" or base == "label" or base == "field" or base == "checkbox" then
            kinds[#kinds + 1] = { base }
        else
            kinds[#kinds + 1] = { "button" }
        end
    end
    return kinds
end

-- Each handler returns lists of {kind, name} to put before and after the node.
local handlers = {
    bgcolor = function()
        return {}, { { "label" } }
    end,
    background = function()
        return {}, { { "label" } }
    end,
    background9 = function()
        return {}, { { "label" } }
    end,
    listcolors = function()
        return {}, { { "list" } }
    end,
    listring = function()
        return { { "list" }, { "list_craft" } }, {}
    end,
    set_focus = function(n)
        return {}, { { "field", n.name } }
    end,
    field_close_on_enter = function(n)
        return { { "field", n.name } }, {}
    end,
    field_enter_after_edit = function(n)
        return { { "field", n.name } }, {}
    end,
    tooltip = function(n)
        return { { "button", n.gui_element_name } }, {}
    end,
    style = function(n)
        local after = {}
        for _, sel in ipairs(n.selectors or {}) do
            after[#after + 1] = { "button", sel }
        end
        return {}, after
    end,
    style_type = function(n)
        return {}, style_kinds(n.selectors)
    end,
    scrollbaroptions = function()
        return {}, { { "scrollbar" } }
    end,
    tablecolumns = function()
        return {}, { { "table2" } }
    end,
    tableoptions = function()
        return {}, { { "table1" } }
    end,
}

-- Return the (possibly wrapped) root and whether demo elements were added.
function M.wrap(root)
    local nodes
    if handlers[root.type] then
        nodes = { root }
    elseif root.type == "vbox" and #root > 0 then
        for _, node in ipairs(root) do
            if not handlers[node.type] then return root, false end
        end
        nodes = root
    else
        return root, false
    end

    local seen = {}
    local function collect(specs, out)
        for _, spec in ipairs(specs) do
            local key = spec[1] .. ":" .. tostring(spec[2])
            if not seen[key] then
                seen[key] = true
                out[#out + 1] = sample(spec[1], spec[2])
            end
        end
    end

    local before, after = {}, {}
    for _, node in ipairs(nodes) do
        local b, a = handlers[node.type](node)
        collect(b, before)
        collect(a, after)
    end

    local res = {}
    for _, list in ipairs({ before, nodes, after }) do
        for _, node in ipairs(list) do
            res[#res + 1] = node
        end
    end
    return gui.VBox(res), true
end

return M
