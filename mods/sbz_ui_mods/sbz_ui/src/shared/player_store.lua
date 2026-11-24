-- Namespaced per-player transient state. Each feature registers its own namespace and owns
-- its schema; the store only owns lookup and removal on leave. Never put persistent data
-- (player meta, detached inventory contents, world files) here.

local player_store = {}

---@type table<string, table<string, any>> namespace -> player name -> value
local values_by_namespace = {}
---@type table<string, fun(player_name: string, value: any)|false> namespace -> leave hook
local leave_hooks = {}

---Register a namespace and get its accessor. The value is created on first access.
---@generic T
---@param namespace string
---@param create fun(player_name: string): T
---@param on_leave? fun(player_name: string, value: T) Runs before the value is dropped
---@return fun(player: PlayerRef|string): T
function player_store.register(namespace, create, on_leave)
    assert(type(namespace) == "string" and type(create) == "function")
    assert(not values_by_namespace[namespace], "player_store: namespace already registered: " .. namespace)
    local values = {}
    values_by_namespace[namespace] = values
    leave_hooks[namespace] = on_leave or false

    return function(player)
        local player_name = type(player) == "string" and player or player:get_player_name()
        local value = values[player_name]
        if value == nil then
            value = create(player_name)
            values[player_name] = value
        end
        return value
    end
end

---Value of a namespace for a player, or nil when none was created yet.
---@param namespace string
---@param player_name string
---@return any
function player_store.peek(namespace, player_name)
    return values_by_namespace[namespace][player_name]
end

---Drop every namespace's value for a player, running leave hooks first.
---@param player_name string
function player_store.clear(player_name)
    for namespace, values in pairs(values_by_namespace) do
        local value = values[player_name]
        if value ~= nil then
            local hook = leave_hooks[namespace]
            if hook then hook(player_name, value) end
            values[player_name] = nil
        end
    end
end

---The one leave adapter. Called by init.lua after every module has registered its own leave
---callbacks, so those still see their state when they run.
function player_store.install_leave_cleanup()
    core.register_on_leaveplayer(function(player)
        player_store.clear(player:get_player_name())
    end)
end

sbz_ui.player_store = player_store
return player_store
