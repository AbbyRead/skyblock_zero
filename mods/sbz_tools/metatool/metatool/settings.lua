-- Metatool reads configuration from minetest.conf via core.settings.
-- Setting keys use the format "metatool_<toolname>_<key>", e.g.:
--   metatool_copytool_storage_size = 2048
--   metatool_copytool_filter_protection_bypass_read = interact
--
-- Available settings are declared in settingtypes.txt.
-- IMPORTANT: core.settings:get() returns nil when a setting has not been
-- explicitly set in minetest.conf, even if a default is declared in
-- settingtypes.txt. Defaults must therefore also be supplied in Lua code.
-- core.settings:get() always returns a string when set, so values are
-- coerced to boolean or number where appropriate.

-- Read a setting from minetest.conf, returning default if not set.
-- Booleans and numbers are coerced from string automatically.
local function get_setting(toolname, key, default)
    -- Try finding the tool-specific setting (e.g., metatool_copytool_storage_size)
    local full_key = string.format("%s_%s", toolname, key):gsub(":", "_")
    local value = core.settings:get(full_key)
    local used_key = full_key

    -- If missing, fall back to the global setting (e.g., metatool_storage_size)
    if value == nil then
        used_key = "metatool_" .. key
        value = core.settings:get(used_key)
    end

    if value == nil then return default end
    if value == "true" or value == "false" then
        return core.settings:get_bool(used_key)
    end
    return tonumber(value) or value
end

-- Read a setting for a tool. toolname should be the full registered name,
-- e.g. "metatool:copytool". An optional default is returned if the setting
-- is not present in minetest.conf.
-- Note: passing false as a default works correctly; nil means "no default".
metatool.settings = function(toolname, key, default)
    return get_setting(toolname, key, default)
end

-- Apply minetest.conf overrides to a tool definition.
-- Called automatically during register_tool.
metatool.merge_tool_settings = function(toolname, tooldef)
    tooldef.settings = tooldef.settings or {}

    -- Set storage_size baseline before the override loop so that a tool
    -- declaring its own default (e.g. storage_size = 4096) is respected
    -- and can still be overridden via minetest.conf.
    tooldef.settings.storage_size = tooldef.settings.storage_size or 1024

    for key, _ in pairs(tooldef.settings) do
        local override = get_setting(toolname, key)
        if override ~= nil then tooldef.settings[key] = override end
    end

    -- Allow server admins to override which privileges a tool requires.
    -- e.g. metatool_copytool_privs = interact,server
    local overridden_privs = get_setting(toolname, "privs")
    if type(overridden_privs) == "string" then
        local priv_table = {}
        for priv in string.gmatch(overridden_privs, "[^, %s]+") do
            priv_table[priv] = true
        end
        tooldef.privs = priv_table
    end
end

-- Apply minetest.conf overrides to a node handler definition.
-- Called automatically during register_node_handler.
metatool.merge_node_settings = function(toolname, nodename, nodedef)
    nodedef.settings = nodedef.settings or {}

    -- Allow server admins to override protection bypass per node type.
    -- e.g. metatool_copytool_filter_protection_bypass_read = interact
    local node_specials = { "protection_bypass_info", "protection_bypass_read", "protection_bypass_write" }
    for _, key in ipairs(node_specials) do
        local override = get_setting(toolname, nodename .. "_" .. key)
        if override ~= nil then nodedef[key] = override end
    end

    for key, _ in pairs(nodedef.settings) do
        local override = get_setting(toolname, nodename .. "_" .. key)
        if override ~= nil then nodedef.settings[key] = override end
    end
end
