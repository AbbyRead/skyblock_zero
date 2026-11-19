local modpath = core.get_modpath("sbz_power")

---@class sbz_power
sbz_power = {} -- todo: migrate the codebase over to sbz_power.*

---@param def NodeDef
---@return NodeDef
function sbz_api.add_tube_support(def)
    --[[
    def.input_inv = def.input_inv or "input"
    def.output_inv = def.output_inv or "output"
    --]]
    if (def.input_inv or def.output_inv) and not def.disallow_pipeworks then
        def.groups.tubedevice = 1
        def.groups.tubedevice_receiver = 1
        if def.input_inv or def.output_inv then
            def.input_inv = def.input_inv or def.output_inv
            def.output_inv = def.output_inv or def.input_inv
            def.tube = def.tube
                or {
                    insert_object = function(pos, node, stack, direction)
                        local meta = core.get_meta(pos)
                        local inv = meta:get_inventory()
                        return inv:add_item(def.input_inv, stack)
                    end,
                    can_insert = function(pos, node, stack, direction)
                        local meta = core.get_meta(pos)
                        local inv = meta:get_inventory()
                        stack = stack:peek_item(1)
                        return inv:room_for_item(def.input_inv, stack)
                    end,
                    input_inventory = def.output_inv,
                    connect_sides = { left = 1, right = 1, back = 1, front = 1, top = 1, bottom = 1 },
                }
        elseif def.output_inv then
            def.tube = def.tube
                or {
                    input_inventory = def.output_inv,
                    connect_sides = {},
                }
        end

        if def.tube then
            local old_after_place = def.after_place_node or function() end
            local old_after_dig = def.after_dig_node or function() end

            function def.after_place_node(...)
                local ret_val = { old_after_place(...) }
                pipeworks.after_place(...)
                return ret_val[1]
            end

            function def.after_dig_node(...)
                old_after_dig(...)
                pipeworks.after_dig(...)
            end
        end
    end
    return def --just in case
end

---Recursively merge `overwrites` into `original`. Tables taken from `overwrites` are
---deep-copied, so `original` never shares sub-tables with it.
---@generic T: table
---@param original T
---@param overwrites table
---@return T original
local function overwrite(original, overwrites)
    for k, v in pairs(overwrites) do
        if type(v) == "table" and type(original[k]) == "table" then
            overwrite(original[k], v)
        elseif type(v) == "table" then
            original[k] = table.copy(v)
        else
            original[k] = v
        end
    end
    return original
end

---Register a node that consumes power.
---@param name string
---@param def NodeDef
function sbz_api.register_machine(name, def)
    def.groups = def.groups or {}

    def.groups.sbz_machine = 1
    def.groups.pipe_conducts = def.groups.pipe_conducts or 1
    def.groups.pipe_connects = 1
    -- def.sounds = def.sounds or sbz_audio.machine()

    sbz_api.add_tube_support(def)
    if not def.control_action_raw then
        local power_needed = def.power_needed
        if power_needed then
            local old_action = def.action or function() end
            function def.action(pos, node, meta, supply, demand)
                if (demand + power_needed) > supply then
                    meta:set_string("infotext", "Not enough power, needs: " .. power_needed)
                    return power_needed
                else
                    local power_consumed = old_action(pos, node, meta, supply, demand)
                        or def.idle_consume
                        or power_needed
                    meta:set_string("infotext", ("Running (%s)"):format(sbz_api.format_power(power_consumed)))

                    return power_consumed
                end
            end
        end

        if def.action_interval then
            local old_action = def.action or function() end
            function def.action(pos, node, meta, supply, demand)
                local count = meta:get_int("count") + 1
                if count >= def.action_interval then
                    meta:set_int("power_consumed", old_action(pos, node, meta, supply, demand) or 0)
                    meta:set_int("count", 0)
                else
                    meta:set_int("count", count + 1)
                end
                return meta:get_int("power_consumed")
            end
        end
        if def.autostate then
            local old_action = def.action or function() end
            function def.action(pos, node, meta, supply, demand)
                local power_output, overwrite_decision = old_action(pos, node, meta, supply, demand)
                power_output = power_output or 0
                if overwrite_decision ~= nil then
                    if overwrite_decision == true then
                        sbz_api.turn_on(pos)
                    elseif overwrite_decision == false then
                        sbz_api.turn_off(pos)
                    end
                else
                    if power_output <= 0 then
                        sbz_api.turn_off(pos)
                    else
                        sbz_api.turn_on(pos)
                    end
                end
                return power_output
            end
        end
    end
    core.register_node(name, def)
end

---Register a node that generates power. `def.action` is replaced by a wrapper.
---@param name string
---@param def sbz_power.GeneratorDef
function sbz_api.register_generator(name, def)
    assert(def.groups, name .. ": generators need def.groups")
    def.groups.sbz_machine = 1
    def.groups.sbz_generator = 1
    def.groups.pipe_conducts = def.groups.pipe_conducts or 1
    def.groups.pipe_connects = 1
    -- def.sounds = sbz_audio.machine()

    if def.power_generated then
        def.action = function(pos, node, meta, ...)
            meta:set_string("infotext", "Running")
            return def.power_generated
        end
        def.disallow_pipeworks = true
    else -- not just a static solar panel but also something that like.. yeah
        local old_action = def.action or function() end
        def.action = function(pos, node, meta, ...)
            if meta:get_int("count") <= 0 then
                local power_generated, no_restart_count = old_action(pos, node, meta, ...)
                power_generated = power_generated or 0
                meta:set_int("power_generated", power_generated)
                if not no_restart_count then meta:set_int("count", def.action_interval or 0) end
                -- autostate :D
                if def.stateful and def.autostate then
                    if power_generated <= 0 then
                        sbz_api.turn_off(pos)
                    else
                        sbz_api.turn_on(pos)
                    end
                end
            else
                meta:set_int("count", meta:get_int("count") - 1)
            end
            return meta:get_int("power_generated")
        end
    end
    sbz_api.add_tube_support(def)

    core.register_node(name, def)
end

---Registers both states from copies; the caller's tables are not modified.
---@generic T: NodeDef
---@param name string
---@param def T
---@param on_def NodeDef
---@param off_def NodeDef?
---@param func fun(name: string, def: T)
local function register_stateful_internal(name, def, on_def, off_def, func)
    local name_off = name .. "_off"
    local name_on = name .. "_on"

    local function shared()
        local copy = table.copy(def)
        copy.stateful = true
        return copy
    end

    local on = table.copy(on_def)
    on.groups = on.groups or {}
    on.groups.not_in_creative_inventory = on.groups.not_in_creative_inventory or 1
    on.drop = on.drop or name_off
    func(name_on, overwrite(shared(), on))
    func(name_off, overwrite(shared(), off_def or {}))

    core.register_alias(name, name_off)
end

---Register `name_on` and `name_off` machines plus an alias `name` -> `name_off`.
---@param name string
---@param def NodeDef Shared by both states.
---@param on_def NodeDef Overrides for the on state.
---@param off_def NodeDef? Overrides for the off state.
function sbz_api.register_stateful_machine(name, def, on_def, off_def)
    register_stateful_internal(name, def, on_def, off_def, sbz_api.register_machine)
end

---Like `register_stateful_machine` for generators. `def.groups` is required.
---@param name string
---@param def sbz_power.GeneratorDef
---@param on_def NodeDef
---@param off_def NodeDef?
function sbz_api.register_stateful_generator(name, def, on_def, off_def)
    register_stateful_internal(name, def, on_def, off_def, sbz_api.register_generator)
end

---Like `register_stateful_machine` for plain nodes.
---@param name string
---@param def NodeDef
---@param on_def NodeDef
---@param off_def NodeDef?
function sbz_api.register_stateful(name, def, on_def, off_def)
    register_stateful_internal(name, def, on_def, off_def, core.register_node)
end

local ndef = core.registered_nodes
-- easier manipulating of stateful machines

---@param nodename string
---@return boolean
local function is_stateful(nodename)
    return string.sub(nodename, -3) == "_on" or string.sub(nodename, -4) == "_off"
end

---Swap a stateful node to its `_off` variant and run `on_turn_off`.
---@param pos vector
function sbz_api.turn_off(pos)
    local node = core.get_node(pos)
    local nodename = node.name
    if not is_stateful(nodename) then return end
    if string.sub(nodename, -3) == "_on" and core.get_item_group(nodename, "state_change_no_swap") ~= 1 then
        node.name = string.sub(nodename, 1, -4) .. "_off"
        core.swap_node(pos, node)
    end
    local ndef_nodename = ndef[nodename]
    if ndef_nodename and ndef_nodename.on_turn_off then ndef_nodename.on_turn_off(pos) end
end

---Swap a stateful node to its `_on` variant and run `on_turn_on`.
---@param pos vector
function sbz_api.turn_on(pos)
    local node = core.get_node(pos)
    local nodename = node.name
    if not is_stateful(nodename) then return end
    if string.sub(nodename, -4) == "_off" and core.get_item_group(nodename, "state_change_no_swap") ~= 1 then
        node.name = string.sub(nodename, 1, -5) .. "_on"
        core.swap_node(pos, node)
    end
    local ndef_nodename = ndef[nodename]
    if ndef_nodename and ndef_nodename.on_turn_on then ndef_nodename.on_turn_on(pos) end
end

---Turn off and keep off (`force_off`) until `force_turn_on`.
---@param pos vector
---@param meta NodeMetaRef
function sbz_api.force_turn_off(pos, meta)
    sbz_api.turn_off(pos)
    meta:set_int("force_off", 1)
    if sbz_api.battery_force_changed then sbz_api.battery_force_changed(pos, true) end
end

---@param pos vector
---@param meta NodeMetaRef
function sbz_api.force_turn_on(pos, meta)
    --    if string.find(sbz_api.get_or_load_node(pos).name, "connector") ~= nil then -- I know, bad fix, I should create a group and all that, but it works so shush
    sbz_api.turn_on(pos)
    --    end
    meta:set_int("force_off", 0)
    if sbz_api.battery_force_changed then sbz_api.battery_force_changed(pos, false) end
end

---@param pos vector
---@return boolean
function sbz_api.is_machine(pos)
    return core.get_item_group(core.get_node(pos).name, "sbz_machine") == 1
end

---False when forced off.
---@param pos vector
---@return boolean
function sbz_api.is_on(pos)
    local nodename = sbz_api.get_or_load_node(pos).name
    local meta = core.get_meta(pos)
    if meta:get_int("force_off") == 1 then return false end
    return string.sub(nodename, -3) == "_on"
end

---@param name string Node name.
---@param meta NodeMetaRef
---@return boolean
function sbz_api.is_on_by_name_and_meta(name, meta)
    if meta:get_int("force_off") == 1 then return false end
    return string.sub(name, -3) == "_on"
end

--dofile(modpath .. "/vm.lua") -- moved to sbz_base
dofile(modpath .. "/switching_station.lua")
dofile(modpath .. "/ui.lua")
dofile(modpath .. "/fluid_transport.lua")
dofile(modpath .. "/power_pipes.lua")
dofile(modpath .. "/extractor.lua")
dofile(modpath .. "/generator.lua")
dofile(modpath .. "/connectors.lua")
dofile(modpath .. "/infinite_storinator.lua")
dofile(modpath .. "/misc.lua")
dofile(modpath .. "/emittrium_reactor.lua")
dofile(modpath .. "/luanium_fuser.lua")
dofile(modpath .. "/lights.lua")
dofile(modpath .. "/batteries.lua")
dofile(modpath .. "/phlogiston_fuser.lua")
dofile(modpath .. "/turret.lua")
dofile(modpath .. "/starlight_catcher.lua")
dofile(modpath .. "/testnodes.lua")
dofile(modpath .. "/manual_crafter.lua")

dofile(modpath .. "/antimatter_generator.lua")

local sensors = modpath .. "/sensors"
dofile(sensors .. "/sensor_linker.lua")
dofile(sensors .. "/gates.lua")
dofile(sensors .. "/sensors_player_facing.lua") -- depends on gates.lua for its sbz_api.* funcs
dofile(sensors .. "/node_sensors.lua")
dofile(sensors .. "/delayer.lua")
dofile(sensors .. "/item_sensor.lua")
