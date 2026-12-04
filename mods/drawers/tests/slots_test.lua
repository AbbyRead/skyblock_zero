-- Run from the mod root: lua5.1 tests/slots_test.lua

local nodes, metas, drops, sounds = {}, {}, {}, {}
local function key(p) return p.x .. "," .. p.y .. "," .. p.z end

local function new_meta()
    local m = { d = {} }
    function m:get_string(k) local v = self.d[k]; return type(v) == "string" and v or "" end
    function m:get_int(k) local v = self.d[k]; return type(v) == "number" and v or 0 end
    function m:set_string(k, v) self.d[k] = tostring(v) end
    function m:set_int(k, v) self.d[k] = v >= 0 and math.floor(v) or math.ceil(v) end
    return m
end

local stack_max = { ["default:stone"] = 99, ["default:pick"] = 1 }

function ItemStack(s)
    local o = { name = "", count = 0 }
    if type(s) == "table" then
        o.name, o.count, o.meta = s.name, s.count, s.meta
    elseif s and s ~= "" then
        o.name, o.count = s, 1
    end
    function o:get_name() return self.name end
    function o:get_count() return self.count end
    function o:set_count(c) self.count = c; if c == 0 then self.name = "" end end
    function o:get_stack_max() return stack_max[self.name] or 99 end
    function o:take_item(n) self.count = self.count - n; if self.count <= 0 then self.name = ""; self.count = 0 end end
    function o:get_meta()
        local keys = self.meta or {}
        return { get_keys = function() return keys end }
    end
    return o
end
local function stk(name, n, meta) return ItemStack({ name = name, count = n, meta = meta }) end

core = {
    get_translator = function() return function(s) return s end end,
    get_node_or_nil = function(p) return nodes[key(p)] end,
    get_item_group = function(name, g)
        return (name:match("^drawers:d(%d)$") and g == "drawer") and tonumber(name:match("%d")) or 0
    end,
    get_meta = function(p) metas[key(p)] = metas[key(p)] or new_meta(); return metas[key(p)] end,
    registered_items = { ["default:stone"] = { description = "Stone" } },
    log = function() end,
    find_node_near = function() return nil end,
    item_drop = function(s, _, p) drops[#drops + 1] = { stack = s, pos = p } end,
    sound_play = function(n, o) sounds[#sounds + 1] = { n, o } end,
}
vector = {
    offset = function(p, x, y, z) return { x = p.x + x, y = p.y + y, z = p.z + z } end,
}
drawers = { gen_info_text = function(d, c, f, m) return d .. " " .. c .. "/" .. f .. "x" .. m end }

local slots = dofile("slots.lua")

local fails, total = 0, 0
local function eq(a, b, msg)
    total = total + 1
    if a ~= b then fails = fails + 1; print("FAIL " .. msg .. ": got " .. tostring(a) .. ", want " .. tostring(b)) end
end

local function mk(pos, ntype, factor)
    nodes[key(pos)] = { name = "drawers:d" .. ntype }
    local m = core.get_meta(pos)
    for i = 1, ntype do
        local v = ntype == 1 and "" or tostring(i)
        m:set_string("name" .. v, ""); m:set_int("count" .. v, 0)
        m:set_int("max_count" .. v, 0); m:set_int("base_stack_max" .. v, 0)
        m:set_int("stack_max_factor" .. v, factor)
    end
    return m
end

-- key suffixes
local p1, p2, p4 = { x = 1, y = 0, z = 0 }, { x = 2, y = 0, z = 0 }, { x = 4, y = 0, z = 0 }
local m1, m4 = mk(p1, 1, 4), mk(p4, 4, 4)
mk(p2, 2, 4)
eq(slots.type(p1), 1, "type 1"); eq(slots.type(p4), 4, "type 4")
eq(slots.type({ x = 9, y = 9, z = 9 }), nil, "type unloaded")
eq(slots.suffix(p1, 1), "", "suffix 1-slot"); eq(slots.suffix(p2, 2), "2", "suffix 2-slot")
eq(slots.suffix(p2, 3), nil, "suffix out of range")
eq(slots.slot_of(""), 1, "slot_of ''"); eq(slots.slot_of("2"), 2, "slot_of '2'"); eq(slots.slot_of(3), 3, "slot_of 3")
local n = 0; for _ in slots.each(p4) do n = n + 1 end
eq(n, 4, "each 4")

-- insert into empty 1-slot
local left, ins = slots.try_insert(p1, 1, stk("default:stone", 10), true)
eq(left:get_count(), 0, "leftover empty"); eq(ins, 10, "inserted")
eq(m1:get_int("count"), 10, "count key unsuffixed"); eq(m1:get_string("name"), "default:stone", "name key")
eq(m1:get_int("max_count"), 396, "max_count"); eq(m1:get_int("base_stack_max"), 99, "base_stack_max")
eq(m1:get_string("entity_infotext"), "Stone 10/4x99", "infotext no newline padding")

-- sneak insert adds one
left, ins = slots.try_insert(p1, 1, stk("default:stone", 10), false)
eq(ins, 1, "single insert")
eq(left:get_count(), 9, "single leftover")
eq(m1:get_int("count"), 11, "count after single")

-- overflow
left = slots.try_insert(p1, 1, stk("default:stone", 500), true)
eq(left:get_count(), 115, "overflow leftover"); eq(m1:get_int("count"), 396, "full")
eq(slots.can_insert(p1, 1, stk("default:stone", 5)), 0, "full can_insert")
eq(slots.can_insert(p1, 1, stk("default:pick", 1)), 0, "other item rejected")
left, ins = slots.try_insert(p1, 1, stk("default:pick", 1), true)
eq(ins, 0, "no insert other item"); eq(left:get_count(), 1, "returned unchanged")

-- rejects: meta items, empty stack
eq(slots.can_insert(p2, 1, stk("default:stone", 5, { "description" })), 0, "meta rejected")
eq(slots.can_insert(p2, 1, ItemStack("")), 0, "empty stack")
-- unstackable into empty slot
eq(slots.can_insert(p2, 1, stk("default:pick", 1)), 0, "unstackable rejected (old behavior)")
-- compressed stack capped at stack_max * factor
eq(slots.can_insert(p4, 2, stk("default:stone", 1000)), 396, "empty slot cap")

-- multi-slot suffixes
slots.try_insert(p4, 3, stk("default:stone", 7), true)
eq(m4:get_int("count3"), 7, "count3"); eq(m4:get_string("name3"), "default:stone", "name3")
eq(m4:get_int("count"), 0, "no unsuffixed key"); eq(m4:get_string("entity_infotext3"), "Stone 7/4x99", "infotext3")
eq(m4:get_int("count1"), 0, "slot 1 untouched")

-- take
local t = slots.take_items(p4, 3, 5)
eq(t:get_count(), 2 + 3, "take 5"); eq(m4:get_int("count3"), 2, "count after take")
t = slots.take_items(p4, 3, 50)
eq(t:get_count(), 2, "take clamped"); eq(m4:get_int("count3"), 0, "count 0")
eq(m4:get_string("name3"), "", "name cleared"); eq(m4:get_string("entity_infotext3"), "Empty 0/4x99", "empty infotext")
eq(m4:get_int("max_count3"), 396, "max_count kept"); eq(m4:get_int("base_stack_max3"), 99, "base kept")
eq(slots.take_items(p4, 3, 1), nil, "take from empty")
eq(slots.take_stack(p4, 3), nil, "take_stack empty")
slots.try_insert(p4, 1, stk("default:stone", 150), true)
eq(slots.take_stack(p4, 1):get_count(), 99, "take_stack full stack"); eq(m4:get_int("count1"), 51, "after take_stack")

-- stack max factor: fractional, drops overflow, truncated on store
local m5 = mk({ x = 5, y = 0, z = 0 }, 2, 4)
local p5 = { x = 5, y = 0, z = 0 }
slots.try_insert(p5, 1, stk("default:stone", 300), true)
local changed = slots.set_stack_max_factor(p5, 1.5)
eq(#changed, 2, "factor changed slots")
eq(m5:get_int("stack_max_factor"), 0, "no unsuffixed key leak")
eq(m5:get_int("stack_max_factor1"), 1, "factor truncated")
eq(m5:get_int("max_count1"), 148, "max_count truncated (148.5)")
eq(m5:get_int("count1"), 148 - 0, "count fits after overload")
local dropped = 0; for _, d in ipairs(drops) do dropped = dropped + d.stack:get_count() end
eq(dropped, 151.5, "dropped overflow (float kept as in old code)")
eq(#drops, 2, "dropped in stacks <= stack max")
eq(drops[1].pos.y, 1, "drop fallback y+1")
eq(m5:get_string("entity_infotext1"), "Stone 148.5/1.5x99", "infotext uses float within call")
eq(m5:get_string("entity_infotext2"), "Empty 0/1.5x0", "empty slot infotext")

-- non-drawer
eq(slots.can_insert({ x = 9, y = 9, z = 9 }, 1, stk("default:stone", 1)), 0, "no drawer can_insert")
ins = select(2, slots.try_insert({ x = 9, y = 9, z = 9 }, 1, stk("default:stone", 1), true))
eq(ins, 0, "no drawer insert")

-- sounds
slots.play_insert_sound(p1); slots.play_take_sound(p1)
eq(sounds[1][1], "gen_slide_brippy_in", "insert sound"); eq(sounds[2][2].gain, 2.0, "take gain")

print(string.format("%d/%d passed", total - fails, total))
os.exit(fails == 0 and 0 or 1)
