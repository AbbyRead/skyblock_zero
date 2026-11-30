local S = core.get_translator("sbz_base")

---@class sbz_api
sbz_api = {
    version = 48,
    is_version_dev = true,
    gravity = 9.8 / 2,
    server_optimizations = (core.settings:get("sbz_server_mode") or "auto"),
    deg2rad = math.pi / 180,
    rad2deg = 180 / math.pi,
    enable_switching_station_globalstep = true,
    spawn_zone = tonumber(core.settings:get("spawn_zone_range") or 300),
    no_fly_list = {},
    no_teleport_list = {},
    no_teleport_items_list = {},
    is_in_spawn_zone = function(pos) -- you can override
        -- check bounds
        local a = math.abs
        if a(pos.x) <= sbz_api.spawn_zone and a(pos.y) <= sbz_api.spawn_zone and a(pos.z) <= sbz_api.spawn_zone then
            return true
        end
        return false
    end,
    accelerated_habitats = false,
    debug = core.settings:get_bool("sbz_debug", false),
    logic_gate_linking_range = 15,
    welcome_messages = core.settings:get_bool("sbz_welcome_message", true),
    bgm_playlist = {
        { name = "bgm1", length = 280 },
        { name = "bgm2", length = 207 },
        { name = "bgm3", length = 143 },
        { name = "bgm4", length = 121 },
        { name = "bgm5", length = 151 },
        { name = "bgm6", length = 106 },
        { name = "bgm7", length = 104 },
    },
    bgm_on = true,
    play_random_bgm = function(player) -- you can override
        if not player then return end
        if player:is_valid() == false then return end
        if player:get_meta() == nil then return end

        local player_name = player:get_player_name()
        local player_meta = player:get_meta()

        local random_index = math.random(1, #sbz_api.bgm_playlist)
        local sound_name = sbz_api.bgm_playlist[random_index].name
        local sound_length = sbz_api.bgm_playlist[random_index].length
        if sbz_api.bgm_handles[player_name] then core.sound_stop(sbz_api.bgm_handles[player_name]) end

        local volume = player_meta:get_int("bgm_volume") / 100
        if volume == 0 and player_meta:get_int("has_set_volume") == 0 then volume = 1 end

        sbz_api.bgm_handles[player_name] = core.sound_play(sound_name, {
            to_player = player_name,
            gain = volume,
        })

        if not sbz_api.bgm_on then return end
        core.after(sound_length + math.random(10, 100), function() -- i introduce random silence here, just because
            sbz_api.play_random_bgm(player)
        end)
    end,
    modname = {
        ["areas"] = "Areas",
        ["areasprotector"] = "Areasprotector",
        ["controls"] = "Controls",
        ["creative"] = "Creative",
        ["drawers"] = "Drawers",
        ["extended_placement"] = "Extended Placement",
        ["hbsprint"] = "HB Sprint",
        ["hotbar_switching"] = "Hotbar Switching",
        ["hudbars"] = "HUD Bars",
        ["jumpdrive"] = "Jumpdrive",
        ["mesecons_mvps"] = "Mesecons MVPs",
        ["minetest-fmod"] = "Minetest FMOD",
        ["minetest-futil"] = "Minetest Futil",
        ["node_visuals"] = "Node Visuals",
        ["player_api"] = "Player API",
        ["playereffects"] = "Player Effects",
        ["player_monoids"] = "Player Monoids",
        ["replacer"] = "Replacer",
        ["sbz_abyss"] = "Skyblock: Zero Abyss",
        ["sbz_area_containers"] = "Skyblock: Zero Area Containers",
        ["sbz_armor"] = "Skyblock: Zero Armor",
        ["sbz_audio"] = "Skyblock: Zero Audio",
        ["sbz_base"] = "Skyblock: Zero Base",
        ["sbz_bio"] = "Skyblock: Zero Biology",
        ["sbz_chem"] = "Skyblock: Zero Chemistry",
        ["sbz_decor"] = "Skyblock: Zero Decoration",
        ["sbz_devtools"] = "Skyblock: Zero Devtools",
        ["sbz_instatube"] = "Skyblock: Zero Instatube",
        ["sbz_luacontroller"] = "Skyblock: Zero Lua Controller",
        ["sbz_luacontroller_devices"] = "Skyblock: Zero Lua Controller Devices",
        ["sbz_meteorites"] = "Skyblock: Zero Meteorites",
        ["sbz_multiblocks"] = "Skyblock: Zero Multiblocks",
        ["sbz_pipeworks"] = "Skyblock: Zero Pipeworks",
        ["sbz_planets"] = "Skyblock: Zero Planets",
        ["sbz_power"] = "Skyblock: Zero Power",
        ["sbz_progression"] = "Skyblock: Zero Progression",
        ["sbz_resources"] = "Skyblock: Zero Resources",
        ["sbz_runes"] = "Skyblock: Zero Runes",
        ["sbz_sub_blocks"] = "Skyblock: Zero Sub-Blocks",
        ["sbz_tools"] = "Skyblock: Zero Tools",
        ["sbz_ui_mods"] = "Skyblock: Zero User Interface",
        ["sethome"] = "Sethome",
        ["signs_lib"] = "Signs",
        ["slua"] = "slua",
        ["smartshop"] = "Smart Shop",
        ["stubes"] = "Stubes",
        ["travelnet"] = "Travelnet",
        ["unifieddyes"] = "Unified Dyes",
        ["visible_wielditem"] = "Visible Wielditem",
        ["vizlib"] = "Vizlib",
        ["where_from"] = "Where From?",
        ["pipeworks"] = "Pipeworks",
        ["copytool"] = "Copy Tool",
        ["sbz_wrench"] = "Skyblock: Zero Wrench",
        ["sbz_screwdriver"] = "Skyblock: Zero Screwdriver",
        ["sbz_ui"] = "Skyblock: Zero User Interface",
        ["*builtin*"] = "Built In",
        ["sbz_matsci"] = "Skyblock: Zero Material Science",
    },
    -- Safety net blockers are functions that can prevent a safety-net action.
    -- Register blockers with register_safety_netblocker(func); each receives
    -- player_name and pos. If any blocker returns false, activate_safetynet
    -- returns false. If all blockers allow the action, it returns true.
    safety_netblockers = {}, -- moved here due to mod load order issues
    register_safety_netblocker = function(func)
        table.insert(sbz_api.safety_netblockers, func)
    end,
    activate_safetynet = function(player_name, pos)
        for _, func in ipairs(sbz_api.safety_netblockers) do
            if func(player_name, pos) == false then return false end
        end

        return true
    end,
}

if sbz_api.server_optimizations == "auto" then
    sbz_api.server_optimizations = not core.is_singleplayer()
elseif sbz_api.server_optimizations == "on" then
    sbz_api.server_optimizations = true
elseif sbz_api.server_optimizations == "off" then
    sbz_api.server_optimizations = false
end

-- That text art was generated with figlet
print(([[
%s[0;32m
 ____  _          _     _            _        _____
/ ___|| | ___   _| |__ | | ___   ___| | ___  |__  /___ _ __ ___
\___ \| |/ / | | | '_ \| |/ _ \ / __| |/ (_)   / // _ \ '__/ _ \
 ___) |   <| |_| | |_) | | (_) | (__|   < _   / /|  __/ | | (_) |
|____/|_|\_\\__, |_.__/|_|\___/ \___|_|\_(_) /____\___|_|  \___/
            |___/
Version: %s
Dev: %s
Server Optimizations: %s
%s[0m
]]):format("\x1b", sbz_api.version, sbz_api.is_version_dev and "true" or "false", sbz_api.server_optimizations, "\x1b"))

sbz_api.get_version_string = function()
    local game_name = "Skyblock: Zero "
    local version_string = "Release " .. sbz_api.version
    if sbz_api.is_version_dev then version_string = version_string .. "-dev" end

    if sbz_api.debug then version_string = version_string .. " debug " end
    if sbz_api.server_optimizations then version_string = version_string .. " server-optimized" end

    return game_name .. "(" .. version_string .. ")"
end

sbz_api.get_simple_version_string = function()
    return S("Skyblock: Zero (Release @1@2)", sbz_api.version, sbz_api.is_version_dev and "-dev" or "")
end

-- /community is added here, because it's what a fork is likely to change
core.register_chatcommand("community", {
    privs = { ["interact"] = true }, -- useful in a server I guess? if someone has had their interact taken away, they might not have the best things to add to discussions
    func = function(name, param)
        core.show_formspec(
            name,
            "sbz_base:blabla_does_not_matter_and_i_am_thankful_for_it",
            [[
formspec_version[8]
size[15,5;true]

container[0.2,0.2]
hypertext[0,0;14.8,4.8;_;
<global font=mono>
<tag name=url color=cyan hovercolor=blue>
If you have any bug reports or suggestions for Skyblock Zero, or want to talk about it with other people, you may reach out to these places:

<b>Codeberg</b>: <action name=codeberg url=https://codeberg.org/skyblock_zero/skyblock_zero><url>https://codeberg.org/skyblock_zero/skyblock_zero</url></action> <- preferred place to make bug reports
<b>Discord</b>: <action name=dc url=https://discord.gg/kHPbzrfcJ4><url>https://discord.gg/kHPbzrfcJ4</url></action>
<b>ContentDB</b>: <action name=cdb url=https://content.luanti.org/packages/zanderdev/skyblock_zero/><url>https://content.luanti.org/packages/zanderdev/skyblock_zero/</url></action>
]
container_end[]
        ]]
        )
    end,
})

---Call `f` for every entry of `t`; a truthy return value replaces the entry.
---@generic T: table
---@param t T
---@param f fun(a: any, b: any): any? Receives `(key, value)`, or `(value, key)` when `key_last` is true.
---@param key_last boolean?
---@return T t The same table.
sbz_api.for_each = function(t, f, key_last)
    for k, v in pairs(t) do
        local ret
        if key_last then
            ret = f(v, k)
        else
            ret = f(k, v)
        end
        if ret then t[k] = ret end
    end
    return t
end

local wallmounted_to_dir = {
    [0] = vector.new(0, 1, 0),
    [1] = vector.new(0, -1, 0),
    [2] = vector.new(1, 0, 0),
    [3] = vector.new(-1, 0, 0),
    [4] = vector.new(0, 0, 1),
    [5] = vector.new(0, 0, -1),
}

function iterate_around_pos(pos, func, include_self)
    for i = 0, 5 do
        local dir = vector.copy(wallmounted_to_dir[i])
        func(pos + dir, dir)
    end
    if include_self then func(pos, vector.zero()) end
end

local v_zero = vector.zero()
---@param pos vector
---@param func fun(pos: vector, dir: vector) `dir` is shared between calls and must not be modified.
---@param include_self boolean? Also call `func(pos, vector.zero())`.
function sbz_api.iterate_around_pos_nocopy(pos, func, include_self) -- for small optimizations where you know that the vector wont get changed
    for i = 0, 5 do
        local dir = wallmounted_to_dir[i]
        func(pos + dir, dir)
    end
    if include_self then func(pos, v_zero) end
end

function iterate_around_radius(pos, func, rad)
    rad = rad or 1
    for x = -rad, rad do
        for y = -rad, rad do
            for z = -rad, rad do
                local vec = vector.new(x, y, z)
                vec = vec + pos
                func(vec)
            end
        end
    end
end

core.register_on_newplayer(function(player)
    player:set_pos({ x = 0, y = 1, z = 0 })

    local inv = player:get_inventory()
    local name = player:get_player_name()
    if inv then
        if inv:contains_item("main", "sbz_progression:questbook") then
            sbz_api.displayDialogLine(name, S("You already had a questbook before joining."))
        else
            if inv:room_for_item("main", "sbz_progression:questbook") then
                inv:add_item("main", "sbz_progression:questbook")
            else
                sbz_api.displayDialogLine(name, S("Your inventory is full. Can't give you a questbook. Use /qb"))
            end
        end
    end
end)

core.register_on_joinplayer(function(ref, last_login)
    local privs = core.get_player_privs(ref:get_player_name())
    privs.home = true
    privs.tp = true
    core.set_player_privs(ref:get_player_name(), privs)

    ref:override_day_night_ratio(0)
end)

local function can_stand_in(pos)
    local def = core.registered_nodes[core.get_node(pos).name]
    return def and not def.walkable
end

-- Teleports the player on top of the core, or back into the abyss if they are trapped there.
-- People build on the core, so take the first free spot above it instead of suffocating them in a machine.
function sbz_api.send_to_core(player)
    local pstate = sbz_api.allow_players_in_abyss
    local name = player:get_player_name()
    if type(pstate) == "table" and pstate[name] and pstate[name].state == "trapped" then
        player:set_pos({ x = 0, y = -30911, z = 0 })
        return
    end
    local pos = vector.new(0, 1, 0)
    for y = 1, 64 do
        local feet = vector.new(0, y, 0)
        if can_stand_in(feet) and can_stand_in(vector.offset(feet, 0, 1, 0)) then
            pos = feet
            break
        end
    end
    player:set_pos(pos)
end

core.register_chatcommand("core", {
    description = S("Go back to the core."),
    privs = {},
    func = function(name, param)
        local player = core.get_player_by_name(name)
        if not player then return end
        sbz_api.send_to_core(player)
        sbz_api.displayDialogLine(name, S("Sent you back to the Core.")) -- "Sent" used in place of "Beamed" because not enough people watch Star Trek
    end,
})

-- sound play override for fakeplayer safety
local old_sound_play = core.sound_play
---@param spec SimpleSoundSpec
---@param parameters? SoundParameter
---@param ephemeral? false
---@return SoundID
---@overload fun(spec: SimpleSoundSpec, parameters: SoundParameter, ephemeral: true)
local function sound_play(spec, parameters, ephemeral)
    if parameters and parameters.object and type(parameters.object) == "table" then
        if type(parameters.object.get_pos) == "function" then parameters.pos = parameters.object:get_pos() end
        parameters.object = nil
    end

    return old_sound_play(spec, parameters, ephemeral)
end
core.sound_play = sound_play

-- bgm stuffs
---@type table<string, SoundID> Player name -> handle of the playing background track.
local handles = {}

sbz_api.bgm_handles = handles
core.register_chatcommand("bgm_volume", {
    description = S("Adjusts volume of background music"),
    params = "[volume, 0 to 100%]",
    func = function(name, param)
        local volume = tonumber(param)
        if volume == nil or volume < 0 or volume > 100 then
            return false, S("Needs to be a number between 0 and 100, 100 is the default volume.")
        end
        local player = core.get_player_by_name(name or "")
        if not player then return end
        local meta = player:get_meta()
        meta:set_int("bgm_volume", volume)
        meta:set_int("has_set_volume", 1)
        local handle = sbz_api.bgm_handles[player:get_player_name()]
        if handle then core.sound_fade(handle, 4, (volume / 100) + 0.001) end -- HACK: +0.001 so it doesn't delete the sound xDD
        return true, S("Set the background volume to @1.", volume)
    end,
})

---@param player PlayerRef
sbz_api.reset_skybox = function(player)
    -- disable the sun, moon, clouds, stars and sky
    player:set_sky({
        base_color = "#000000",
        type = "skybox",
        textures = { "sb_top.png", "sb_bot.png", "sb_front.png", "sb_back.png", "sb_right.png", "sb_left.png" },
        sky_color = {
            day_sky = "#000000",
            day_horizon = "#000000",
            dawn_sky = "#000000",
            dawn_horizon = "#000000",
            night_sky = "#000000",
            night_horizon = "#000000",
            indoors = "#000000",
        },
        auto_dim_skybox = false,
    })

    player:set_sun({
        visible = false,
        sunrise_visible = false,
    })

    player:set_moon({
        visible = false,
    })

    player:set_clouds({
        density = 0,
        color = "#00000000",
        ambient = "#00000000",
    })

    player:set_stars({
        visible = false,
    })
end

sbz_api.chat_message_hooks = {
    version = {},
    reminders = {},
}

---Register a hook for version or reminder chat messages.
---@param kind "version"|"reminders"
---@param callback fun(player: PlayerRef, reminder: table?): "show_always"|"show_never"|nil
function sbz_api.register_chat_message_hook(kind, callback)
    assert(sbz_api.chat_message_hooks[kind], "Invalid chat message hook: " .. tostring(kind))
    assert(type(callback) == "function", "Callback must be a function")

    table.insert(sbz_api.chat_message_hooks[kind], callback)
end

---Get the first valid display override registered for a message.
local function get_chat_message_mode(kind, player, reminder)
    for _, callback in ipairs(sbz_api.chat_message_hooks[kind]) do
        local result = callback(player, reminder)

        if result == "show_always" or result == "show_never" then return result end
    end
end

local reminders = {
    {
        key = "core_reminder_shown",
        label = S("How to Teleport to the Core"),
        max = 5,
        message = S("You can always use the in-menu button to teleport back to the Core (but @1 also works).", "/core"),
    },
    {
        key = "qb_reminder_shown",
        label = S("How to Retrieve Quest Book"),
        max = 25,
        message = S("If lose your Quest Book, use @1 to get it back.", "/qb"),
    },
    {
        key = "community_reminder_shown",
        label = S("Links and Community Info"),
        max = 125,
        message = S("@1 for website URLs, Discord, source code, friendship, etc.", "/community"),
    },
}

sbz_api.chat_message_reminders = reminders

-- Player version-message preference
sbz_api.register_chat_message_hook("version", function(player)
    local mode = player:get_meta():get_string("sbz_chat_version_mode")

    if mode == "show_always" or mode == "show_never" then
        return mode
    end
end)

-- Player reminder preferences
sbz_api.register_chat_message_hook("reminders", function(player, reminder)
    if not reminder then return end

    local mode = player:get_meta():get_string(
        "sbz_chat_reminder_" .. reminder.key
    )

    if mode == "show_always" or mode == "show_never" then
        return mode
    end
end)

core.register_on_joinplayer(function(player)
    local player_name = player:get_player_name()
    local meta = player:get_meta()

    -- Toggleable Version Message
    local version_mode = get_chat_message_mode("version", player)

    if version_mode == "show_always" or (version_mode ~= "show_never" and sbz_api.welcome_messages) then
        core.chat_send_player(player_name, sbz_api.get_simple_version_string())
    end

    -- Toggleable Reminders (or default max showings as listed)
    for _, reminder in ipairs(reminders) do
        local join_count = meta:get_int(reminder.key)
        local mode = get_chat_message_mode("reminders", player, reminder)

        local should_show = mode == "show_always"
            or (mode ~= "show_never" and sbz_api.welcome_messages and join_count < reminder.max)

        if should_show then core.chat_send_player(player_name, reminder.message) end

        if sbz_api.welcome_messages then meta:set_int(reminder.key, join_count + 1) end
    end

    -- play bgm
    if sbz_api.bgm_on then sbz_api.play_random_bgm(player) end

    -- disable the sun, moon, clouds, stars and sky
    sbz_api.reset_skybox(player)

    -- set hotbar
    player:hud_set_hotbar_image("hotbar.png")
    player:hud_set_hotbar_selected_image("hotbar_selected.png")

    player:set_physics_override({
        sneak_glitch = true, -- allow fun
    })

    player_monoids.step_up_mode:add_change(player, "floaty") -- non-jank block jump physics/logic

    local player_info = core.get_player_information(player:get_player_name())
    if player_info and player_info.protocol_version < 44 then -- 44 = 5.9.0
        -- <b>bold</b> of me to be using hypertext haha
        core.show_formspec(
            player:get_player_name(),
            "",
            [[
size[20,18]
real_coordinates[true]
hypertext[0.2,0.2;19.6,17.8;h;<center><bigger>Warning!</bigger></center>
It appears like you are using an outdated version of Luanti, or a client based on Luanti that hasn't been keeping up to date.
Skyblock Zero on multiplayer is playable with your client, but you may experience errors in the chat, or things not working how they should.

Issues that may arise:
- Machines not being able to be rotated
- Random errors in the chat
- Some entities not rendering (like the turret)
- UI being broken

The only fix for this is to update your client to Luanti 5.9.0 <b>or above</b>.
If you are on Multicraft, or other types of Luanti clients, try switching to regular Luanti instead.
]
button_exit[0.2,16.2;19.6,1.5;exit;Continue to play]
    ]]
        )
    end
end)

core.register_on_respawnplayer(function(ref)
    -- dying is not a way out of the abyss, send_to_core keeps trapped players there
    sbz_api.send_to_core(ref)
    return true
end)

core.register_chatcommand("killme", {
    description = S("Kills you."),
    privs = { ["interact"] = true },
    func = function(name)
        local player = core.get_player_by_name(name)
        if not player then return false, "???" end
        player:set_hp(0, {
            type = "set_hp",
            custom_type = "__builtin:kill_command",
        })
    end,
})

core.register_on_player_hpchange(function(player, hp_change, reason)
    if hp_change >= 0 then return hp_change end
    local player_name = player:get_player_name()
    if not core.is_creative_enabled(player_name) then return hp_change end
    if reason.custom_type == "__builtin:kill_command" then return hp_change end
    return 0, true
end, true)

-- for the immersion
core.register_on_chat_message(function(name, message)
    local players = core.get_connected_players()
    if #players == 1 then
        sbz_api.displayDialogLine(name, S("You talk. But there is no one to listen."))
        unlock_achievement(name, "qid_secret_desolate")
    end
    return false
end)

core.register_globalstep(function(_)
    core.set_timeofday(0)
end)

-- inter-mod utils
-- use sbz_api.count_nodes_within_radius this is deprecated
function count_nodes_within_radius(pos, nodenames, radius)
    local radius_vector = vector.new(radius, radius, radius)
    return #core.find_nodes_in_area(vector.subtract(pos, radius_vector), vector.add(pos, radius_vector), nodenames)
end

sbz_api.count_nodes_within_radius = count_nodes_within_radius

-- returns the first node pos
function is_node_within_radius(pos, nodenames, radius)
    local radius_vector = vector.new(radius, radius, radius)
    return core.find_nodes_in_area(vector.subtract(pos, radius_vector), vector.add(pos, radius_vector), nodenames)[1]
end

function is_air(pos)
    local node = core.get_node(pos).name
    local reg = core.registered_nodes[node]
    if not reg then return false end
    return reg.air or reg.air_equivalent or node == "air"
end

sbz_api.is_air = is_air

-- Feed dropped item entities overlapping the node cell at pos to insert_fn,
-- which must return the leftover stack (or nil if it took everything).
-- Leftovers are dropped back at a nearby air spot so nothing is lost.
---@param pos vector
---@param insert_fn fun(stack: ItemStack): ItemStack?
function sbz_api.collect_dropped_items(pos, insert_fn)
    local padding = 0.05
    local min_pos = vector.subtract(pos, 0.5 + padding)
    local max_pos = vector.add(pos, 0.5 + padding)
    for _, obj in pairs(core.get_objects_in_area(min_pos, max_pos)) do
        local entity = obj:get_luaentity() --[[@as ItemEntity?]]
        if entity and entity.name == "__builtin:item" then
            local itemstring = entity.itemstring
            if itemstring ~= "" then
                local leftover = insert_fn(ItemStack(itemstring))
                entity.itemstring = ""
                if leftover and not leftover:is_empty() then
                    local drop_pos = core.find_node_near(pos, 1, { "air" }, false) or vector.offset(pos, 0, 1, 0)
                    core.item_drop(leftover, nil, drop_pos)
                end
            end
            obj:remove()
        end
    end
end

-- Use this for on_place functions if you want the pointed node's on_rightclick to take precedence,
-- like it is the case when placing a normal node that has no on_place definition.
-- (Should be used if you don't do something with the under node, e.g. when only placing a node above.)
---@param on_place sbz_api.OnPlace
---@return sbz_api.OnPlace
function sbz_api.on_place_precedence(on_place)
    return function(...)
        local itemstack, placer, pointed_thing = ...
        local under = pointed_thing.under
        if under then
            local node = core.get_node(under)
            local def = core.registered_nodes[node.name]
            if
                def
                and def.on_rightclick
                and not (placer and placer:is_player() and placer:get_player_control().sneak)
            then
                return def.on_rightclick(under, node, placer, itemstack, pointed_thing) or itemstack
            end
        end
        return on_place(...)
    end
end

---@param x number
---@param min number
---@param max number
---@return number
function sbz_api.clamp(x, min, max)
    return math.max(math.min(x, max), min)
end

---@generic T: table
---@param t T
---@return T t The same table.
function sbz_api.make_immutable(t)
    for k, v in pairs(t) do
        if type(v) == "table" then
            sbz_api.make_immutable(v)
            local mt = table.copy(getmetatable(v) or {})
            if not mt.immutable then
                mt.immutable = true
                mt.newindex = function(t_, k_, v_)
                    error("Immutable!", 2)
                end
                mt.index = v
                setmetatable(v, mt)
            end
        end
    end
    return t
end

--[[
    These 4 lines of code that can pretty much replace vm.lua, are from:
    https://github.com/mt-mods/technic/blob/379bedc20d7ab11c758afa52d5916b23dced5354/technic/helpers.lua#L102 to line 107
]]

---@param pos vector
---@return Node.get
function sbz_api.get_or_load_node(pos)
    local node = core.get_node_or_nil(pos)
    if node then return node end
    core.load_area(pos)
    return core.get_node(pos)
end

local MP = core.get_modpath("sbz_base")

dofile(MP .. "/legacy.lua")
dofile(MP .. "/override_for_areas.lua")
dofile(MP .. "/override_descriptions.lua")
dofile(MP .. "/vm.lua")
dofile(MP .. "/queue.lua")
dofile(MP .. "/override_for_other.lua")
dofile(MP .. "/lag_delayer.lua")
dofile(MP .. "/sbz_node_damage.lua")
dofile(MP .. "/sbz_on_hover.lua")
dofile(MP .. "/sbz_player_inside.lua")
dofile(MP .. "/playtime_and_afk.lua")
dofile(MP .. "/toggle_areas_hud.lua")
dofile(MP .. "/cache.lua")
dofile(MP .. "/color.lua")
dofile(MP .. "/recipe.lua")
dofile(MP .. "/space_movement.lua")
dofile(MP .. "/pick_block.lua")

-- yeah you actually have to do this
-- definition copied from mtg
core.override_item("", {
    --    wield_scale = { x = 1, y = 1, z = 2.5 },
    tool_capabilities = {
        full_punch_interval = 0.9,
        max_drop_level = 0,
        groupcaps = {
            crumbly = { times = { [2] = 3.00, [3] = 0.70 }, uses = 0, maxlevel = 1 },
            snappy = { times = { [3] = 0.40 }, uses = 0, maxlevel = 1 },
            oddly_breakable_by_hand = { times = { [1] = 3.50, [2] = 2.00, [3] = 0.70 }, uses = 0 },
        },
        damage_groups = { fleshy = 1 },
    },
})

function table.override(x, y)
    if y == nil then return x end
    x = table.copy(x)
    for k, v in pairs(y) do
        x[k] = v
    end
    return x
end

---Collect the non-empty results of `filtering_function` for every node within a cube around `start_pos`, excluding it.
---A single return value is stored as-is, several are stored as a list.
---@param start_pos vector
---@param radius integer
---@param filtering_function fun(pos: vector): table? `pos` is reused between calls.
---@param break_after_one_result boolean?
---@return table[]
sbz_api.filter_node_neighbors = function(start_pos, radius, filtering_function, break_after_one_result)
    local returning = {}
    local pos = vector.new()
    for x = -radius, radius do
        for y = -radius, radius do
            for z = -radius, radius do
                if not (x == 0 and y == 0 and z == 0) then
                    pos.x = start_pos.x + x
                    pos.y = start_pos.y + y
                    pos.z = start_pos.z + z
                    local filter_results = { filtering_function(pos) }

                    if #filter_results == 1 then
                        returning[#returning + 1] = table.copy(filter_results[1])
                    elseif #filter_results ~= 0 then
                        returning[#returning + 1] = table.copy(filter_results)
                    end
                    if break_after_one_result and #filter_results > 0 then return returning end
                end
            end
        end
    end
    return returning
end

-- for funny_air
---Line of sight that sees through air and `transparent` nodes.
---@param p1 vector
---@param p2 vector
---@param iters integer? Recursion depth, internal.
---@return boolean
function sbz_api.line_of_sight(p1, p2, iters)
    iters = iters or 0
    if iters > 128 then
        return false -- we probably entered an infinite loop.... so yea now we wont
    end
    if vector.equals(p1:apply(math.floor), p2:apply(math.floor)) then return true end
    local success, pos = core.line_of_sight(p1, p2)
    if success then return true end
    local nodename = core.get_node(pos).name
    local ndef = core.registered_nodes[nodename]
    if ndef.air or (ndef.groups and ndef.groups.transparent and ndef.groups.transparent >= 1) then
        -- we need to somehow advance pos to like the next node..
        -- p1 -> pos -> p2
        -- Yeah I don't know, oh wait vector.direction is that isn't it?
        local dir = vector.direction(p1, p2)
        local new_pos = pos + dir
        return sbz_api.line_of_sight(new_pos, p2, iters + 1)
    else
        return false
    end
end

---Punch an object; non-players and hitters without a player are damaged directly by armor group.
---@param target ObjectRef
---@param hitter ObjectRef?
---@param time_from_last_punch number?
---@param tool_caps ToolCapabilities
---@param dir vector?
function sbz_api.punch(target, hitter, time_from_last_punch, tool_caps, dir)
    if (target:is_player()) and hitter ~= nil and not hitter.is_fake_player then
        target:punch(hitter, time_from_last_punch, tool_caps, dir)
    else
        -- entity damage mechanism, see... uhh... the f#ck@ng lua api xD
        -- at first I thought "why the hell is this here"
        -- now I know
        time_from_last_punch = time_from_last_punch or 0
        local damage = 0
        local armor_groups = target:get_armor_groups()
        for group, group_damage in pairs(tool_caps.damage_groups or {}) do
            damage = damage
                + group_damage
                    * sbz_api.clamp(time_from_last_punch / (tool_caps.full_punch_interval or 0), 0, 1)
                    * ((armor_groups[group] or 0) / 100)
        end
        target:set_hp(math.max(0, target:get_hp() - damage))
    end
end

local fib_cache = {}
-- refer to: https://stackoverflow.com/questions/9600801/evenly-distributing-n-points-on-a-sphere
local function fibonacci_sphere_points(samples)
    if fib_cache[samples] then return fib_cache[samples] end

    local points = {}
    local phi = math.pi * (3 - math.sqrt(5))

    for i = 0, samples - 1 do
        local y = 1 - (i / (samples - 1)) * 2
        local radius = math.sqrt(math.max(0, 1 - y * y))
        local theta = phi * i
        local x = math.cos(theta) * radius
        local z = math.sin(theta) * radius
        points[i + 1] = vector.new(x, y, z)
    end

    fib_cache[samples] = points
    return points
end

---Damage and push objects and play the sound of an explosion.
---@param ctx sbz_api.ExplosionCtx
sbz_api._start_explosion = function(ctx)
    local MAX_ENTITIES = 9 -- finely tuned by means of divine revelation
    local entity_count = 0

    -- Damage & knockback to objects
    for _, obj in ipairs(core.get_objects_inside_radius(ctx.pos, math.sqrt(ctx.r))) do
        if entity_count >= MAX_ENTITIES then break end
        entity_count = entity_count + 1

        local dir = obj:get_pos() - ctx.pos
        local len = vector.length(dir)

        if len == 0 then
            dir = vector.new(0, 1, 0)
            len = 0.01
        end

        if sbz_api.can_move_object(obj:get_armor_groups()) then
            obj:add_velocity(vector.normalize(dir) * (ctx.r - len) * ctx.knockback_strength)
        end
        -- this is intentional. HP is only removed when there is line of sight, but velocity is added anyway
        if sbz_api.line_of_sight(ctx.pos, obj:get_pos()) then
            local dmg = math.abs((ctx.r - len) * ctx.extra_damage)
            local groups = obj:get_armor_groups()
            local tool_caps = {
                full_punch_interval = 0,
                damage_groups = {},
            }
            -- pick whichever damage group is more protected
            if (groups.matter or 0) <= (groups.antimatter or 0) then
                tool_caps.damage_groups.matter = dmg
            else
                tool_caps.damage_groups.antimatter = dmg
            end

            sbz_api.punch(obj, nil, 100, tool_caps, dir)
        end
    end

    if ctx.sound then
        core.sound_play("gen_explosion_with_reverb", {
            gain = 2.5,
            max_hear_distance = ctx.r * ctx.r,
            pos = ctx.pos,
        }, true)
    end
end

local function process_explosion_batch(ctx)
    local batch_size = 50
    local processed = 0

    while ctx.i <= ctx.total and processed < batch_size do
        local dir = ctx.ray_dirs[ctx.i]
        local raycast = core.raycast(ctx.pos, ctx.pos + dir * ctx.r, false, true)

        local wear = 0
        for pointed in raycast do
            if pointed.type == "node" then
                local target_pos = pointed.under
                local nodename = core.get_node(target_pos).name
                local ndef = core.registered_nodes[nodename] --[[@as NodeDef]]
                if not ndef then break end

                wear = wear + (1 / core.get_item_group(nodename, "explody"))
                --the explody group hence signifies roughly how many such nodes in a straight line it can break before stopping
                --although this is very random
                if wear > ctx.power or core.is_protected(target_pos, ctx.owner) then break end

                if ndef.on_blast then
                    ndef.on_blast(target_pos, ctx.power, ctx.pos, ctx.owner, ctx.r)
                else
                    core.set_node(target_pos, { name = ndef._exploded or "air" })
                end
            end
        end

        ctx.i = ctx.i + 1
        processed = processed + 1
    end

    if ctx.i <= ctx.total then sbz_api.delay_if_laggy(function()
        process_explosion_batch(ctx)
    end) end
end

--- Async is todo, and it wont be true async, just the function would be delayed, useful for something like a detonator
---@param pos vector
---@param r number Radius.
---@param power number Damage budget along each ray; compared against the nodes' `explody` group.
---@param async boolean? Delay the explosion with `delay_if_laggy`.
---@param owner string? Player name checked for protection. Default "".
---@param extra_damage number? Default `power`.
---@param knockback_strength number? Default 2.5.
---@param sound boolean? Play the explosion sound.
sbz_api.explode = function(pos, r, power, async, owner, extra_damage, knockback_strength, sound)
    local total_rays = math.min(math.pi * r * r, 3000)

    local ctx = {
        pos = pos,
        r = r,
        power = power,
        owner = owner or "",
        extra_damage = extra_damage or power,
        knockback_strength = knockback_strength or 2.5,
        sound = sound,
        i = 1,
        total = total_rays,
        ray_dirs = fibonacci_sphere_points(total_rays),
    }

    if async then
        sbz_api.delay_if_laggy(function()
            sbz_api.explode(pos, r, power, false, owner, extra_damage, knockback_strength, sound)
        end)
    else
        -- 1. Trigger the start effects (Damage, Sound, Knockback)
        sbz_api._start_explosion(ctx)
        -- 2. Batched raycasting for nodes
        process_explosion_batch(ctx)
    end
end

---Make a tool recharge from the battery it is used on.
---@param charge_per_1_wear number Power per wear point.
---@param after fun(stack: ItemStack, user: ObjectRef?, pointed: PointedThing)? Called after recharging.
---@return sbz_api.OnPlace
sbz_api.on_place_recharge = function(charge_per_1_wear, after)
    return function(stack, user, pointed)
        if pointed.type ~= "node" then return end
        local target = pointed.under
        if core.is_protected(target, user:get_player_name()) then
            return core.record_protection_violation(target, user:get_player_name())
        end

        local target_node = core.get_node(target)
        local target_node_name = target_node.name
        if core.get_item_group(target_node_name, "sbz_battery") == 0 then
            sbz_api.on_place_precedence(function() end)(stack, user, pointed)
            return
        end

        local player = user and core.get_player_by_name(user:get_player_name())
        if player and player:get_player_control().sneak then
            -- pointed node is a battery and user is sneaking
            -- => don't recharge, display UI
            local def = core.registered_nodes[target_node_name]
            if def and def.on_rightclick then
                def.on_rightclick(target, target_node, user, stack, pointed)
                return
            end
        end

        local target_meta = core.get_meta(target)
        local targets_power = target_meta:get_int("power")

        local wear = stack:get_wear()
        -- wear repaired = min(wear calculation (may return bigger than wear), the entire wear)
        -- ok this is confusing I know, but just remember that wear_repaired is subtracted
        local wear_repaired = math.min(math.floor(targets_power / charge_per_1_wear), wear)
        targets_power = targets_power - (wear_repaired * charge_per_1_wear)
        local target_def = core.registered_nodes[target_node_name]

        target_meta:set_int("power", targets_power)
        if sbz_api.battery_power_changed then sbz_api.battery_power_changed(target, targets_power) end
        target_def.action(target, target_node, target_meta, 0, wear_repaired * charge_per_1_wear)

        stack:set_wear((wear - wear_repaired))
        if after then after(stack, user, pointed) end
        return stack
    end
end

---@param charge_per_1_wear number Power per wear point.
---@param after fun(stack: ItemStack)? Called after recharging.
---@return fun(stack: ItemStack, usable_power: number): ItemStack, number
sbz_api.powertool_charge = function(charge_per_1_wear, after)
    ---@return ItemStack, number
    return function(stack, usable_power)
        local used_power = 0
        local wear = stack:get_wear()
        local wear_repaired = math.min(math.floor(usable_power / charge_per_1_wear), wear)
        used_power = wear_repaired * charge_per_1_wear

        stack:set_wear(wear - wear_repaired)
        if after then after(stack) end
        return stack, used_power
    end
end

---@param armor_groups Groups.armor
---@return boolean
function sbz_api.can_move_object(armor_groups)
    if armor_groups.no_move then return false end
    if armor_groups.immortal and not armor_groups.can_move then return false end
    return true
end

---@param placer ObjectRef
---@return vector
function sbz_api.get_pos_with_eye_height(placer)
    local p = placer:get_pos()
    if not placer.is_fake_player then p.y = p.y + (placer:get_properties().eye_height or 0) end
    return p
end

-- use this as a lag measuring function
---@return number
function sbz_api.clock_ms()
    return os.clock() * 1000
end

---@param name string
---@param f fun()
function sbz_api.benchmark(name, f)
    local t0 = os.clock()
    f()
    core.log("verbose", name .. " TOOK: " .. (os.clock() - t0) * 1000 .. "ms")
end

core.register_entity("sbz_base:debug_entity", {
    initial_properties = {
        static_save = false,
        pointable = false,
        visual = "cube",
        visual_size = { x = 1.2, y = 1.2, z = 1.2 },
        use_texture_alpha = true,
        glow = 14,
        damage_texture_modifier = "",
        shaded = false,
        backface_culling = true,
        textures = {
            "matter_blob.png^[opacity:200",
            "matter_blob.png^[opacity:200",
            "matter_blob.png^[opacity:200",
            "matter_blob.png^[opacity:200",
            "matter_blob.png^[opacity:200",
            "matter_blob.png^[opacity:200",
        },
    },
    on_activate = function(self, staticdata, dtime_s)
        if staticdata and #staticdata ~= 0 then
            self.object:set_properties({
                colors = {
                    staticdata,
                    staticdata,
                    staticdata,
                    staticdata,
                    staticdata,
                    staticdata,
                },
            })
        end
        core.after(8, function()
            if self.object:is_valid() then self.object:remove() end
        end)
    end,
})

-- errors come last.
local old_handler = core.error_handler

---@param error any
---@param stack_level integer
---@return string
local function error_handler(error, stack_level)
    return (old_handler(error, stack_level) or "")
        .. ("\n==============\n%s\n=============="):format(sbz_api.get_version_string())
end
core.error_handler = error_handler

core.log("verbose", "Skyblock: Zero's Base Mod has finished loading.")
