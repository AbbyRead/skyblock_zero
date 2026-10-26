local S = core.get_translator("jumpdrive")

local has_vizlib = core.get_modpath("vizlib")

local remote_nodes = {
    ["jumpdrive:engine"] = true,
    ["jumpdrive:fleet_controller"] = true,
}

local function is_remote_node(pos)
    local node = sbz_api.get_or_load_node(pos)
    return remote_nodes[node.name] == true
end

local function link_remote(stack, pos, placer)
    local player_name = placer:get_player_name()

    if core.is_protected(pos, player_name) then
        core.record_protection_violation(pos, player_name)
        core.chat_send_player(player_name, S("You cannot link to a protected area!"))
        return
    end

    if not is_remote_node(pos) then
        core.chat_send_player(player_name, S("That node is not a jumpdrive or fleet controller."))
        return
    end

    local item_meta = stack:get_meta()
    item_meta:set_string("linked", core.serialize(pos))
    item_meta:set_string("description", S("Jumpdrive Remote (Linked to ") .. core.pos_to_string(pos) .. ")")

    core.chat_send_player(player_name, S("Jumpdrive remote linked to ") .. core.pos_to_string(pos))
end

---Parse a serialized position from item meta.
---@param serialized string
---@return vector? pos Nil if empty or malformed.
local function parse_pos(serialized)
    local pos = core.deserialize(serialized) --[[@as vector?]]
    if type(pos) == "table" and type(pos.x) == "number" and type(pos.y) == "number" and type(pos.z) == "number" then
        return pos
    end
end

---@param item_meta core.ItemStackMetaRef
---@param player_name string
---@return vector? linked Position of the linked jumpdrive or fleet controller
local function get_linked_pos(item_meta, player_name)
    local linked = parse_pos(item_meta:get_string("linked"))
    if not linked then
        core.chat_send_player(player_name, S("Not linked!"))
        return nil
    end

    if not is_remote_node(linked) then
        core.chat_send_player(player_name, S("Link is invalid, please link the remote to a jumpdrive again."))
        return nil
    end

    return linked
end

local function set_anchor(item_meta, pointed_pos, placer)
    local player_name = placer:get_player_name()
    local linked = get_linked_pos(item_meta, player_name)
    if not linked then return end

    local node = sbz_api.get_or_load_node(linked)
    if node.name == "jumpdrive:engine" then
        local radius = jumpdrive.get_radius(linked)
        local abs_delta = vector.apply(vector.subtract(pointed_pos, linked), math.abs)
        if abs_delta.x > radius or abs_delta.y > radius or abs_delta.z > radius then
            core.chat_send_player(player_name, S("Anchor is outside of the jump radius."))
            return
        end
    end

    local offset = vector.subtract(pointed_pos, linked)
    if offset.x == 0 and offset.y == 0 and offset.z == 0 then
        item_meta:set_string("anchor_offset", "")
        core.chat_send_player(player_name, S("Anchor reset to the jumpdrive itself."))
    else
        item_meta:set_string("anchor_offset", core.serialize(offset))
        core.chat_send_player(player_name, S("Anchor set to ") .. core.pos_to_string(pointed_pos))
    end
end

local function set_target(item_meta, pointed_pos, placer)
    local player_name = placer:get_player_name()
    local linked = get_linked_pos(item_meta, player_name)
    if not linked then return end

    if core.is_protected(linked, player_name) then
        core.record_protection_violation(linked, player_name)
        core.chat_send_player(player_name, S("The jumpdrive area is protected."))
        return
    end

    local node = sbz_api.get_or_load_node(linked)
    local def = core.registered_nodes[node.name]
    if not def or not def.on_receive_fields then return end

    local anchor_offset = parse_pos(item_meta:get_string("anchor_offset")) or vector.new(0, 0, 0)
    local target = vector.subtract(pointed_pos, anchor_offset)

    local fields = {
        x = target.x,
        y = target.y,
        z = target.z,
    }
    if node.name == "jumpdrive:engine" then fields.radius = jumpdrive.get_radius(linked) end

    def.on_receive_fields(linked, "", fields, placer)
    core.chat_send_player(player_name, S("Jumpdrive target set to ") .. core.pos_to_string(target))
end

-- while the remote interface is open, keep the linked node loaded
local active_remotes = {}

local function close_remote(player_name)
    local pos = active_remotes[player_name]
    if pos then
        core.forceload_free_block(pos, true)
        active_remotes[player_name] = nil
    end
end

local function open_remote_ui(item_meta, player_name)
    local linked = get_linked_pos(item_meta, player_name)
    if not linked then return end

    if core.is_protected(linked, player_name) then
        core.record_protection_violation(linked, player_name)
        core.chat_send_player(player_name, S("The jumpdrive area is protected."))
        return
    end

    local formspec = core.get_meta(linked):get_string("formspec")
    if formspec == "" then
        core.chat_send_player(player_name, S("The linked jumpdrive has no interface."))
        return
    end

    close_remote(player_name)
    core.forceload_block(linked, true)
    active_remotes[player_name] = linked

    core.show_formspec(player_name, "jumpdrive:remote_" .. core.pos_to_string(linked), formspec)
end

core.register_on_player_receive_fields(function(player, formname, fields)
    local prefix = "jumpdrive:remote_"
    if formname:sub(1, #prefix) ~= prefix then return end

    local player_name = player:get_player_name()
    local pos = core.string_to_pos(formname:sub(#prefix + 1))
    if not pos then return true end

    local expected = active_remotes[player_name]
    if expected and vector.equals(expected, pos) and is_remote_node(pos) then
        local node = sbz_api.get_or_load_node(pos)
        local def = core.registered_nodes[node.name]
        if def.on_receive_fields then
            -- button_exit buttons submit with quit=true, but they must still act
            def.on_receive_fields(pos, formname, fields, player)
        end
    elseif fields.quit then
        core.chat_send_player(player_name, S("Link is invalid, the jumpdrive has moved or been dug."))
    end

    if fields.quit then close_remote(player_name) end

    return true
end)

core.register_on_leaveplayer(function(player)
    close_remote(player:get_player_name())
end)

-- highlight the linked jumpdrive and anchor while sneaking
if has_vizlib then
    local highlight_delay = 1
    local timer = 0
    local waypoint_ids = {}

    core.register_globalstep(function(dtime)
        timer = timer + dtime
        if timer < highlight_delay then return end
        timer = 0

        for k, v in pairs(waypoint_ids) do
            sbz_api.remove_waypoint(v)
        end
        waypoint_ids = {}

        for _, player in ipairs(core.get_connected_players()) do
            if player:get_player_control().sneak and player:get_wielded_item():get_name() == "jumpdrive:remote" then
                local item_meta = player:get_wielded_item():get_meta()
                local linked = parse_pos(item_meta:get_string("linked"))
                if linked then
                    vizlib.draw_cube(linked, 1.0, {
                        player = player,
                        color = "#0000ff",
                        infinite = false,
                        time = highlight_delay + 0.1,
                    })

                    local anchor_offset = parse_pos(item_meta:get_string("anchor_offset"))
                    if anchor_offset then
                        waypoint_ids[#waypoint_ids + 1] = sbz_api.set_waypoint(vector.add(linked, anchor_offset), {
                            name = S("Jumpdrive anchor"),
                            dist = 0,
                            max_dist = 100,
                            precision = 0,
                            image = "visualiser_trail.png^[colorize:green:100^[verticalframe:3:0",
                        })
                    end
                end
            end
        end
    end)
end

-- a remote link is an absolute position; translate it when the linked machine jumps
jumpdrive.remote = {}

local function is_in_cube(pos, pos1, pos2)
    return pos.x >= pos1.x
        and pos.x <= pos2.x
        and pos.y >= pos1.y
        and pos.y <= pos2.y
        and pos.z >= pos1.z
        and pos.z <= pos2.z
end

local function update_stack_link(stack, source_pos1, source_pos2, delta)
    local item_meta = stack:get_meta()
    local linked = parse_pos(item_meta:get_string("linked"))
    if not linked or not is_in_cube(linked, source_pos1, source_pos2) then return false end

    local new_linked = vector.add(linked, delta)
    item_meta:set_string("linked", core.serialize(new_linked))
    item_meta:set_string("description", S("Jumpdrive Remote (Linked to ") .. core.pos_to_string(new_linked) .. ")")
    return true
end

local function update_inventory_links(inv, source_pos1, source_pos2, delta)
    for listname, _ in pairs(inv:get_lists()) do
        local size = inv:get_size(listname)
        for i = 1, size do
            local stack = inv:get_stack(listname, i)
            if stack:get_name() == "jumpdrive:remote" and update_stack_link(stack, source_pos1, source_pos2, delta) then
                inv:set_stack(listname, i, stack)
            end
        end
    end
end

jumpdrive.remote.update_linked = function(source_pos1, source_pos2, delta)
    for _, player in ipairs(core.get_connected_players()) do
        update_inventory_links(player:get_inventory(), source_pos1, source_pos2, delta)
    end

    -- remotes carried by the jump inside container inventories
    local nodes = core.find_nodes_with_meta(source_pos1, source_pos2)
    for _, pos in ipairs(nodes) do
        update_inventory_links(core.get_meta(pos):get_inventory(), source_pos1, source_pos2, delta)
    end
end

core.register_tool("jumpdrive:remote", {
    description = S("Jumpdrive Remote"),
    info_extra = {
        S(
            "Left click: set the linked jumpdrive target to the pointed node, or your position if no node is pointed at."
        ),
        S("Right click: open the linked jumpdrive interface."),
        S(
            "Sneak + left click: set a node within the jump radius as anchor, so it ends up at the selected position on jump."
        ),
        S("Sneak + left click the jumpdrive itself: reset the anchor to the jumpdrive."),
        S("Aux1 + left click: link the remote to a jumpdrive or fleet controller."),
        S("Hold and sneak to highlight the linked jumpdrive and anchor."),
    },
    inventory_image = "jumpdrive_remote.png",
    stack_max = 1,

    ---@param user core.PlayerRef
    on_use = function(itemstack, user, pointed_thing)
        local control = user:get_player_control()

        if control.aux1 then
            if pointed_thing.type ~= "node" then return itemstack end
            link_remote(itemstack, pointed_thing.under, user)
            return itemstack
        end

        if control.sneak then
            if pointed_thing.type ~= "node" then
                core.chat_send_player(user:get_player_name(), S("Point at a node to set the anchor."))
                return itemstack
            end
            set_anchor(itemstack:get_meta(), pointed_thing.under, user)
            return itemstack
        end

        local target_pos = pointed_thing.type == "node" and pointed_thing.under or vector.round(user:get_pos())
        set_target(itemstack:get_meta(), target_pos, user)
        return itemstack
    end,

    on_secondary_use = function(itemstack, user)
        open_remote_ui(itemstack:get_meta(), user:get_player_name())
        return itemstack
    end,

    on_place = function(itemstack, user, pointed_thing)
        return core.registered_tools["jumpdrive:remote"].on_secondary_use(itemstack, user, pointed_thing)
    end,
})
