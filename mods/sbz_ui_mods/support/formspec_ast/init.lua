formspec_ast = {}

local modpath

if core then
    -- Running inside Luanti.
    formspec_ast.core = core
    modpath = core.get_modpath("formspec_ast")
    assert(core.get_current_modname() == "formspec_ast", "This mod must be called formspec_ast!")
else
    -- Probably running outside Luanti.
    modpath = rawget(_G, "FORMSPEC_AST_PATH") or "."
    local core = {}
    function core.is_yes(str)
        str = str:lower()
        return str == "true" or str == "yes"
    end
    function core.formspec_escape(text)
        if text then
            for _, n in ipairs({ "\\", "]", "[", ";", "," }) do
                text = text:gsub("%" .. n, "\\" .. n)
            end
        end
        return text
    end
    core.log = print
    ---@param str string
    ---@return string
    local function trim(str)
        return (str:gsub("^%s*(.-)%s*$", "%1"))
    end
    string.trim = trim
    -- Mostly copied from https://stackoverflow.com/a/26367080
    ---@generic T
    ---@param obj T
    ---@param s? table Already copied tables.
    ---@return T
    local function copy(obj, s)
        if type(obj) ~= "table" then return obj end
        if s and s[obj] ~= nil then return s[obj] end
        s = s or {}
        local res = {}
        s[obj] = res
        for k, v in pairs(obj) do
            res[table.copy(k, s)] = table.copy(v, s)
        end
        return res
    end
    table.copy = copy
    formspec_ast.core = core
end

formspec_ast.modpath = modpath

dofile(modpath .. "/core.lua")
dofile(modpath .. "/helpers.lua")

formspec_ast.modpath, formspec_ast.core = nil, nil

-- Lazy load safety.lua because I don't think anything actually uses it
---@diagnostic disable-next-line: duplicate-set-field
function formspec_ast.safe_parse(...)
    dofile(modpath .. "/safety.lua")
    return formspec_ast.safe_parse(...)
end

function formspec_ast.safe_interpret(tree)
    return formspec_ast.ast_to_formspec(formspec_ast.safe_parse(tree))
end

-- Aliases for backward compatibility
formspec_ast.parse = formspec_ast.formspec_to_ast
formspec_ast.unparse = formspec_ast.ast_to_formspec
