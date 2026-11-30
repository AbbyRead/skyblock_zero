-- Based on the sub_nav mod from Subnodeica, rewritten to reduce lag.

local DEFAULT_MAX_DIST = 1000
local HUD_OFFSET = { x = 0, y = -60 }
local HUD_COLOR = 0xcef0ff
local IMAGE_SCALE = { x = 6, y = 6 }
local Z_INDEX = -300

---@class sbz.Waypoint
---@field pos vector
---@field def sbz.WaypointDef

---@type table<integer, sbz.Waypoint>
local waypoints = {}
local next_id = 1

---@type table<string, integer[]> HUD ids per player name.
local player_huds = {}

function sbz_api.set_waypoint(pos, def)
    local id = next_id
    next_id = next_id + 1
    waypoints[id] = { pos = pos, def = def }
    return id
end

function sbz_api.move_waypoint(id, pos)
    local waypoint = id and waypoints[id]
    if not waypoint then return false end

    waypoint.pos = pos
    return true
end

function sbz_api.remove_waypoint(id)
    if id then waypoints[id] = nil end
end

function sbz_api.waypoint_update(player)
    local name = player:get_player_name()
    local old_huds = player_huds[name] or {}
    local huds = {}
    local player_pos = player:get_pos()

    for _, waypoint in pairs(waypoints) do
        local pos, def = waypoint.pos, waypoint.def
        local dist = vector.distance(player_pos, pos)

        if dist >= (def.dist or 0) and dist <= (def.max_dist or DEFAULT_MAX_DIST) then
            huds[#huds + 1] = player:hud_add({
                name = def.name,
                type = "waypoint",
                offset = HUD_OFFSET,
                z_index = Z_INDEX,
                precision = def.precision or 1,
                text = "m",
                number = HUD_COLOR,
                world_pos = pos,
            })

            if def.image then
                huds[#huds + 1] = player:hud_add({
                    type = "image_waypoint",
                    scale = IMAGE_SCALE,
                    z_index = Z_INDEX,
                    text = def.image,
                    world_pos = pos,
                })
            end
        end
    end

    for _, id in ipairs(old_huds) do
        player:hud_remove(id)
    end

    player_huds[name] = huds
end

function sbz_api.waypoint_update_all()
    for _, player in ipairs(core.get_connected_players()) do
        sbz_api.waypoint_update(player)
    end
end

core.register_on_joinplayer(sbz_api.waypoint_update)

core.register_on_leaveplayer(function(player)
    player_huds[player:get_player_name()] = nil
end)

core.register_globalstep(sbz_api.waypoint_update_all)
