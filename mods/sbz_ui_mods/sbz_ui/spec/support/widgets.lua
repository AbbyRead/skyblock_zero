-- Helpers for inspecting the widget tables the flow stub builds.
-- Stub widgets are plain tables with a `type`; children sit in the array part.

local M = {}

---Visit every node depth-first, expanding flow_extras.Grid cells. Stop when `fn` returns true.
---@param node any
---@param fn fun(node: table): boolean?
---@return boolean stopped
function M.walk(node, fn)
    if type(node) ~= "table" then return false end
    if node.type and fn(node) then return true end

    if node.type == "Grid" and node.children_by_index then
        for i = 1, node.w * node.h do
            if M.walk(node.children_by_index(i), fn) then return true end
        end
    end
    -- maxn: builders leave holes where an optional child is nil
    for i = 1, table.maxn(node) do
        if M.walk(node[i], fn) then return true end
    end
    return false
end

---@param tree table
---@param pred fun(node: table): boolean
---@return table[]
function M.find_all(tree, pred)
    local found = {}
    M.walk(tree, function(node)
        if pred(node) then found[#found + 1] = node end
    end)
    return found
end

---@param tree table
---@param pred fun(node: table): boolean
---@return table?
function M.find(tree, pred)
    local found
    M.walk(tree, function(node)
        if pred(node) then
            found = node
            return true
        end
    end)
    return found
end

---Match nodes by any combination of fields; a string pattern field matches with find().
---@param tree table
---@param query table<string, any> e.g. { type = "Button", label = "All" }
---@return table[]
function M.query(tree, query)
    return M.find_all(tree, function(node)
        for key, want in pairs(query) do
            local have = node[key]
            if type(want) == "function" then
                if not want(have) then return false end
            elseif have ~= want then
                return false
            end
        end
        return true
    end)
end

---@param tree table
---@param query table<string, any>
---@return table?
function M.first(tree, query)
    return M.query(tree, query)[1]
end

---Texts of every Label in the tree.
---@param tree table
---@return string[]
function M.labels(tree)
    local out = {}
    M.walk(tree, function(node)
        if node.type == "Label" and node.label then out[#out + 1] = node.label end
    end)
    return out
end

---True when some label contains `text` (plain match).
---@param tree table
---@param text string
---@return boolean
function M.has_label(tree, text)
    for _, label in ipairs(M.labels(tree)) do
        if label:find(text, 1, true) then return true end
    end
    return false
end

---Fire a widget's on_event the way flow does.
---@param widget table
---@param player table
---@param ctx table
---@return any
function M.click(widget, player, ctx)
    assert(widget, "widget not found")
    assert(widget.on_event, "widget has no on_event: " .. tostring(widget.type))
    return widget.on_event(player, ctx)
end

return M
