-- It has been decided (by me :3) that everything exposed to the luacontroller should prefer an absolute position
-- And also that everything SHOULD PREFER TO ERROR LOUDLY instead of just returning ok, errmsg

local S = core.get_translator("sbz_luacontroller")

local sandbox_config = {
    max_string_len = sbz_luacs.max_string_len,
    limit_function = slua.get_default_limit_function(sbz_luacs.time_limit, "timeout"),
}

-- do this every time a sandbox is started
-- its so that it wont unjustly time out because of some other sandbox
-- so like, its kinda-half-ish-maybe deterministic
function sbz_luacs.refresh_limit_function()
    sandbox_config.limit_function = slua.get_default_limit_function(sbz_luacs.time_limit, "timeout")
end

-- Previously there used to be make_safe functions that forced whatever object there was to be safe to serialize
-- I think it's better to error out instead of silently replacing things

function sbz_luacs.serialize_mem(mem, max)
    local size = sbz_luacs.object_size(mem, nil, true)

    if size == false then
        return false,
            S(
                "The mem table could not be serialized. You must not include any functions, threads, cdata or userdata in the mem table."
            )
    end

    if size > max then
        return false, string.format("You are trying to store too much data in the mem table (%s/%s bytes)", size, max)
    end

    local serialized_mem = core.serialize(mem)
    if #serialized_mem > max then
        -- string buffers when? (they don't solve the problem at all and would introduce more restrictions)
        return false,
            string.format(
                "You are trying to store too much data in the mem table (%s/%s bytes). Luanti's serialization may be inefficient, especially with binary data.",
                #serialized_mem,
                max
            )
    end

    return serialized_mem
end

local make_safer = function(f)
    return slua.make_safer(f, sandbox_config)
end

local function get_read_mem(sandbox)
    return make_safer(function()
        return core.deserialize(sandbox.meta:get_string("mem")) or {}
    end)
end

local function get_write_mem(sandbox)
    return make_safer(function(mem_data)
        local mem, errmsg = sbz_luacs.serialize_mem(mem_data, sbz_luacs.max_memsize)
        if errmsg then error(errmsg) end
        sandbox.meta:set_string("mem", mem)
        sandbox.meta:mark_as_private("mem")
        return true
    end)
end

function sbz_luacs.update_env_links(meta, env)
    env.links = sbz_luacs.get_luacontroller_links(meta)
end

local function validate_thing_to_be_shared(t)
    return sbz_luacs.object_size(t, nil, true) ~= false
end

---@param sandbox { pos: vector, meta: NodeMetaRef, shared_table: nil|table } # Incomplete
function sbz_luacs.get_env(sandbox)
    local env = {}
    slua.env.init_environment(env, sandbox_config)
    slua.env.basic_env(env, sandbox_config)
    slua.env.add_luanti_utils(env, sandbox_config)

    sbz_luacs.update_env_links(sandbox.meta, env)

    -- this is a workaround for a bug
    -- if I actually tried to find the root cause I would go insane
    local function get_event()
        local e
        repeat
            e = coroutine.yield({ type = "get_event" })
        until e
        return e
    end

    local function wait_for_event_type(event_type)
        while true do
            local e = get_event()
            if e.type == event_type then return e end
        end
    end

    for k, v in pairs({
        loadstring = make_safer(function(code)
            if #code > sbz_luacs.max_loadstring_code_length then error("Code is too long") end

            local generated_code, syntax_errors = slua.default_compile(code, "loaded")
            if not generated_code then return nil, syntax_errors end

            local f, err = loadstring(generated_code)
            if not f then return nil, err end

            f = setfenv(f, env)
            return f, nil
        end),

        yield = coroutine.yield,
        wait_for_event_type = wait_for_event_type,

        print = make_safer(function(msg)
            sbz_luacs.luac_print(sandbox.pos, sbz_luacs.loglevels.default, tostring(msg))
        end),
        print_clear = make_safer(function()
            sandbox.meta:set_string("terminal", "")
        end),

        -- no I am not intentionally making my code look like Java
        -- this is needed
        -- sandbox.pos can change and will change
        -- (btw it needs to be copied, it not being copied would be a vulnerability)
        get_pos = function()
            return vector.copy(sandbox.pos)
        end,

        wait = function(t)
            coroutine.yield({
                type = "wait",
                time = t,
            })
            local e = get_event()
            if e.type == "wait" then return end

            return wait_for_event_type("wait")
        end,

        get_event = get_event,
        luacomm_send = make_safer(function(pos, msg)
            if not sbz_luacs.is_vector(pos) then error("luacomm_send supplied with an invalid position") end
            local cost = sbz_luacs.object_size(msg, nil, true)

            if cost == false then
                error(
                    S(
                        "The message you are sending cannot be serialized. Your message cannot contain functions, userdata, cdata or threads."
                    )
                )
            end
            if cost > sbz_luacs.max_luacomm_message_length then
                error(
                    ("The message you are sending is too large (%s/%s bytes)"):format(
                        cost,
                        sbz_luacs.max_luacomm_message_length
                    )
                )
            end

            local range_allowed = sbz_luacs.range_check(sandbox.pos, pos)
            if not range_allowed then error("The position you are sending to is too far away or is protected.") end

            sbz_luacs.delay(0, sbz_luacs.delayable_functions.luacomm, pos, msg, sandbox.pos)
        end),

        luacomm_await_response = function(pos, timeout)
            local t0 = os.clock()
            local e
            while true do
                e = get_event()
                if e.type == "luacomm" and vector.equals(e.from_pos, pos) then return e end
                if timeout and (os.clock() - t0) > timeout then return nil end
            end
        end,

        read_mem = get_read_mem(sandbox),
        write_mem = get_write_mem(sandbox),

        share_table = make_safer(function(t, pos)
            if not sbz_luacs.is_vector(pos) then error("share_table supplied with an invalid position") end
            if not sbz_luacs.range_check(sandbox.pos, pos) then
                error("The position you are sending to is too far away or is protected.")
            end

            if type(t) ~= "table" then error("Only tables can be shared") end
            if validate_thing_to_be_shared(t) == false then
                error("Table that is going to be shared cannot contain functions.")
            end

            local node = core.get_node(pos)
            if not sbz_luacs.is_luacontroller(node.name) then
                error("The node at that position is not a luacontroller")
            end

            local meta = core.get_meta(pos)
            local ID = meta:get_string("ID")

            local other_sandbox = sbz_luacs.sandboxes[ID]
            if not other_sandbox then error("The node at that position isn't running") end
            if other_sandbox.dead then error("The node at that position isn't running") end

            setmetatable(t, {
                __newindex = function(t, k, v)
                    env.__slua.limit_function()

                    if not validate_thing_to_be_shared(k) then error("Invalid key put into shared table.") end
                    if not validate_thing_to_be_shared(v) then error("Invalid value put into shared table.") end

                    if type(k) == "table" then setmetatable(k, getmetatable(t)) end
                    if type(v) == "table" then setmetatable(v, getmetatable(t)) end

                    rawset(t, k, v)
                end,
            })
            other_sandbox.shared_table = t
            return t
        end),

        wait_for_shared_table = function()
            -- do nothing until there is a shared table
            repeat
                env.__slua.limit_function()
            until sandbox.shared_table
            return sandbox.shared_table
        end,
        -- sbz_sub_blocks reference data / helpers
        octants = table.copy({
            -- lookup tables
            SHAPE_STRINGS = sbz_sub_blocks.octants.SHAPE_STRINGS,
            SHAPE_INDEX_BY_NAME = sbz_sub_blocks.octants.SHAPE_INDEX_BY_NAME,
            OCTANT_MASKS_BY_SHAPE = sbz_sub_blocks.octants.OCTANT_MASKS_BY_SHAPE,
            SHAPE_DATA_BY_OCTANT_MASK = sbz_sub_blocks.octants.SHAPE_DATA_BY_OCTANT_MASK,
            BINARY_XYZ_OFFSETS_BY_CLUMP_IDS = sbz_sub_blocks.octants.BINARY_XYZ_OFFSETS_BY_CLUMP_IDS,
            CLUMP_IDS_BY_BINARY_XYZ_OFFSETS = sbz_sub_blocks.octants.CLUMP_IDS_BY_BINARY_XYZ_OFFSETS,
        }),
        easy_octants = table.copy({
            -- ease-of-use wrapper functions
            combine_shapes = easy_octants.combine_shapes,
            add_clump = easy_octants.add_clump,
            get_clump_id = easy_octants.get_clump_id,
            get_xyz = easy_octants.get_xyz,
            shape_from_clump_ids_present = easy_octants.shape_from_clump_ids_present,
            shape_from_clump_booleans = easy_octants.shape_from_clump_booleans,
        }),
    }) do
        env[k] = v
    end
    return env
end
