local FULLBRIGHT_META_KEY = "skyblock_zero:fullbright_enabled"
local FULLBRIGHT_LOG_PREFIX = "[skyblock_zero:fullbright] "

local function fullbright_error(fmt, ...)
    core.log("error", FULLBRIGHT_LOG_PREFIX .. string.format(fmt, ...))
end

local function fullbright_warning(fmt, ...)
    core.log("warning", FULLBRIGHT_LOG_PREFIX .. string.format(fmt, ...))
end

-- Map every world light level (0-15) to maximum brightness (255).
-- stylua: ignore
local FULLBRIGHT_LIGHT_CURVE = {
    255, 255, 255, 255,   255, 255, 255, 255,
    255, 255, 255, 255,   255, 255, 255, 255,
}

-- Fullbright overrides rendered brightness while retaining the static lighting API.
local FULLBRIGHT_ON_PRESET = {
    static = {
        light_curve = FULLBRIGHT_LIGHT_CURVE,
        ao_gamma = 0.0,
    },
}

-- Restore the normal engine lighting configuration.
local FULLBRIGHT_OFF_PRESET = {
    static = {
        light_curve = {},
        ao_gamma = 1.8,
    },
}

-- Check whether both the server and client support static lighting.
local function is_fullbright_supported(player)
    local required_protocol = core.protocol_versions and core.protocol_versions["5.18.0"]

    if not required_protocol then return false, "The server requires Luanti 5.18.0 or newer." end

    if type(core.get_player_information) ~= "function" then
        return false, "Unable to check client graphics compatibility."
    end

    local name = player:get_player_name()
    local ok, info = pcall(core.get_player_information, name)

    if not ok or type(info) ~= "table" or type(info.protocol_version) ~= "number" then
        return false, "Unable to determine client protocol version."
    end

    if info.protocol_version < required_protocol then
        return false, "Your Luanti client must be version 5.18.0 or newer."
    end

    return true
end

local function has_creative(player)
    local name = player:get_player_name()

    if core.global_exists("creative") and creative.is_enabled_for then
        local result = creative.is_enabled_for(name)

        return result
    end

    local result = core.settings:get_bool("creative_mode", false)

    return result
end

local function has_server_priv(player)
    return core.check_player_privs(player:get_player_name(), { server = true })
end

-- Needs the master switch; then creative or the server priv unless that gate is off.
local function is_fullbright_available(player)
    local config = sbz_ui.config

    if not config.fullbright_enabled then return false end

    if not config.fullbright_require_server_or_creative then return true end

    return has_creative(player) or has_server_priv(player)
end

local UNAVAILABLE_MESSAGE = "Fullbright is not available to you."

local function is_fullbright_enabled(player)
    local value = player:get_meta():get_int(FULLBRIGHT_META_KEY)

    return value == 1
end

-- Apply or restore Fullbright using ObjectRef:set_lighting({static = {...}}).
local function apply_fullbright(player, enabled)
    local name = player:get_player_name()

    -- Check engine/client compatibility.
    local supported, reason = is_fullbright_supported(player)

    if not supported then
        fullbright_warning("Cannot apply Fullbright to %s: %s", name, reason)

        return false, reason
    end

    local preset = enabled and FULLBRIGHT_ON_PRESET or FULLBRIGHT_OFF_PRESET

    -- Check that the lighting API exists.
    if type(player.set_lighting) ~= "function" then
        fullbright_error("player:set_lighting unavailable for %s", name)
        return false, "Lighting API unavailable."
    end

    local ok, err = pcall(player.set_lighting, player, preset)

    if not ok then
        fullbright_error("set_lighting failed for %s: %s", name, tostring(err))

        return false, "Failed to apply lighting. Check server log."
    end

    -- Save the state only after successfully applying the preset.
    player:get_meta():set_int(FULLBRIGHT_META_KEY, enabled and 1 or 0)

    return true
end

-- Public API used by other UI modules.
local function set_fullbright_enabled(player, enabled)
    if not is_fullbright_available(player) then
        return false, UNAVAILABLE_MESSAGE
    end

    return apply_fullbright(player, enabled == true)
end

local fullbright_api = skyblock_zero_fullbright or {}
skyblock_zero_fullbright = fullbright_api

fullbright_api.is_available = is_fullbright_available
fullbright_api.is_enabled = is_fullbright_enabled
fullbright_api.set_enabled = set_fullbright_enabled

-- Reapply saved state when joining.
core.register_on_joinplayer(function(player)
    local name = player:get_player_name()

    if is_fullbright_available(player) then
        local enabled = is_fullbright_enabled(player)

        local success, reason = apply_fullbright(player, enabled)

        if not success then core.chat_send_player(name, "Fullbright unavailable: " .. tostring(reason)) end
    else
        apply_fullbright(player, false)
    end
end)

core.register_chatcommand("fullbright", {
    params = "[on|off]",
    description = "Toggle Fullbright Lighting",

    func = function(name, param)
        local player = core.get_player_by_name(name)

        if not player then return false, "Player not found." end

        if not is_fullbright_available(player) then return false, UNAVAILABLE_MESSAGE end

        local target_state

        if param == "on" then
            target_state = true
        elseif param == "off" then
            target_state = false
        else
            target_state = not is_fullbright_enabled(player)
        end

        local success, reason = set_fullbright_enabled(player, target_state)

        if not success then return false, reason end

        return true, "Fullbright: " .. (target_state and "ON" or "OFF")
    end,
})
