local S = core.get_translator("sbz_abyss")
local PF = core.get_modpath("sbz_abyss") .. "/prefabs/"

sbz_realms.register_trigger("sbz_abyss:teleporter", "on_enter_node", "teleport", {
    { type = "string", id = "id", name = "Teleport group name", default = "" },
    { type = "string", id = "teleport", name = "Teleport to group name", default = "" },
    { type = "boolean", id = "x", name = "Is on X plane", default = false },
    { type = "boolean", id = "n", name = "Is negative", default = false },
}, function(actions, state, ps)
    if not actions.conf.teleport or actions.conf.teleport == "" or type(actions.conf.teleport) ~= "string" then
        return
    end
    local other = sbz_realms.find_myself_withconf(actions, "id", actions.conf.teleport)
    if not other then return end
    local org = sbz_realms.find_blob_org(actions.pos, actions.node.name, -1, -1)

    if not org then return end
    local other_conf = sbz_realms.get_conf(other[1])
    if not other_conf then return end
    local other_org
    -- determine if the player needs to get redirected
    local r = math.rad(0)
    if actions.conf.x ~= other_conf.x or actions.conf.n ~= other_conf.n then
        if actions.conf.x == other_conf.x and actions.conf.n ~= other_conf.n then
            other_org = sbz_realms.find_blob_org(other[1], actions.node.name, 1, 1)
            r = math.rad(180)
        else
            if not actions.conf.x == true == not actions.conf.n == other_conf.n then
                other_org = sbz_realms.find_blob_org(other[1], actions.node.name, 1, -1)
                r = math.rad(90)
            else
                other_org = sbz_realms.find_blob_org(other[1], actions.node.name, -1, 1)
                r = math.rad(270)
            end
        end
    else
        other_org = sbz_realms.find_blob_org(other[1], actions.node.name, -1, -1)
        if not other_org then return end
        actions.player:add_pos(vector.subtract(other_org, org))
        return
    end
    if not other_org then return end
    local tv = vector.subtract(other_org, org)
    local premov = sbz_realms.rotate_vector(vector.add(actions.player:get_pos(), tv), other_org, r)
    local prerot = actions.player:get_look_horizontal() + r

    actions.player:set_look_horizontal(prerot)

    -- add_velocity works and set_velocity does not so I subtract the player velocity from it
    local v = actions.player:get_velocity()
    local rotated = sbz_realms.rotate_vector(v, vector.zero(), r)
    if v and rotated then actions.player:add_velocity(vector.subtract(rotated, v)) end

    core.after(0, function(actions, tv, other_org, v, r)
        if not actions.player then return end
        actions.player:set_pos(premov)
    end, actions, tv, other_org, v, r)
end)

local one_way_wait = {}

sbz_realms.register_trigger("sbz_abyss:one_way", "on_enter", "one_way", {
    { type = "boolean", id = "x", name = S("Is on X plane"), default = false },
    { type = "boolean", id = "n", name = S("Is negative"), default = false },
}, function(actions, state, ps)
    if not actions.conf then return end
    local name = actions.player:get_player_name()

    local d
    if actions.conf.x == false then
        d = "z"
    else
        d = "x"
    end

    local n = 1
    if actions.conf.n == true then n = -1 end
    if one_way_wait[name] ~= true then
        one_way_wait[name] = true
        core.after(0, function(actions, d, n, name)
            if not actions.player then return end
            local pos = actions.player:get_pos()
            local v = actions.player:get_velocity()
            if v[d] ~= 0 and ((n * v[d]) - math.abs(v[d])) == 0 then
                v[d] = -v[d]
                pos[d] = pos[d] - (0.1 * n)
                actions.player:set_pos(pos)
                actions.player:add_velocity(v)
            end
            one_way_wait[name] = false
        end, actions, d, n, name)
    end
end)

sbz_realms.register_trigger("sbz_abyss:check_point_pit", "on_enter_node", "parkour", {}, function(actions, state, ps)
    sbz_realms.send_event("sbz_abyss:check_point", actions, state, ps)
end)

sbz_realms.register_event("sbz_abyss:check_point", "parkour", {
    { type = "number", id = "point", name = S("Check point number"), default = 1 },
    { type = "boolean", id = "tele", name = S("Teleport to this node"), default = 1 },
}, function(actions, state, ps)
    if actions.conf.tele == true then
        if actions.conf.point == ps.point then
            actions.player:set_pos(actions.pos)
        elseif actions.conf.point == 0 and type(ps.point) ~= "number" then
            actions.player:set_pos(actions.pos)
        end
    end
end)

sbz_realms.register_trigger("sbz_abyss:check_point", "on_enter_node", "parkour", {}, function(actions, state, ps)
    if not actions then return end
    if not ps.point then ps.point = 0 end
    if actions.conf.point > 0 and actions.conf.point > ps.point then
        core.chat_send_player(actions.player_name, S("Check Point Set to: ") .. tostring(actions.conf.point))
        ps.point = actions.conf.point
    end
    if actions.conf.point == -1 then
        core.chat_send_player(actions.player_name, S("Check Point Reset"))
        ps.point = 0
    end
end)

-- Loot containers may be constructed more than once (prefabs place them via
-- set_node and mapgen re-constructs them afterwards), which seems to compound
-- the loot. At most one Super Jetpack part may end up in a container, so strip
-- any extras after loot generation. This is a terrible hack, I hate it.
---@param inv InvRef Inventory reference
local function keep_at_most_one_part(inv)
    local found = false
    for i = 1, inv:get_size("main") do
        local stack = inv:get_stack("main", i)
        local name = stack:get_name()
        if name == "sbz_abyss:super_jetpack_harness" or name == "sbz_abyss:super_jetpack_thruster" then
            if found then
                inv:set_stack("main", i, "")
            else
                found = true
                if stack:get_count() > 1 then
                    stack:set_count(1)
                    inv:set_stack("main", i, stack)
                end
            end
        end
    end
end

core.register_node("sbz_abyss:loot_container", {
    description = S("Loot Container"),
    drawtype = "normal",
    tiles = {
        "storinator_side.png",
        "storinator_side.png",
        "storinator_side.png",
        "storinator_side.png",
        "storinator_side.png",
        "storinator_side.png",
    },
    diggable = false,
    groups = { update_when_generated = 1, unbreakable = 1, public = 1, creative = 1, hidden_from_encyclopedia = 1 },
    drop = "",
    paramtype = "light",
    sbz_realms_statename = "loot",
    conf = { { type = "number", id = "scale", name = S("Item scale"), default = 1 } },
    on_construct = function(pos)
        if type(pos) ~= "table" then return end
        local meta = core.get_meta(pos)
        meta:set_string(
            "formspec",
            "size[8,9]" .. "list[current_name;main;0,0;8,4;]" .. "list[current_player;main;0,5;8,4;]" .. "listring[]"
        )
        meta:set_string("infotext", S("Loot Container"))
        local inv = meta:get_inventory()
        inv:set_list("main", {})
        inv:set_size("main", 8 * 4)

        local actions = sbz_realms.get_actions(pos)

        if not actions then
            sbz_realms.generate_loot(inv, { "main" }, 1)
        else
            local scale = 1
            if actions.conf and type(actions.conf.scale) == "number" then scale = scale * actions.conf.scale end
            sbz_realms.generate_loot(inv, { "main", actions.realm_type }, scale)
        end
        keep_at_most_one_part(inv)
    end,
})

sbz_realms.register_trigger("sbz_abyss:swap_prefab", "on_enter_node", "swap_prefab", {
    { type = "number", id = "id", name = S("Prefab to swap to"), default = "" },
    { type = "boolean", id = "chunk", name = S("Swap for map"), default = false },
}, function(actions, state, ps)
    if actions and actions.conf and actions.conf.id ~= "" then
        if actions.conf.chunk == true then
            sbz_realms.swap_prefab(actions, actions.conf.id)
        elseif actions.conf.chunk == false then
            sbz_realms.swap_prefab_chunk(actions, actions.conf.id, actions.pos)
        end
    end
end)

core.register_node(
    "sbz_abyss:structure_block",
    unifieddyes.def({
        description = S("Structure Block"),
        tiles = {
            "blank.png",
        },
        drawtype = "normal",
        paramtype = "light",
        diggable = false,
        groups = { unbreakable = 1, not_in_creative_inventory = 1 },
        drop = "",
    })
)
mesecon.register_mvps_stopper("sbz_abyss:structure_block")

core.register_abm({
    label = "Structure Block",
    nodenames = { "sbz_abyss:structure_block" },
    interval = 0,
    chance = 1,
    action = function(pos, node, active_object_count, active_object_count_wider)
        local prefab = sbz_realms.load_prefab_from_file(PF .. "rift_obelisk.prefab")
        if not prefab then return end
        sbz_realms.load_prefab(
            vector.subtract(pos, vector.new(1, 1, 1)),
            vector.add(pos, vector.new(31, 31, 31)),
            prefab
        )
    end,
})
