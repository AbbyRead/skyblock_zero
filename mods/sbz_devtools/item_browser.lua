-- Item browser: /item_browser places a node; right-click opens a paged,
-- searchable grid of every player-accessible item. Click to take one.
--
-- The item list reuses the player-accessible rule of dump_registry.lua.
-- Each page holds PAGE_SIZE buttons (plus one tooltip each) to keep the
-- formspec small; page with the < > buttons.

local registry = ...

local S = core.get_translator("sbz_devtools")

local M = {}

local NODE_NAME = "sbz_devtools:item_browser"
local FORMNAME = "sbz_devtools:item_browser"
local PAGE_SIZE = 500
local COLS = 10
local CELL = 1.05
local VIEW_H = 7.4
local SCROLL_FACTOR = 0.1
local ALL_MODS = "(all)"
local CATEGORIES = { "nodes", "craftitems", "tools" }

---@class sbz_devtools.BrowserEntry
---@field name string
---@field desc string
---@field mod string

---@class sbz_devtools.BrowserCache
---@field list sbz_devtools.BrowserEntry[] sorted by name
---@field by_name table<string, boolean>
---@field mods string[] sorted, starts with ALL_MODS
---@field mod_set table<string, boolean>

---@class sbz_devtools.BrowserState
---@field search string
---@field mod string
---@field page integer
---@field filtered sbz_devtools.BrowserEntry[]

---@type sbz_devtools.BrowserCache?
local cache
---@type table<string, sbz_devtools.BrowserState>
local states = {}

---Return entries matching a plain-text search (name or description) and a mod.
---@param list sbz_devtools.BrowserEntry[]
---@param search string?
---@param mod string?
---@return sbz_devtools.BrowserEntry[]
function M.filter(list, search, mod)
    search = (search or ""):lower()
    local any_mod = mod == nil or mod == ALL_MODS
    local out = {}
    for _, e in ipairs(list) do
        if
            (any_mod or e.mod == mod)
            and (search == "" or e.name:lower():find(search, 1, true) or e.desc:lower():find(search, 1, true))
        then
            out[#out + 1] = e
        end
    end
    return out
end

---@param count integer
---@return integer
function M.page_count(count)
    return math.max(1, math.ceil(count / PAGE_SIZE))
end

---Return the node position one step in front of a position, on the axis the
---player faces most.
---@param pos vector
---@param yaw number
---@return vector
function M.front_pos(pos, yaw)
    local dir = core.yaw_to_dir(yaw)
    local step = { x = 0, z = 0 }
    if math.abs(dir.x) >= math.abs(dir.z) then
        step.x = dir.x < 0 and -1 or 1
    else
        step.z = dir.z < 0 and -1 or 1
    end
    return vector.round({ x = pos.x + step.x, y = pos.y, z = pos.z + step.z })
end

---Build the item list on first use.
---@return sbz_devtools.BrowserCache
local function get_cache()
    if cache then return cache end

    -- build() is heavier than needed, but runs once per server session.
    local dump = registry.build("item_browser")
    local list, by_name, mod_set, mods = {}, {}, {}, { ALL_MODS }
    for _, category in ipairs(CATEGORIES) do
        for name, info in pairs(dump[category]) do
            if info.player_accessible and name ~= NODE_NAME then
                list[#list + 1] = { name = name, desc = info.description, mod = info.modname }
                by_name[name] = true
                if not mod_set[info.modname] then
                    mod_set[info.modname] = true
                    mods[#mods + 1] = info.modname
                end
            end
        end
    end
    table.sort(list, function(a, b)
        return a.name < b.name
    end)
    table.sort(mods, function(a, b)
        if a == ALL_MODS or b == ALL_MODS then return a == ALL_MODS end
        return a < b
    end)
    mod_set[ALL_MODS] = true

    cache = { list = list, by_name = by_name, mods = mods, mod_set = mod_set }
    return cache
end

---@param state sbz_devtools.BrowserState
---@param c sbz_devtools.BrowserCache
---@return string
function M.build_formspec(state, c)
    local count = #state.filtered
    local pages = M.page_count(count)
    state.page = math.min(math.max(state.page, 1), pages)

    local first = (state.page - 1) * PAGE_SIZE + 1
    local last = math.min(count, first + PAGE_SIZE - 1)
    local rows = math.ceil((last - first + 1) / COLS)
    local scroll_max = math.max(0, math.ceil((rows * CELL - VIEW_H) / SCROLL_FACTOR))

    local mod_index, choices = 1, {}
    for i, m in ipairs(c.mods) do
        choices[i] = core.formspec_escape(m)
        if m == state.mod then mod_index = i end
    end

    local fs = {
        "formspec_version[4]",
        "size[12.4,10]",
        ("field[0.3,0.4;4,0.8;search;;%s]"):format(core.formspec_escape(state.search)),
        "field_close_on_enter[search;false]",
        ("button[4.4,0.4;1.3,0.8;do_search;%s]"):format(core.formspec_escape(S("Search"))),
        ("dropdown[5.8,0.4;3.2,0.8;mod;%s;%d]"):format(table.concat(choices, ","), mod_index),
        "button[9.2,0.4;0.8,0.8;prev;<]",
        ("label[10.15,0.8;%d/%d]"):format(state.page, pages),
        "button[11.3,0.4;0.8,0.8;next;>]",
        ("label[0.3,1.5;%s]"):format(
            core.formspec_escape(S("@1 items. Click an item to take one.", tostring(count)))
        ),
        ("scroll_container[0.3,1.9;11.3,%s;scroll;vertical;%s]"):format(VIEW_H, SCROLL_FACTOR),
    }

    for i = first, last do
        local e = state.filtered[i]
        local n = i - first
        local field = core.formspec_escape("give_" .. e.name)
        local tip = e.name .. (e.desc ~= "" and ("\n" .. e.desc) or "")
        fs[#fs + 1] = ("item_image_button[%s,%s;1,1;%s;%s;]"):format(
            (n % COLS) * CELL,
            math.floor(n / COLS) * CELL,
            core.formspec_escape(e.name),
            field
        )
        fs[#fs + 1] = ("tooltip[%s;%s]"):format(field, core.formspec_escape(tip))
    end

    fs[#fs + 1] = "scroll_container_end[]"
    local thumb = math.floor(VIEW_H / SCROLL_FACTOR + 0.5)
    fs[#fs + 1] = ("scrollbaroptions[min=0;max=%d;thumbsize=%d]"):format(scroll_max, thumb)
    fs[#fs + 1] = ("scrollbar[11.7,1.9;0.4,%s;vertical;scroll;0]"):format(VIEW_H)
    return table.concat(fs)
end

---@param name string
---@param state sbz_devtools.BrowserState
---@param c sbz_devtools.BrowserCache
local function show(name, state, c)
    core.show_formspec(name, FORMNAME, M.build_formspec(state, c))
end

---@param name string
local function open(name)
    if not core.check_player_privs(name, { server = true }) then
        core.chat_send_player(name, S("You need the server privilege to use the item browser."))
        return
    end
    local c = get_cache()
    local state = states[name]
    if not state then
        state = { search = "", mod = ALL_MODS, page = 1, filtered = c.list }
        states[name] = state
    end
    show(name, state, c)
end

---@param player core.PlayerObjectRef
---@param item string
local function give(player, item)
    local left = player:get_inventory():add_item("main", ItemStack(item))
    if not left:is_empty() then core.add_item(player:get_pos(), left) end
    core.chat_send_player(player:get_player_name(), S("Gave 1 x @1", item))
end

core.register_node(NODE_NAME, {
    description = S("Item Browser (devtools)"),
    tiles = { "[fill:16x16:#2a1a4a^[fill:12x12:2,2:#e0a030" },
    groups = { oddly_breakable_by_hand = 3, not_in_creative_inventory = 1 },
    on_rightclick = function(_, _, clicker)
        if clicker and clicker:is_player() then open(clicker:get_player_name()) end
    end,
})

core.register_chatcommand("item_browser", {
    description = S("Place an item browser node in front of you; right-click it to browse items. Debugging only."),
    privs = { server = true },
    func = function(name)
        local player = core.get_player_by_name(name)
        if not player then return false, S("Player not found.") end

        local pos = M.front_pos(player:get_pos(), player:get_look_horizontal())
        local node = core.get_node_or_nil(pos)
        if not node then return false, S("The target area is not loaded.") end
        if node.name ~= "air" then return false, S("The space in front of you is occupied.") end

        core.set_node(pos, { name = NODE_NAME })
        return true, S("Item browser placed at @1.", core.pos_to_string(pos))
    end,
})

core.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= FORMNAME then return end
    local name = player:get_player_name()
    if not core.check_player_privs(name, { server = true }) then return true end
    if fields.quit then
        states[name] = nil
        return true
    end

    local state = states[name]
    if not state then return true end
    local c = get_cache()

    -- Validate against the cache; field names come from the client.
    for field in pairs(fields) do
        local item = field:match("^give_(.+)$")
        if item and c.by_name[item] then
            give(player, item)
            return true
        end
    end

    local submit = fields.do_search or fields.key_enter_field == "search"
    local new_mod = fields.mod and c.mod_set[fields.mod] and fields.mod ~= state.mod
    if not (submit or new_mod or fields.prev or fields.next) then return true end

    -- Take the typed search with any redraw so a dropdown change keeps it.
    local search = type(fields.search) == "string" and fields.search:trim() or state.search
    if search ~= state.search or new_mod then
        state.search = search
        if new_mod then state.mod = fields.mod end
        state.filtered = M.filter(c.list, state.search, state.mod)
        state.page = 1
    end
    if fields.prev then state.page = state.page - 1 end
    if fields.next then state.page = state.page + 1 end

    show(name, state, c)
    return true
end)

core.register_on_leaveplayer(function(player)
    states[player:get_player_name()] = nil
end)

return M
