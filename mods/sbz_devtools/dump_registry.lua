-- Registry dump for migration checks: /dump_registry [label]
--
-- Player-accessible rule (field "player_accessible"):
--   1. The item has a non-empty description (escape sequences stripped), and
--   2. it is not in group not_in_creative_inventory, unless it is the output of
--      a craft (core crafts, sbz_api.recipe machine crafts) or is listed in a
--      progression unlock table (keys of sbz_progression/init.lua tables
--      that map item names to "qid_*" ids; those tables are file-local, so
--      they are read from the source text, see read_progression_items).
-- Keep this text in sync with the command help below.

local M = {}

local ARRAY_MT = {}

---Mark a table as a JSON array so an empty one encodes as [].
---@param t table?
---@return table
function M.array(t)
    return setmetatable(t or {}, ARRAY_MT)
end

---Remove color and translation escape sequences.
---@param s any
---@return string
function M.strip_escapes(s)
    if type(s) ~= "string" then return "" end
    s = s:gsub("\27%b()", ""):gsub("\27%a", "")
    return s
end

local ESCAPES = {
    ['"'] = '\\"',
    ["\\"] = "\\\\",
    ["\n"] = "\\n",
    ["\r"] = "\\r",
    ["\t"] = "\\t",
    ["\b"] = "\\b",
    ["\f"] = "\\f",
}

---@param s string
---@return string
function M.json_string(s)
    return '"'
        .. s:gsub('[%c"\\\127]', function(c)
            return ESCAPES[c] or string.format("\\u%04x", c:byte())
        end)
        .. '"'
end

local function is_array(t)
    if getmetatable(t) == ARRAY_MT then return true end
    local n = 0
    for _ in pairs(t) do
        n = n + 1
    end
    return n > 0 and n == #t
end

local function sorted_keys(t)
    local keys = {}
    for k in pairs(t) do
        keys[#keys + 1] = k
    end
    table.sort(keys, function(a, b)
        return tostring(a) < tostring(b)
    end)
    return keys
end

local function encode_number(n)
    if n ~= n or n == math.huge or n == -math.huge then return "null" end
    if n == math.floor(n) and math.abs(n) < 2 ^ 53 then return string.format("%d", n) end
    return string.format("%.14g", n)
end

---Encode a value as JSON with sorted object keys. Tables nested deeper than
---`expand` levels are written on one line.
---@param v any
---@param expand integer? levels written multi-line (default 2)
---@return string
function M.encode(v, expand)
    expand = expand or 2
    local out = {}

    local function put(val, depth)
        assert(depth < 64, "encode: nesting too deep")
        local t = type(val)
        if t == "string" then
            out[#out + 1] = M.json_string(val)
        elseif t == "number" then
            out[#out + 1] = encode_number(val)
        elseif t == "boolean" then
            out[#out + 1] = tostring(val)
        elseif t ~= "table" then
            out[#out + 1] = "null"
        else
            local arr = is_array(val)
            local keys = arr and nil or sorted_keys(val)
            local n = arr and #val or #keys
            local open, close = "{", "}"
            if arr then
                open, close = "[", "]"
            end
            if n == 0 then
                out[#out + 1] = open .. close
                return
            end

            local multi = depth < expand
            local pad = multi and ("\n" .. string.rep("  ", depth + 1)) or ""
            out[#out + 1] = open
            for i = 1, n do
                out[#out + 1] = (i > 1 and "," or "") .. pad
                if arr then
                    put(val[i], depth + 1)
                else
                    local k = keys[i]
                    out[#out + 1] = M.json_string(tostring(k)) .. (multi and ": " or ":")
                    put(val[k], depth + 1)
                end
            end
            out[#out + 1] = (multi and ("\n" .. string.rep("  ", depth)) or "") .. close
        end
    end

    put(v, 0)
    return table.concat(out)
end

---@param label any
---@return boolean
function M.valid_label(label)
    return type(label) == "string" and #label > 0 and #label <= 64 and label:match("^[%w_.%-]+$") ~= nil
end

---Return the registering mod of an item/entity/lbm/abm definition.
---@param name string?
---@param def table
---@return string
function M.modname_of(name, def)
    if type(def.mod_origin) == "string" and def.mod_origin ~= "" then return def.mod_origin end
    return name and name:match("^:?([^:]+):") or "builtin"
end

---Apply the player-accessible rule (see top of file).
---@param name string
---@param def table
---@param unlocked table<string, boolean> craft outputs and unlock table items
---@return boolean
function M.is_accessible(name, def, unlocked)
    if M.strip_escapes(def.description):match("^%s*$") then return false end
    local hidden = def.groups and (tonumber(def.groups.not_in_creative_inventory) or 0) > 0
    return not hidden or unlocked[name] == true
end

---Return a sorted copy of a list of strings.
---@param list any
---@return string[]
function M.sorted_strings(list)
    local copy = {}
    if type(list) == "string" then list = { list } end
    for _, v in ipairs(type(list) == "table" and list or {}) do
        copy[#copy + 1] = tostring(v)
    end
    table.sort(copy)
    return copy
end

---Sort entries by name, then modname, keeping input order for ties.
---@param list table[]
---@return table[]
function M.sort_entries(list)
    for i, e in ipairs(list) do
        e._i = i
    end
    table.sort(list, function(a, b)
        if a.name ~= b.name then return a.name < b.name end
        if a.modname ~= b.modname then return a.modname < b.modname end
        return a._i < b._i
    end)
    for _, e in ipairs(list) do
        e._i = nil
    end
    return list
end

if not core then return M end

local S = core.get_translator("sbz_devtools")

local ITEM_CATEGORY = { node = "nodes", craft = "craftitems", tool = "tools" }

---Return item names that are craft outputs or in a progression unlock table.
---@return table<string, boolean>
local function collect_unlocked()
    local unlocked = {}

    for name in pairs(core.registered_items) do
        if name ~= "" and core.get_all_craft_recipes(name) then unlocked[name] = true end
    end

    -- Machine crafts (crushers, furnaces, ...) are not core crafts.
    local crafts = sbz_api and sbz_api.recipe and sbz_api.recipe.registered_crafts
    for _, craft in ipairs(crafts or {}) do
        local name = ItemStack(craft.output or ""):get_name()
        if name ~= "" then unlocked[name] = true end
    end

    -- Heuristic: scan the file-local unlock tables for ["item"] = "qid_*".
    local path = core.get_modpath("sbz_progression")
    local f = path and io.open(path .. "/init.lua", "r")
    if f then
        for line in f:lines() do
            local item = line:match('^%s*%["([^"]+)"%]%s*=%s*"qid_')
            if item then unlocked[item] = true end
        end
        f:close()
    end

    return unlocked
end

---Return the sorted names of all player-accessible nodes (see top of file).
---@return string[]
function M.accessible_nodes()
    local unlocked = collect_unlocked()
    local names = {}
    for name, def in pairs(core.registered_nodes) do
        if M.is_accessible(name, def, unlocked) then names[#names + 1] = name end
    end
    table.sort(names)
    return names
end

local function collect_items(unlocked)
    local result = { nodes = {}, craftitems = {}, tools = {}, other_items = {} }
    for name, def in pairs(core.registered_items) do
        local groups = {}
        for g, v in pairs(def.groups or {}) do
            groups[g] = v
        end
        local category = result[ITEM_CATEGORY[def.type] or "other_items"]
        category[name] = {
            description = M.strip_escapes(def.description),
            groups = groups,
            modname = M.modname_of(name, def),
            player_accessible = M.is_accessible(name, def, unlocked),
        }
    end
    return result
end

local function collect_entities(registry)
    local result = {}
    for name, def in pairs(registry or {}) do
        local callbacks = {}
        for k, v in pairs(def) do
            if type(v) == "function" then callbacks[#callbacks + 1] = k end
        end
        table.sort(callbacks)
        result[name] = {
            callbacks = M.array(callbacks),
            modname = M.modname_of(name, def),
            visual = type(def.initial_properties) == "table" and def.initial_properties.visual or def.visual,
        }
    end
    return result
end

local function collect_lbms()
    local list = {}
    for _, def in ipairs(core.registered_lbms) do
        list[#list + 1] = {
            name = def.name or "",
            modname = M.modname_of(nil, def),
            nodenames = M.array(M.sorted_strings(def.nodenames)),
            run_at_every_load = def.run_at_every_load and true or false,
        }
    end
    return M.array(M.sort_entries(list))
end

local function collect_abms()
    local list = {}
    for _, def in ipairs(core.registered_abms) do
        list[#list + 1] = {
            name = def.label or "",
            modname = M.modname_of(nil, def),
            nodenames = M.array(M.sorted_strings(def.nodenames)),
            neighbors = M.array(M.sorted_strings(def.neighbors)),
            interval = def.interval,
            chance = def.chance,
        }
    end
    return M.array(M.sort_entries(list))
end

---Build the full dump table.
---@param label string
---@return table
function M.build(label)
    local dump = collect_items(collect_unlocked())
    dump.entities = collect_entities(core.registered_entities)
    -- Separate registry used by sbz_pipeworks tube items.
    local pw = rawget(_G, "pipeworks")
    dump.pipeworks_entities = collect_entities(pw and pw.luaentity and pw.luaentity.registered_entities)
    dump.aliases = table.copy(core.registered_aliases)
    dump.lbms = collect_lbms()
    dump.abms = collect_abms()
    dump.meta = {
        label = label,
        game_version = sbz_api and sbz_api.version,
        is_version_dev = sbz_api and sbz_api.is_version_dev or false,
        engine = core.get_version().string,
        mods = M.array(M.sorted_strings(core.get_modnames())),
    }
    return dump
end

---@return string
local function default_label()
    local ok, version = pcall(function()
        local info = core.get_game_info()
        return Settings(info.path .. "/game.conf"):get("version")
    end)
    if ok and M.valid_label(version) then return version end
    return "dev"
end

---Write registry_<label>.json into the world folder.
---@param label string?
---@return boolean ok
---@return string message
function M.write(label)
    label = label ~= nil and label ~= "" and label or default_label()
    if not M.valid_label(label) then return false, "Invalid label, use letters, digits, '_', '.', '-' (max 64)." end

    local dump = M.build(label)
    local path = core.get_worldpath() .. "/registry_" .. label .. ".json"
    if not core.safe_file_write(path, M.encode(dump) .. "\n") then return false, "Could not write " .. path end

    local counts = {}
    for _, key in ipairs({ "nodes", "craftitems", "tools", "other_items", "entities", "aliases" }) do
        counts[#counts + 1] = key .. "=" .. #sorted_keys(dump[key])
    end
    counts[#counts + 1] = "lbms=" .. #dump.lbms
    counts[#counts + 1] = "abms=" .. #dump.abms
    return true, "Wrote " .. path .. " (" .. table.concat(counts, ", ") .. ")"
end

core.register_chatcommand("dump_registry", {
    description = S(
        "Write registry_<label>.json to the world folder (nodes, items, entities, aliases, LBMs, ABMs). "
            .. "player_accessible = has a description and is not hidden from creative, unless it is a craft "
            .. "output or in a progression unlock table. Debugging only."
    ),
    params = "[label]",
    privs = { server = true },
    func = function(_, param)
        return M.write(param:trim())
    end,
})

-- Dump after all mods loaded so loop/helper registrations are included.
-- Machine crafts register on the next step, so wait a bit before writing.
core.register_on_mods_loaded(function()
    if not core.settings:get_bool("sbz_devtools_dump_on_load", false) then return end
    core.after(1, function()
        local _, msg = M.write()
        core.log("action", "[sbz_devtools] " .. msg)
    end)
end)

return M
