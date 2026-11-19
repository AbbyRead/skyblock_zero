-- similar in function to the craftdb (https://github.com/dennisjenkins75/digiline_craftdb/)
-- (months later to clarify: No code from that repository was used here)

-- allows you to look up recipes, uses and node definitions

local S = core.get_translator("sbz_luacontroller_devices")

local function _make_serializable(obj, seen)
    local type = type(obj)
    if type == "number" or type == "boolean" or type == "string" then
        return obj
    elseif type == "userdata" and obj.to_string then
        return obj:to_string()
    elseif type == "table" then
        if seen[obj] then return 0 end
        seen[obj] = true

        local copy = {}
        for key, value in pairs(obj) do
            local k = _make_serializable(key, seen)
            local v = _make_serializable(value, seen)

            if k ~= nil and v ~= nil then copy[k] = v end
        end
        return copy
    else
        return nil
    end
end

local function make_serializable(def)
    return _make_serializable(def, {})
end

core.register_node("sbz_luacontroller_devices:item_database", {
    description = S("Item Database"),
    info_extra = S("Lets luacontrollers look up item recipes, uses and definitions."),
    groups = { matter = 1, ui_luacs = 1 },
    tiles = {
        "luac_gpu_bottom.png",
        "luac_gpu_bottom.png",
        "luac_item_db_side.png",
    },
    _luacomm_receive = function(pos, cmd, from_pos)
        if type(cmd) ~= "table" then return end
        if type(cmd.type) ~= "string" then return end

        if cmd.type == "search" then
            local search = cmd.search
            local group = cmd.group

            if search and type(search) ~= "string" then return end
            if group and type(group) ~= "string" then return end

            local value_equal, value_above, value_below = cmd.value, cmd.value_above, cmd.value_below

            if value_equal and type(value_equal) ~= "number" then return end
            if value_above and type(value_above) ~= "number" then return end
            if value_below and type(value_below) ~= "number" then return end

            local ret_items = {}
            for name, _ in pairs(core.registered_items) do
                local should_include = true
                if search then should_include = should_include and (string.find(name, search, 1, true) ~= nil) end
                if group then
                    local value = core.get_item_group(name, group)
                    should_include = should_include
                        and (
                            group and (value_equal and value == value_equal)
                            or (value_above and value > value_above)
                            or (value_below and value < value_below)
                        )
                end
                should_include = should_include and core.get_item_group(name, "not_in_creative_inventory") == 0 -- this is just enough so that the luac can list out every item

                if should_include then table.insert(ret_items, name) end
            end

            sbz_luacs.send_luacomm_message(from_pos, ret_items, pos)
        elseif cmd.type == "get_def" then
            local item = cmd.item
            if type(item) ~= "string" then return end

            local def = table.copy(core.registered_nodes[item])
            def = make_serializable(def)

            sbz_luacs.send_luacomm_message(from_pos, def, pos)
        elseif cmd.type == "get_recipe" or cmd.type == "get_uses" then
            local item = cmd.item
            if type(item) ~= "string" then return end

            local key = cmd.type == "get_recipe" and "recipe" or "usage"

            -- Unknown items have no list; send {} (table.copy(nil) errors in the reply)
            local recipes = make_serializable(sbz_ui.crafts_for[key][item] or {})

            sbz_luacs.send_luacomm_message(from_pos, recipes, pos)
        end
    end,
})

do
    local St = "sbz_resources:stone"
    local LC = "sbz_resources:lua_chip"
    local MM = "sbz_resources:luanium_memory"
    core.register_craft({
        output = "sbz_luacontroller_devices:item_database",
        recipe = {
            { St, LC, St },
            { St, MM, St },
            { St, LC, St },
        },
    })
end
