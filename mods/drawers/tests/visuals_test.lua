-- Run from the mod root: lua5.1 tests/visuals_test.lua

local regs, lbms, entities, refreshed = {}, {}, {}, {}
local meta_d = {}
local meta = {}
function meta.get_string(_self, k) local v = meta_d[k]; return type(v) == "string" and v or "" end
function meta.get_int(_self, k) local v = meta_d[k]; return type(v) == "number" and v or 0 end
function meta.set_string(_self, k, v) meta_d[k] = tostring(v) end
function meta.set_int(_self, k, v) meta_d[k] = math.floor(v) end

local node_name = "drawers:d4"
local groups = { ["drawers:d1"] = 1, ["drawers:d2"] = 2, ["drawers:d4"] = 4 }
core = {
    get_translator = function() return function(s) return s end end,
    get_node_or_nil = function() return { name = node_name } end,
    get_item_group = function(n) return groups[n] or 0 end,
    get_meta = function() return meta end,
    register_entity = function(n, d) entities[n] = d end,
    register_lbm = function(d) lbms[#lbms + 1] = d end,
    registered_items = {},
}
node_visuals = {
    register = function(n, d) regs[n] = d end,
    refresh = function(p) refreshed[#refreshed + 1] = p end,
}
drawers = {}
dofile("slots.lua")
dofile("visuals.lua")

local function check(c, m) if not c then error("FAIL: " .. m, 2) end end

for name, n in pairs(groups) do
    drawers.register_visuals(name)
    local d = regs[name]
    check(d and d.items and d.on_punch and d.on_rightclick, name .. " def")
    check(d.max == n and d.depth == 0.45 and d.face == "front", name .. " keys")
    node_name = name
    for k in pairs(meta_d) do meta_d[k] = nil end
    local sfx = n == 1 and function() return "" end or tostring
    for i = 1, n do meta_d["entity_infotext" .. sfx(i)] = "Empty" end
    local list = d.items({ x = 0, y = 0, z = 0 })
    check(#list == n, name .. " count")
    for i = 1, n do
        check(list[i].pointable and list[i].item == nil and list[i].scale == 0.6859, name .. " empty entry")
        check(list[i].infotext == "Empty\n\n\n\n\n", name .. " empty infotext")
    end
    meta_d["name" .. sfx(1)] = "default:stone"
    meta_d["entity_infotext" .. sfx(1)] = "Stone 5"
    list = d.items({ x = 0, y = 0, z = 0 })
    check(list[1].item == "default:stone" and list[1].pointable and list[1].scale == 0.6859, name .. " filled")
    check(list[1].infotext == "Stone 5\n\n\n\n\n", name .. " filled infotext")
end
check(#lbms == 1 and entities["drawers:visual"], "lbm/entity")
local removed = false
entities["drawers:visual"].on_activate({ object = { remove = function() removed = true end } })
check(removed, "legacy stub removes itself")
-- Bare-hand rightclick walks inventory slots 1..N only.
do
    node_name = "drawers:d4"
    for k in pairs(meta_d) do meta_d[k] = nil end
    meta_d.name1 = "default:stone"
    core.is_protected = function() return false end
    local real_insert = drawers.slots.try_insert
    local tried = {}
    drawers.slots.try_insert = function(_, _, stack) tried[#tried + 1] = stack; return stack, 0 end

    local N, lists = 5, { main = {} }
    for i = 1, N do lists.main[i] = "stack" .. i end
    local inv = { sets = 0 }
    function inv.get_size(_self, l) return #lists[l] end
    function inv.get_stack(_self, l, i)
        check(lists[l][i] ~= nil, "get_stack index in 1.." .. N .. ", got " .. tostring(i))
        return lists[l][i]
    end
    function inv:set_stack(l, i)
        check(lists[l][i] ~= nil, "set_stack index in 1.." .. N .. ", got " .. tostring(i))
        self.sets = self.sets + 1
    end
    local clicker = {
        get_player_name = function() return "p" end,
        get_player_control = function() return { sneak = false } end,
        get_wielded_item = function() return { get_name = function() return "" end } end,
        get_inventory = function() return inv end,
    }
    drawers.register_visuals("drawers:d4")
    regs["drawers:d4"].on_rightclick({ x = 0, y = 0, z = 0 }, 1, clicker)
    check(#tried == N and inv.sets == N, "bare hand visits each main slot once")
    check(tried[1] == "stack1" and tried[N] == "stack" .. N, "bare hand order 1..N")
    drawers.slots.try_insert = real_insert
end
print("visuals_test ok")
