-- Minimal Luanti engine mock for running sbz_ui outside the game.
-- Covers only what the mod touches; extend it when a spec needs more.

local M = {}

---------------------------------------------------------------------------
-- Lua stdlib additions the engine provides
---------------------------------------------------------------------------

-- luacheck: push ignore 122
local function install_stdlib()
    function string.split(str, sep, include_empty)
        sep = sep or ","
        local out, start = {}, 1
        while true do
            local i, j = str:find(sep, start, true)
            local piece = str:sub(start, (i or 0) - 1)
            if not i then piece = str:sub(start) end
            if piece ~= "" or include_empty then out[#out + 1] = piece end
            if not i then break end
            start = j + 1
        end
        return out
    end

    function string.trim(str)
        return (str:gsub("^%s+", ""):gsub("%s+$", ""))
    end

    function table.copy(value, seen)
        if type(value) ~= "table" then return value end
        seen = seen or {}
        if seen[value] then return seen[value] end
        local out = {}
        seen[value] = out
        for k, v in pairs(value) do
            out[table.copy(k, seen)] = table.copy(v, seen)
        end
        return setmetatable(out, getmetatable(value))
    end

    function table.indexof(list, value)
        for i, v in ipairs(list) do
            if v == value then return i end
        end
        return -1
    end

    function table.key_value_swap(t)
        local out = {}
        for k, v in pairs(t) do
            out[v] = k
        end
        return out
    end

    function table.insert_all(dst, src)
        for _, v in ipairs(src) do
            dst[#dst + 1] = v
        end
        return dst
    end

    function math.round(x)
        return x >= 0 and math.floor(x + 0.5) or math.ceil(x - 0.5)
    end

    function math.sign(x)
        return x > 0 and 1 or (x < 0 and -1 or 0)
    end
end
-- luacheck: pop

---------------------------------------------------------------------------
-- vector
---------------------------------------------------------------------------

local function make_vector()
    local vector = {}
    function vector.new(x, y, z)
        if type(x) == "table" then return { x = x.x, y = x.y, z = x.z } end
        return { x = x or 0, y = y or 0, z = z or 0 }
    end
    function vector.round(v)
        return { x = math.round(v.x), y = math.round(v.y), z = math.round(v.z) }
    end
    function vector.equals(a, b)
        return a.x == b.x and a.y == b.y and a.z == b.z
    end
    return vector
end

---------------------------------------------------------------------------
-- Serialization (round-trip only; the JSON functions reuse it)
---------------------------------------------------------------------------

local function serialize_value(value)
    local kind = type(value)
    if kind == "table" then
        local parts = {}
        for k, v in pairs(value) do
            parts[#parts + 1] = "[" .. serialize_value(k) .. "]=" .. serialize_value(v)
        end
        return "{" .. table.concat(parts, ",") .. "}"
    elseif kind == "string" then
        return string.format("%q", value)
    end
    return tostring(value)
end

local function deserialize(str)
    if type(str) ~= "string" then return nil end
    local chunk = loadstring(str)
    if not chunk then return nil end
    setfenv(chunk, {})
    local ok, value = pcall(chunk)
    return ok and value or nil
end

---------------------------------------------------------------------------
-- ItemStack: userdata, like the engine, so `type(x) == "userdata"` checks work
---------------------------------------------------------------------------

local function make_itemstack(env)
    local data = setmetatable({}, { __mode = "k" })
    local methods = {}

    -- Metadata is written as `"\1key\2value\3..."` like the engine, so it survives
    -- to_string() and ItemStack(str).
    local function encode_meta(meta)
        local keys = {}
        for key in pairs(meta) do
            keys[#keys + 1] = key
        end
        table.sort(keys)
        local parts = {}
        for _, key in ipairs(keys) do
            parts[#parts + 1] = "\1" .. key .. "\2" .. meta[key] .. "\3"
        end
        return table.concat(parts)
    end

    local function decode_meta(text)
        local meta = {}
        for key, value in text:gmatch("\1([^\2]*)\2([^\3]*)\3") do
            meta[key] = value
        end
        return meta
    end

    local function quote(text)
        return '"' .. text:gsub("[\\\"]", "\\%0") .. '"'
    end

    local function unquote(text)
        return (text:sub(2, -2):gsub("\\(.)", "%1"))
    end

    local function new(name, count, wear, meta)
        local proxy = newproxy(true)
        getmetatable(proxy).__index = methods
        getmetatable(proxy).__tostring = function(self)
            return methods.to_string(self)
        end
        data[proxy] = { name = name or "", count = count or 0, wear = wear or 0, meta = meta or {} }
        if data[proxy].name == "" then data[proxy].count = 0 end
        return proxy
    end

    local function parse(arg)
        if arg == nil then return new() end
        if type(arg) == "userdata" then
            local d = data[arg]
            return new(d.name, d.count, d.wear, table.copy(d.meta))
        end
        if type(arg) == "table" then return new(arg.name, arg.count or 1, arg.wear) end
        local name, count, wear, rest = tostring(arg):match('^(%S+)%s*(%d*)%s*(%d*)%s*(.-)$')
        if not name then return new() end
        local meta = rest:sub(1, 1) == '"' and decode_meta(unquote(rest)) or nil
        return new(name, count ~= "" and tonumber(count) or 1, tonumber(wear), meta)
    end

    ---Aliases resolve to the real name, as in the engine
    function methods.get_name(self)
        local name = data[self].name
        return env.core.registered_aliases[name] or name
    end
    function methods.get_meta(self)
        local fields = data[self].meta
        return {
            get = function(_, key)
                return fields[key]
            end,
            get_string = function(_, key)
                return fields[key] or ""
            end,
            set_string = function(_, key, value)
                fields[key] = value ~= "" and value or nil
            end,
        }
    end
    function methods.get_count(self)
        return data[self].count
    end
    function methods.get_wear(self)
        return data[self].wear
    end
    function methods.set_wear(self, wear)
        data[self].wear = wear
        return true
    end
    function methods.is_empty(self)
        return data[self].name == "" or data[self].count <= 0
    end
    function methods.set_count(self, count)
        data[self].count = count
        if count <= 0 then data[self].name = "" end
        return true
    end
    function methods.set_name(self, name)
        data[self].name = name
        return true
    end
    function methods.clear(self)
        data[self].name, data[self].count, data[self].wear, data[self].meta = "", 0, 0, {}
    end
    function methods.to_string(self)
        local d = data[self]
        if d.name == "" or d.count <= 0 then return "" end
        local meta = encode_meta(d.meta)
        local s = d.name
        if d.count ~= 1 or d.wear ~= 0 or meta ~= "" then s = s .. " " .. d.count end
        if d.wear ~= 0 or meta ~= "" then s = s .. " " .. d.wear end
        if meta ~= "" then s = s .. " " .. quote(meta) end
        return s
    end
    function methods.get_definition(self)
        return env.core.registered_items[data[self].name] or {}
    end
    function methods.get_description(self)
        local d = data[self]
        local custom = d.meta.description
        if custom then return custom end
        local def = env.core.registered_items[d.name]
        return def and def.description or d.name
    end
    function methods.get_short_description(self)
        local d = data[self]
        if d.meta.short_description then return d.meta.short_description end
        local def = env.core.registered_items[d.name]
        if def and def.short_description then return def.short_description end
        return methods.get_description(self):match("^[^\n]*")
    end
    function methods.get_stack_max(self)
        local def = env.core.registered_items[data[self].name]
        return def and def.stack_max or 99
    end
    function methods.is_known(self)
        return env.core.registered_items[data[self].name] ~= nil
    end
    function methods.take_item(self, n)
        n = math.min(n or 1, data[self].count)
        local taken = new(data[self].name, n, data[self].wear, table.copy(data[self].meta))
        methods.set_count(self, data[self].count - n)
        return taken
    end
    function methods.add_item(self, other)
        other = parse(other)
        if methods.is_empty(other) then return other end
        if methods.is_empty(self) then
            data[self].name, data[self].wear = data[other].name, data[other].wear
            data[self].meta = table.copy(data[other].meta)
            data[self].count = 0
        elseif data[self].name ~= data[other].name then
            return other
        end
        local room = methods.get_stack_max(self) - data[self].count
        local moved = math.min(room, data[other].count)
        data[self].count = data[self].count + moved
        return new(data[other].name, data[other].count - moved, data[other].wear, table.copy(data[other].meta))
    end
    function methods.item_fits(self, other)
        local left = methods.add_item(parse(self), other)
        return methods.is_empty(left)
    end
    function methods.peek_item(self, n)
        local d = data[self]
        return new(d.name, math.min(n or 1, d.count), d.wear, table.copy(d.meta))
    end
    function methods.to_table(self)
        if methods.is_empty(self) then return nil end
        local d = data[self]
        return { name = d.name, count = d.count, wear = d.wear }
    end
    function methods.equals(self, other)
        return methods.to_string(self) == methods.to_string(other)
    end

    return parse
end

---------------------------------------------------------------------------
-- Inventory and player
---------------------------------------------------------------------------

local function make_inventory(env)
    local lists = {}
    local inv = {}

    local function list_of(name)
        return lists[name]
    end

    local widths = {}
    function inv:set_size(name, size)
        -- Like the engine, size 0 removes the list (and its width)
        if size <= 0 then
            lists[name], widths[name] = nil, nil
            return true
        end
        local list = lists[name] or {}
        for i = #list + 1, size do
            list[i] = env.ItemStack()
        end
        for i = size + 1, #list do
            list[i] = nil
        end
        lists[name] = list
        return true
    end
    function inv:get_size(name)
        return lists[name] and #lists[name] or 0
    end
    function inv:set_width(name, width)
        widths[name] = width
    end
    function inv:get_width(name)
        return widths[name] or 0
    end
    function inv:get_list(name)
        local list = list_of(name)
        if not list then return nil end
        local copy = {}
        for i, stack in ipairs(list) do
            copy[i] = env.ItemStack(stack)
        end
        return copy
    end
    function inv:set_list(name, items)
        local size = lists[name] and #lists[name] or #items
        lists[name] = {}
        for i = 1, size do
            lists[name][i] = env.ItemStack(items[i])
        end
    end
    function inv:get_lists()
        local out = {}
        for name in pairs(lists) do
            out[name] = inv:get_list(name)
        end
        return out
    end
    function inv:get_stack(name, i)
        local list = list_of(name)
        return env.ItemStack(list and list[i])
    end
    function inv:set_stack(name, i, stack)
        local list = list_of(name)
        if not list or i > #list then return false end
        list[i] = env.ItemStack(stack)
        return true
    end
    function inv:is_empty(name)
        for _, stack in ipairs(lists[name] or {}) do
            if not stack:is_empty() then return false end
        end
        return true
    end
    function inv:add_item(name, stack)
        local left = env.ItemStack(stack)
        for _, slot in ipairs(lists[name] or {}) do
            if left:is_empty() then break end
            if not slot:is_empty() then left = slot:add_item(left) end
        end
        for _, slot in ipairs(lists[name] or {}) do
            if left:is_empty() then break end
            if slot:is_empty() then left = slot:add_item(left) end
        end
        return left
    end
    function inv:room_for_item(name, stack)
        local probe = inv:get_list(name) or {}
        local left = env.ItemStack(stack)
        for _, slot in ipairs(probe) do
            if left:is_empty() then break end
            left = slot:add_item(left)
        end
        return left:is_empty()
    end
    function inv:remove_item(name, stack)
        local want = env.ItemStack(stack)
        local removed = env.ItemStack()
        for _, slot in ipairs(lists[name] or {}) do
            if want:get_count() <= 0 then break end
            if slot:get_name() == want:get_name() then
                local taken = slot:take_item(want:get_count())
                want:take_item(taken:get_count())
                removed:add_item(taken)
            end
        end
        return removed
    end
    function inv:contains_item(name, stack)
        local want = env.ItemStack(stack)
        local have = 0
        for _, slot in ipairs(lists[name] or {}) do
            if slot:get_name() == want:get_name() then have = have + slot:get_count() end
        end
        return have >= want:get_count()
    end
    return inv
end

local function make_meta()
    local values = {}
    local meta = {}
    function meta:get(key)
        return values[key]
    end
    function meta:get_string(key)
        return values[key] or ""
    end
    function meta:set_string(key, value)
        if value == "" or value == nil then
            values[key] = nil
        else
            values[key] = tostring(value)
        end
    end
    function meta:get_float(key)
        return tonumber(values[key]) or 0
    end
    function meta:get_int(key)
        return math.floor(tonumber(values[key]) or 0)
    end
    function meta:set_int(key, value)
        values[key] = tostring(value)
    end
    function meta:set_float(key, value)
        values[key] = tostring(value)
    end
    return meta
end

---@param env table
---@param name string
---@param opts? { privs?: table, creative?: boolean, pos?: table, protocol_version?: integer, lang_code?: string }
local function make_player(env, name, opts)
    opts = opts or {}
    local player = {
        _name = name,
        _pos = opts.pos or { x = 0, y = 0, z = 0 },
        _meta = make_meta(),
        _inv = make_inventory(env),
        _wielded = env.ItemStack(),
        huds = {},
        hud_changes = {},
        next_hud_id = 1,
        formspec_prepend = nil,
        lighting = nil,
        _hotbar = 8,
        _wield_index = 1,
        _properties = { zoom_fov = 0 },
        _lang = opts.lang_code or "",
    }
    player._inv:set_size("main", 32)
    player._inv:set_size("craft", 9)
    player._inv:set_width("craft", 3)
    player._inv:set_size("craftpreview", 1)

    function player:get_player_name()
        return self._name
    end
    function player:is_player()
        return true
    end
    function player:get_meta()
        return self._meta
    end
    function player:get_inventory()
        return self._inv
    end
    function player:get_pos()
        return self._pos
    end
    function player:set_pos(pos)
        self._pos = pos
    end
    function player:get_wielded_item()
        return self._wielded
    end
    function player:set_wielded_item(stack)
        self._wielded = env.ItemStack(stack)
    end
    function player:hud_add(def)
        local id = self.next_hud_id
        self.next_hud_id = id + 1
        self.huds[id] = def
        return id
    end
    function player:hud_remove(id)
        self.huds[id] = nil
    end
    function player:hud_change(id, stat, value)
        self.hud_changes[#self.hud_changes + 1] = { id = id, stat = stat, value = value }
        if self.huds[id] then self.huds[id][stat] = value end
    end
    function player:set_formspec_prepend(text)
        self.formspec_prepend = text
    end
    function player:set_inventory_formspec(text)
        self.inventory_formspec = text
    end
    function player:set_lighting(def)
        self.lighting = def
    end
    function player:get_wield_index()
        return self._wield_index
    end
    function player:hud_get_hotbar_itemcount()
        return self._hotbar
    end
    function player:hud_set_hotbar_itemcount(count)
        self._hotbar = count
    end
    function player:get_properties()
        return table.copy(self._properties)
    end
    function player:set_properties(props)
        for k, v in pairs(props) do
            self._properties[k] = v
        end
    end
    return player
end

---------------------------------------------------------------------------
-- Colors
---------------------------------------------------------------------------

local function colorspec_to_table(spec)
    if type(spec) ~= "string" then return nil end
    local hex = spec:match("^#(%x+)$")
    if not hex or not ({ [3] = 1, [4] = 1, [6] = 1, [8] = 1 })[#hex] then return nil end
    return { hex = hex }
end

---------------------------------------------------------------------------
-- Translator
---------------------------------------------------------------------------

local function get_translator()
    return function(text, ...)
        local args = { ... }
        return (text:gsub("@(%d)", function(n)
            return tostring(args[tonumber(n)])
        end))
    end
end

---------------------------------------------------------------------------
-- Engine craft registry (just enough for core.get_all_craft_recipes)
---------------------------------------------------------------------------

local function normalize_craft(def)
    local kind = def.type or "shaped"
    if kind == "shaped" then
        local items, width = {}, 0
        for _, row in ipairs(def.recipe) do
            width = math.max(width, #row)
        end
        for y, row in ipairs(def.recipe) do
            for x = 1, width do
                if row[x] and row[x] ~= "" then items[(y - 1) * width + x] = row[x] end
            end
        end
        return { type = "normal", width = width, output = def.output, items = items, replacements = def.replacements }
    elseif kind == "shapeless" then
        return {
            type = "normal",
            width = 0,
            output = def.output,
            items = table.copy(def.recipe),
            replacements = def.replacements,
        }
    elseif kind == "cooking" then
        return { type = "cooking", width = 3, output = def.output, items = { def.recipe }, cooktime = def.cooktime }
    end
    return nil
end

---------------------------------------------------------------------------
-- Flow stub: widgets become plain tables and make_gui records its calls.
-- Page builders still run, so a spec can smoke-test that a page builds.
---------------------------------------------------------------------------

local function make_flow(env)
    local widgets = setmetatable({}, {
        __index = function(_, widget_type)
            return function(fields)
                local node = fields or {}
                node.type = widget_type
                return node
            end
        end,
    })

    local flow = { widgets = widgets }

    function flow.make_gui(builder)
        local form = { builder = builder, shown = {} }
        function form:build(player, ctx)
            return builder(player, ctx)
        end
        function form:show(player, ctx)
            self.shown[player:get_player_name()] = self:build(player, ctx)
        end
        function form:set_as_inventory_for(player, ctx)
            self.shown[player:get_player_name()] = self:build(player, ctx)
            env.inventory_redraws = (env.inventory_redraws or 0) + 1
        end
        function form:close() end
        function form:update_where() end
        return form
    end

    local flow_extras = setmetatable({}, {
        __index = function(_, widget_type)
            return widgets[widget_type]
        end,
    })

    return flow, flow_extras
end

---------------------------------------------------------------------------
-- Install
---------------------------------------------------------------------------

---Replace every engine global with a fresh mock and return the handle that specs use.
---@param opts? { settings?: table<string, any>, mods?: table<string, string>, creative?: boolean, features?: table<string, boolean>, globals?: table|fun(env: table): table, worldpath?: string }
---@return table env
function M.install(opts)
    opts = opts or {}
    install_stdlib()

    local env = {
        logs = {},
        chat = {},
        sounds = {},
        players = {},
        after_queue = {},
        mods_loaded_callbacks = {},
        engine_crafts = {},
        creative = opts.creative or false,
    }

    env.ItemStack = make_itemstack(env)

    local settings_values = {}
    for k, v in pairs(opts.settings or {}) do
        settings_values[k] = tostring(v)
    end
    local settings = {}
    function settings:get(key)
        return settings_values[key]
    end
    function settings:get_bool(key, default)
        local v = settings_values[key]
        if v == nil then return default end
        return v == "true"
    end
    function settings:set(key, value)
        settings_values[key] = tostring(value)
    end

    local core = {
        registered_items = {},
        registered_nodes = {},
        registered_craftitems = {},
        registered_tools = {},
        registered_aliases = {},
        registered_decorations = {},
        registered_ores = {},
        registered_chatcommands = {},
        registered_privileges = {},
        registered_on_joinplayers = {},
        registered_on_leaveplayers = {},
        registered_on_crafts = {},
        features = { hud_def_type_field = true },
        protocol_versions = { ["5.18.0"] = 50 },
        settings = settings,
    }
    env.core = core
    env.hue_calls = {}
    function env.rotate_hue(color)
        return color
    end
    for k, v in pairs(opts.features or {}) do
        core.features[k] = v
    end

    function core.log(level, text)
        env.logs[#env.logs + 1] = { level = level, text = text }
    end
    core.get_translator = get_translator
    function core.get_translated_string(_, text)
        return text
    end
    function core.strip_escapes(text)
        text = text:gsub("\27%(T@[^%)]*%)", ""):gsub("\27%b()", ""):gsub("\27[FE]", "")
        return text
    end
    core.strip_colors = core.strip_escapes
    core.colorspec_to_table = colorspec_to_table
    function core.hypertext_escape(text)
        return (text:gsub("[\\<>]", "\\%0"))
    end
    function core.formspec_escape(text)
        return (text:gsub("[\\%[%];,$]", "\\%0"))
    end
    function core.is_nan(x)
        return x ~= x
    end
    function core.pos_to_string(pos)
        return ("(%s,%s,%s)"):format(pos.x, pos.y, pos.z)
    end
    function core.global_exists(name)
        return rawget(_G, name) ~= nil
    end
    function core.serialize(value)
        return "return " .. serialize_value(value)
    end
    core.deserialize = deserialize
    core.write_json = core.serialize
    ---Like the engine: a failure logs an error unless `return_error`, which returns `nil, err`.
    function core.parse_json(str, _, return_error)
        local chunk = type(str) == "string" and loadstring(str)
        if chunk then
            setfenv(chunk, {})
            local ok, value = pcall(chunk)
            if ok then return value end
        end
        if return_error then return nil, "invalid json" end
        env.logs[#env.logs + 1] = { level = "error", text = "Failed to parse json data" }
    end
    function core.encode_base64(s)
        return s
    end
    core.decode_base64 = core.encode_base64
    -- Identity: specs only need the round trip, not real deflate
    function core.compress(s)
        return s
    end
    core.decompress = core.compress
    function core.get_modnames()
        local names = {}
        for name in pairs(opts.mods or {}) do
            names[#names + 1] = name
        end
        table.sort(names)
        return names
    end
    function core.get_dir_list(path, is_dir)
        local ok, lfs = pcall(require, "lfs")
        local out = {}
        if not ok or lfs.attributes(path, "mode") ~= "directory" then return out end
        for entry in lfs.dir(path) do
            if entry ~= "." and entry ~= ".." then
                local mode = lfs.attributes(path .. "/" .. entry, "mode")
                if is_dir == nil or (mode == "directory") == is_dir then out[#out + 1] = entry end
            end
        end
        table.sort(out)
        return out
    end
    function core.get_worldpath()
        return opts.worldpath or "/tmp/sbz_ui_spec_world"
    end
    function core.get_modpath(name)
        return (opts.mods or {})[name]
    end
    function core.has_feature(name)
        return core.features[name] == true
    end

    -- Time and lifecycle
    function core.after(delay, fn, ...)
        env.after_queue[#env.after_queue + 1] = { delay = delay, fn = fn, args = { ... } }
    end
    function core.register_on_mods_loaded(fn)
        env.mods_loaded_callbacks[#env.mods_loaded_callbacks + 1] = fn
    end
    function core.register_on_joinplayer(fn)
        table.insert(core.registered_on_joinplayers, fn)
    end
    function core.register_on_leaveplayer(fn)
        table.insert(core.registered_on_leaveplayers, fn)
    end
    -- Callbacks specs may fire through env.die / env.respawn / env.step / env.allow_inventory_action
    for register, registry in pairs {
        register_on_respawnplayer = "registered_on_respawnplayers",
        register_on_dieplayer = "registered_on_dieplayers",
        register_globalstep = "registered_globalsteps",
        register_allow_player_inventory_action = "registered_allow_player_inventory_actions",
        register_on_craft = "registered_on_crafts",
    } do
        core[registry] = core[registry] or {}
        core[register] = function(fn)
            table.insert(core[registry], fn)
        end
    end
    function core.register_chatcommand(name, def)
        core.registered_chatcommands[name] = def
    end
    function core.register_privilege(name, def)
        core.registered_privileges[name] = def
    end

    -- Players
    function core.get_player_by_name(name)
        return env.players[name]
    end
    function core.get_connected_players()
        local list = {}
        for _, player in pairs(env.players) do
            list[#list + 1] = player
        end
        return list
    end
    function core.is_player(obj)
        return type(obj) == "table" and obj.is_player ~= nil and obj:is_player()
    end
    function core.get_player_privs(name)
        return env.privs[name] or {}
    end
    function core.check_player_privs(name, wanted)
        local have = env.privs[name] or {}
        local missing = {}
        for priv, value in pairs(wanted) do
            if value and not have[priv] then missing[#missing + 1] = priv end
        end
        return #missing == 0, missing
    end
    function core.is_creative_enabled(name)
        return env.creative_players[name] or env.creative
    end
    function core.get_player_information(name)
        local player = env.players[name]
        if not player then return nil end
        return { protocol_version = player._protocol or 50, lang_code = player._lang }
    end
    env.privs = {}
    env.creative_players = {}

    -- Chat, sound, drops
    function core.chat_send_player(name, text)
        env.chat[#env.chat + 1] = { to = name, text = text }
    end
    function core.sound_play(spec)
        env.sounds[#env.sounds + 1] = type(spec) == "table" and spec.name or spec
    end
    core.sound_fade = function() end
    env.drops = {}
    function core.item_drop(stack, dropper, pos)
        env.drops[#env.drops + 1] = { stack = env.ItemStack(stack), dropper = dropper, pos = pos }
        return nil
    end

    -- Detached inventories
    local detached = {}
    function core.create_detached_inventory(name, callbacks)
        local inv = make_inventory(env)
        inv.callbacks = callbacks
        detached[name] = inv
        return inv
    end
    function core.remove_detached_inventory(name)
        detached[name] = nil
        return true
    end
    function core.get_inventory(loc)
        return loc and loc.type == "detached" and detached[loc.name] or nil
    end
    env.detached = detached
    core.get_mod_storage = function()
        local store = {}
        return {
            get_string = function(_, k)
                return store[k] or ""
            end,
            set_string = function(_, k, v)
                store[k] = v
            end,
        }
    end

    -- Items and crafts
    local function register(kind, registry)
        return function(name, def)
            def = def or {}
            def.name = name
            def.type = kind
            def.groups = def.groups or {}
            def.description = def.description or ""
            core.registered_items[name] = def
            registry[name] = def
        end
    end
    core.register_node = register("node", core.registered_nodes)
    core.register_craftitem = register("craft", core.registered_craftitems)
    core.register_tool = register("tool", core.registered_tools)
    env.craft_defs = {}
    function core.register_craft(def)
        env.craft_defs[#env.craft_defs + 1] = def -- as the engine received it

        -- Like the engine, store real names for alias outputs and ingredients
        local function resolve(spec)
            if type(spec) == "table" then
                local out = {}
                for key, value in pairs(spec) do
                    out[key] = resolve(value)
                end
                return out
            end
            local name, rest = tostring(spec):match("^(%S*)(.*)$")
            return (core.registered_aliases[name] or name) .. rest
        end
        local resolved = table.copy(def)
        resolved.output = resolve(def.output)
        if def.type ~= "cooking" or type(def.recipe) == "string" then resolved.recipe = resolve(def.recipe) end
        local normal = normalize_craft(resolved)
        if normal then env.engine_crafts[#env.engine_crafts + 1] = normal end
    end
    function core.get_all_craft_recipes(name)
        local out
        for _, craft in ipairs(env.engine_crafts) do
            if env.ItemStack(craft.output):get_name() == name then
                out = out or {}
                out[#out + 1] = table.copy(craft)
            end
        end
        return out
    end
    ---Does an ingredient spec (item name or "group:a,b") accept an item name?
    local function spec_matches(spec, name)
        if name == "" then return false end
        if spec:sub(1, 6) ~= "group:" then return spec == name end
        local def = core.registered_items[name]
        if not def then return false end
        for group in spec:sub(7):gmatch("[^,]+") do
            if (def.groups[group] or 0) == 0 then return false end
        end
        return true
    end

    ---Bounding box of the non-empty cells of a width-wide list (1-based, inclusive)
    local function bounds(width, cells, last)
        local x0, x1, y0, y1
        for i = 1, last do
            if cells[i] and cells[i] ~= "" then
                local x, y = (i - 1) % width + 1, math.floor((i - 1) / width) + 1
                x0, x1 = math.min(x0 or x, x), math.max(x1 or x, x)
                y0, y1 = math.min(y0 or y, y), math.max(y1 or y, y)
            end
        end
        return x0, x1, y0, y1
    end

    local function shaped_matches(craft, names, width)
        local rx0, rx1, ry0, ry1 = bounds(craft.width, craft.items, table.maxn(craft.items))
        local ix0, ix1, iy0, iy1 = bounds(width, names, #names)
        if not rx0 or not ix0 then return false end
        if rx1 - rx0 ~= ix1 - ix0 or ry1 - ry0 ~= iy1 - iy0 then return false end
        for dy = 0, ry1 - ry0 do
            for dx = 0, rx1 - rx0 do
                local spec = craft.items[(ry0 - 1 + dy) * craft.width + rx0 + dx]
                local name = names[(iy0 - 1 + dy) * width + ix0 + dx] or ""
                if (spec or "") == "" then
                    if name ~= "" then return false end
                elseif not spec_matches(spec, name) then
                    return false
                end
            end
        end
        return true
    end

    local function shapeless_matches(craft, names)
        local present = {}
        for _, name in ipairs(names) do
            if name ~= "" then present[#present + 1] = name end
        end
        local specs = {}
        for _, spec in pairs(craft.items) do
            specs[#specs + 1] = spec
        end
        if #present ~= #specs then return false end
        local used = {}
        for _, spec in ipairs(specs) do
            local found
            for i, name in ipairs(present) do
                if not used[i] and spec_matches(spec, name) then
                    found = i
                    break
                end
            end
            if not found then return false end
            used[found] = true
        end
        return true
    end

    ---Real shaped, shapeless and cooking matching over `env.engine_crafts`; returns the
    ---output and the input with one of each used item removed, like the engine.
    function core.get_craft_result(input)
        local stacks, names = {}, {}
        for i, stack in ipairs(input.items) do
            stacks[i] = env.ItemStack(stack)
            names[i] = stacks[i]:is_empty() and "" or stacks[i]:get_name()
        end
        for _, craft in ipairs(env.engine_crafts) do
            local hit
            if input.method == "cooking" and craft.type == "cooking" then
                hit = names[1] == craft.items[1]
            elseif input.method == "normal" and craft.type == "normal" then
                if craft.width == 0 then
                    hit = shapeless_matches(craft, names)
                else
                    hit = shaped_matches(craft, names, input.width)
                end
            end
            if hit then
                -- One replacement per used cell named in a pair; returned, never applied to the input
                local replacements = {}
                for i, stack in ipairs(stacks) do
                    if not stack:is_empty() then
                        for _, pair in ipairs(craft.replacements or {}) do
                            if pair[1] == names[i] then replacements[#replacements + 1] = env.ItemStack(pair[2]) end
                        end
                        stack:take_item(1)
                    end
                end
                return { item = env.ItemStack(craft.output), time = craft.cooktime or 0, replacements = replacements },
                    { items = stacks }
            end
        end
        return { item = env.ItemStack(), time = 0, replacements = {} }, { items = stacks }
    end
    function core.get_node_drops(name)
        return { name }
    end

    -- Waypoints and fullbright need these globals
    function env.add_player(name, popts)
        popts = popts or {}
        local player = make_player(env, name, popts)
        player._protocol = popts.protocol_version
        env.players[name] = player
        env.privs[name] = popts.privs or {}
        env.creative_players[name] = popts.creative or nil
        return player
    end
    function env.join(player)
        for _, fn in ipairs(core.registered_on_joinplayers) do
            fn(player)
        end
    end
    function env.leave(player)
        for _, fn in ipairs(core.registered_on_leaveplayers) do
            fn(player)
        end
        env.players[player:get_player_name()] = nil
    end
    function env.new_inventory()
        return make_inventory(env)
    end
    function env.die(player)
        for _, fn in ipairs(core.registered_on_dieplayers) do
            fn(player)
        end
    end
    function env.respawn(player)
        for _, fn in ipairs(core.registered_on_respawnplayers) do
            fn(player)
        end
    end
    function env.step(dtime)
        for _, fn in ipairs(core.registered_globalsteps) do
            fn(dtime)
        end
    end
    ---Runs the allow_player_inventory_action callbacks; the smallest answer wins, like the engine.
    function env.allow_inventory_action(player, action, inventory, info)
        local result = info.count or (info.stack and info.stack:get_count()) or 99
        for _, fn in ipairs(core.registered_allow_player_inventory_actions) do
            local answer = fn(player, action, inventory, info)
            if answer ~= nil and answer < result then result = answer end
        end
        return result
    end
    function env.run_after()
        local guard = 0
        while #env.after_queue > 0 and guard < 100 do
            guard = guard + 1
            local queue = env.after_queue
            env.after_queue = {}
            for _, entry in ipairs(queue) do
                entry.fn(unpack(entry.args))
            end
        end
    end
    function env.fire_mods_loaded()
        for _, fn in ipairs(env.mods_loaded_callbacks) do
            fn()
        end
    end
    function env.log_matches(level, pattern)
        for _, entry in ipairs(env.logs) do
            if entry.level == level and entry.text:find(pattern) then return entry.text end
        end
    end

    -- Globals
    _G.core = core
    _G.minetest = nil
    _G.ItemStack = env.ItemStack
    _G.vector = make_vector()
    _G.dump = serialize_value
    _G.dump2 = serialize_value
    _G.flow, _G.flow_extras = make_flow(env)
    _G.sbz_api = {
        send_to_core = function(player)
            env.sent_to_core = player
        end,
        clamp = function(v, lo, hi)
            return math.max(lo, math.min(hi, v))
        end,
        color = {
            -- Records calls; `env.rotate_hue` (default: identity) decides the result
            rotate_hue_colorstring = function(color, hue)
                env.hue_calls[#env.hue_calls + 1] = { color = color, hue = hue }
                return env.rotate_hue(color, hue)
            end,
        },
        bgm_handles = {},
    }
    _G.sbz_ui = nil
    _G.unified_inventory = nil
    _G.creative = nil
    _G.playersettings = nil
    _G.hb = nil
    _G.fakelib = nil
    _G.update_hudbar_positions = nil

    -- Optional-mod globals must exist before init.lua runs (some are read at load time).
    -- `opts.globals` is a table, or a function(env) returning one.
    local extra = opts.globals
    if type(extra) == "function" then extra = extra(env) end
    for k, v in pairs(extra or {}) do
        _G[k] = v
    end

    return env
end

return M
