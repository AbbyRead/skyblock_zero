-- Entity spawner: /entity_spawner gives a tool that cycles through every
-- spawnable registered entity (sneak or aux1 + click) and spawns the
-- selected one at the pointed position (normal click).
--
-- Spawns are wrapped in pcall, and on_activate is temporarily wrapped so a
-- Lua error in it is reported instead of crashing the server. Errors raised
-- later (on_step etc.) cannot be caught here.

local S = core.get_translator("sbz_devtools")

local M = {}

local TOOL = "sbz_devtools:entity_spawner"
local META_ENTITY = "entity"
local META_FIXED = "fixed"
local ALL_LIMIT = 40
local LOG_FILE = "/entity_spawner_errors.log"
local HUD_SECONDS = 3
local REACH_FALLBACK = 3

-- Entities that are never offered. Reasons are written to the log.
---@type table<string, string>
local EXCLUDED = {
    -- legacy stubs: on_activate only removes the object
    ["drawers:visual"] = "legacy stub",
    ["sbz_meteorites:emerging_meteorite"] = "legacy stub",
    ["sbz_meteorites:gravitational_attractor_entity"] = "legacy stub",
    ["epidermis:colorpicker"] = "legacy stub",
    ["epidermis:paintable"] = "legacy stub",
    ["smartshop:item"] = "legacy stub",
    ["sbz_power:manual_crafter_visual"] = "legacy stub",
    -- need a specific node at the position (remove themselves otherwise)
    ["sbz_asteroids:gravitational_attractor_entity"] = "needs attractor/repulsor node",
    ["sbz_power:turret_entity"] = "needs turret node",
    ["signs_lib:text"] = "needs sign node",
    ["areasprotector:display_large"] = "needs protector node",
    ["areasprotector:display_small"] = "needs protector node",
    ["smartshop:single_sprite"] = "needs shop node and staticdata",
    ["smartshop:single_upright_sprite"] = "needs shop node and staticdata",
    ["smartshop:single_wielditem"] = "needs shop node and staticdata",
    ["smartshop:quad_upright_sprite"] = "needs shop node and staticdata",
    ["node_visuals:display"] = "needs parent node and staticdata",
    -- need staticdata that cannot be faked
    ["sbz_asteroids:emerging_asteroid"] = "needs staticdata (type, origin)",
    ["sbz_multiblocks:node_ghost"] = "needs staticdata (item_name)",
    -- attached children of another object
    ["sbz_multiblocks:nametag_workaround"] = "attached only",
    ["visible_wielditem:visible_wielditem"] = "attached to a player",
    ["pipeworks:tubed_item"] = "attached child of a pipeworks luaentity",
    ["pipeworks:color_entity"] = "attached child of a pipeworks luaentity",
}

---Staticdata factories for entities that need sample parameters.
---@type table<string, fun(player: ObjectRef, dir: vector): string>
local SAMPLES = {}

---@param player ObjectRef
---@param dir vector
---@return string
local function projectile_data(player, dir)
    return core.serialize({ owner = player:get_player_name(), direction = dir, vel = vector.zero() })
end

---@param player ObjectRef
---@return string
local function owner_data(player)
    return player:get_player_name()
end

for _, name in ipairs({
    "sbz_resources:bomb_stick_entity",
    "sbz_resources:warp_crystal_entity",
    "sbz_resources:shock_crystal_entity",
    "sbz_planets:snowball_entity",
}) do
    SAMPLES[name] = projectile_data
end
SAMPLES["sbz_resources:bomb_entity"] = owner_data
SAMPLES["sbz_resources:fission_bomb_entity"] = owner_data
SAMPLES["stubes:item_visual"] = function()
    return TOOL
end
SAMPLES["stubes:tube_placement_preview"] = function()
    return core.serialize({ name = TOOL })
end

---Return the reason an entity is not spawnable, or nil when it is valid.
---@param name string
---@return string?
function M.exclusion_reason(name)
    if name:sub(1, 10) == "__builtin:" then return "builtin entity" end
    return EXCLUDED[name]
end

---Split registered names into sorted valid and excluded lists.
---@param registered table<string, any>
---@return string[] valid
---@return {name: string, reason: string}[] excluded
function M.build_lists(registered)
    local valid, excluded = {}, {}
    for name in pairs(registered) do
        local reason = M.exclusion_reason(name)
        if reason then
            excluded[#excluded + 1] = { name = name, reason = reason }
        else
            valid[#valid + 1] = name
        end
    end
    table.sort(valid)
    table.sort(excluded, function(a, b)
        return a.name < b.name
    end)
    return valid, excluded
end

---Return the index after stepping with wrap-around; 1 when name is unknown.
---@param list string[]
---@param name string?
---@param step integer
---@return integer
function M.step_index(list, name, step)
    local n = #list
    if n == 0 then return 0 end
    local cur
    for i, v in ipairs(list) do
        if v == name then
            cur = i
            break
        end
    end
    if not cur then return 1 end
    return (cur - 1 + step) % n + 1
end

---Keep names containing a plain-text filter.
---@param list string[]
---@param filter string?
---@return string[]
function M.filter_names(list, filter)
    if not filter or filter == "" then return list end
    local out = {}
    for _, name in ipairs(list) do
        if name:find(filter, 1, true) then out[#out + 1] = name end
    end
    return out
end

---@type string[]?
local valid_cache
---@type {name: string, reason: string}[]?
local excluded_cache

---Build lazily: entities are all registered once the game has loaded.
---@return string[]
local function get_valid()
    if not valid_cache then
        valid_cache, excluded_cache = M.build_lists(core.registered_entities)
        core.log(
            "action",
            "[sbz_devtools] entity spawner: " .. #valid_cache .. " valid, " .. #excluded_cache .. " excluded"
        )
        for _, e in ipairs(excluded_cache) do
            core.log("verbose", "[sbz_devtools] entity spawner excludes " .. e.name .. ": " .. e.reason)
        end
    end
    return valid_cache
end

---@param msg string
local function log_problem(msg)
    core.log("warning", "[sbz_devtools] entity spawner: " .. msg)
    local f = io.open(core.get_worldpath() .. LOG_FILE, "a")
    if f then
        f:write(os.date("%Y-%m-%d %H:%M:%S"), " ", msg, "\n")
        f:close()
    end
end

---@param name string
---@param msg string
local function report(name, msg)
    core.chat_send_player(name, msg)
end

-- HUD name display

---@type table<string, {id: integer, token: integer}>
local huds = {}
local hud_counter = 0

---@param player ObjectRef
---@param text string
local function show_hud(player, text)
    local pname = player:get_player_name()
    hud_counter = hud_counter + 1
    local token = hud_counter
    local h = huds[pname]
    if h and player:hud_get(h.id) then
        player:hud_change(h.id, "text", text)
        h.token = token
    else
        local id = player:hud_add({
            hud_elem_type = "text",
            position = { x = 0.5, y = 0.8 },
            alignment = { x = 0, y = 0 },
            text = text,
            number = 0xFFFFFF,
            z_index = 100,
        })
        h = { id = id, token = token }
        huds[pname] = h
    end
    core.after(HUD_SECONDS, function()
        local cur = huds[pname]
        local p = core.get_player_by_name(pname)
        if cur and cur.token == token and p then
            p:hud_remove(cur.id)
            huds[pname] = nil
        end
    end)
end

core.register_on_leaveplayer(function(player)
    huds[player:get_player_name()] = nil
end)

-- Tool state lives in the stack meta.

---@param stack ItemStack
---@param entity string
local function set_entity(stack, entity)
    local meta = stack:get_meta()
    meta:set_string(META_ENTITY, entity)
    meta:set_string("description", S("Entity Spawner: @1", entity))
end

---Select the next/previous entity in the stack meta.
---@param stack ItemStack
---@param step integer
---@return string? entity
local function cycle(stack, step)
    local list = get_valid()
    if #list == 0 then return nil end
    local cur = stack:get_meta():get_string(META_ENTITY)
    local entity = list[M.step_index(list, cur, step)]
    set_entity(stack, entity)
    return entity
end

---Spawn with on_activate guarded; return the object or nil plus an error text.
---@param pos vector
---@param name string
---@param staticdata string?
---@return ObjectRef? obj
---@return string? err
local function safe_spawn(pos, name, staticdata)
    local def = core.registered_entities[name]
    local orig = def and def.on_activate
    local activate_err
    if orig then
        def.on_activate = function(...)
            local ok, err = xpcall(orig, debug.traceback, ...)
            if not ok then activate_err = tostring(err) end
        end
    end
    local ok, obj = pcall(core.add_entity, pos, name, staticdata)
    if orig then def.on_activate = orig end

    if not ok then return nil, "add_entity error: " .. tostring(obj) end
    if activate_err then
        if obj and obj:is_valid() then obj:remove() end
        return nil, "on_activate error: " .. activate_err
    end
    if not obj then return nil, "add_entity returned nil" end
    if not obj:is_valid() then return nil, "removed itself on activation (stub or missing context?)" end
    return obj
end

---@param user ObjectRef
---@param pointed any
---@return vector
local function target_pos(user, pointed)
    if pointed.type == "node" then return pointed.above end
    if pointed.type == "object" then return pointed.ref:get_pos() end
    local eye = vector.add(user:get_pos(), vector.new(0, user:get_properties().eye_height or 1.5, 0))
    return vector.add(eye, vector.multiply(user:get_look_dir(), REACH_FALLBACK))
end

---@param user ObjectRef
---@param pointed any
---@param name string
local function spawn(user, pointed, name)
    local pname = user:get_player_name()
    local pos = target_pos(user, pointed)
    local sample = SAMPLES[name]
    local data = sample and sample(user, user:get_look_dir()) or nil

    local obj, err = safe_spawn(pos, name, data)
    if obj then
        report(pname, S("Spawned @1 at @2", name, core.pos_to_string(vector.round(pos))))
    else
        local msg = name .. " at " .. core.pos_to_string(vector.round(pos)) .. ": " .. err
        log_problem(msg)
        report(pname, S("Spawn failed: @1 (details in @2)", msg:match("^[^\n]*"), LOG_FILE:sub(2)))
    end
end

---@param user ObjectRef?
---@return boolean
local function wants_cycle(user)
    if not user then return false end
    local ctl = user:get_player_control()
    return ctl.sneak or ctl.aux1
end

---@param itemstack ItemStack
---@param user ObjectRef
---@param step integer
---@return ItemStack
local function do_cycle(itemstack, user, step)
    if itemstack:get_meta():get_string(META_FIXED) ~= "" then
        report(user:get_player_name(), S("This spawner is fixed to one entity."))
        return itemstack
    end
    local entity = cycle(itemstack, step)
    if not entity then
        report(user:get_player_name(), S("No spawnable entities found."))
        return itemstack
    end
    local text = S("Entity: @1", entity)
    show_hud(user, text)
    report(user:get_player_name(), text)
    return itemstack
end

core.register_craftitem(TOOL, {
    description = S("Entity Spawner"),
    inventory_image = "entity_spawner.png",
    stack_max = 1,
    groups = { not_in_creative_inventory = 1 },
    on_use = function(itemstack, user, pointed)
        if not user or not user:is_player() then return end
        if wants_cycle(user) then return do_cycle(itemstack, user, 1) end

        local entity = itemstack:get_meta():get_string(META_ENTITY)
        if entity == "" then return do_cycle(itemstack, user, 1) end
        if not core.registered_entities[entity] then
            report(user:get_player_name(), S("Entity is no longer registered: @1", entity))
            return
        end
        spawn(user, pointed, entity)
    end,
    on_place = function(itemstack, placer, _)
        if not placer or not placer:is_player() then return end
        if wants_cycle(placer) then return do_cycle(itemstack, placer, -1) end
    end,
    on_secondary_use = function(itemstack, user)
        if not user or not user:is_player() then return end
        if wants_cycle(user) then return do_cycle(itemstack, user, -1) end
    end,
})

core.register_chatcommand("entity_spawner", {
    description = S("Gives the entity spawner tool (sneak/aux1 + click cycles, click spawns)"),
    privs = { server = true },
    func = function(name)
        local player = core.get_player_by_name(name)
        if not player then return false, S("Player not found.") end
        local stack = ItemStack(TOOL)
        local list = get_valid()
        if #list > 0 then set_entity(stack, list[1]) end
        local left = player:get_inventory():add_item("main", stack)
        if not left:is_empty() then return false, S("Inventory is full.") end
        return true, S("Gave you the entity spawner (@1 entities).", #list)
    end,
})

core.register_chatcommand("entity_spawner_all", {
    description = S("Gives one preset spawner per entity if fewer than @1 match", ALL_LIMIT),
    params = "[filter]",
    privs = { server = true },
    func = function(name, param)
        local player = core.get_player_by_name(name)
        if not player then return false, S("Player not found.") end
        local matches = M.filter_names(get_valid(), param:match("^%s*(.-)%s*$"))
        if #matches == 0 then return false, S("No entities match.") end
        if #matches >= ALL_LIMIT then
            return false, S("@1 entities match; use /entity_spawner (cycling tool) or add a filter.", #matches)
        end
        local inv = player:get_inventory()
        local given = 0
        for _, entity in ipairs(matches) do
            local stack = ItemStack(TOOL)
            set_entity(stack, entity)
            stack:get_meta():set_string(META_FIXED, "1")
            if not inv:add_item("main", stack):is_empty() then break end
            given = given + 1
        end
        if given < #matches then
            return false, S("Inventory full: gave @1 of @2 spawners.", given, #matches)
        end
        return true, S("Gave you @1 spawners.", given)
    end,
})

return M
