---@class slua.env
slua.env = {}

-- Config fields: see slua.env_config in lua_ls/env.d.lua

local function immutable(table)
    return setmetatable({}, {
        __index = table,
        __newindex = function()
            error("This table is read only!")
        end,
        __metatable = false,
    })
end

---@param env_config slua.env_config
local function make_slua_table(env_config)
    -- Don't put any information that may be useful to the user, because "__slua" is a forbidden identifier (so there can be no `local __slua`)
    -- the "__slua" name is also standardized, because it doesn't matter what the name is as long as the user can't accidentally stumble onto it
    return immutable({
        concat = function(str1, str2)
            str1, str2 = tostring(str1), tostring(str2) -- does this perfectly simulate the type stuff? no. but its a-ok, after all nobody will notice that `"a" .. true works`
            assert(
                (#str1 + #str2) <= env_config.max_string_len,

                string.format(
                    "Concat operation violates string limit. (The limit is %s characters)",
                    env_config.max_string_len
                )
            )
            return str1 .. str2
        end,
        limit_function = env_config.limit_function,
    })
end

---@param env_config slua.env_config
---@param env table?
---@return table
function slua.env.init_environment(env, env_config)
    env = env or {}
    setmetatable(env, {
        __index = {
            __slua = make_slua_table(env_config),
        },
        __newindex = function(t, k, v)
            if k == "__slua" then error("Field " .. k .. " is read only!") end
            rawset(t, k, v)
        end,
    })

    return env
end

local function wrap_with_limiting_function(f, limit_f)
    return function(...)
        limit_f()
        local ret_vals = { f(...) }
        limit_f()
        return unpack(ret_vals)
    end
end

--------------
-- they call this functions behaving in nonstandard ways

local function safe_find(s, pattern, init, plain)
    if plain == false then error("string.find call must be plain.") end
    return string.find(s, pattern, init, true)
end

local function string_limit_error(max_len)
    error(
        string.format(
            "The result of this function will violate the string limit. (The limit is %s characters)",
            max_len
        )
    )
end

local function safe_format(max_string_len)
    return function(s, ...)
        local args = { ... }
        local total_size = 0
        for _, arg in ipairs(args) do
            if type(arg) == "string" then total_size = total_size + #arg end
        end
        if total_size > max_string_len then string_limit_error(max_string_len) end
        return string.format(s, ...)
    end
end

local function safe_rep(max_string_len)
    return function(s, n)
        local size = #s * n
        if size > max_string_len then string_limit_error(max_string_len) end
        return string.rep(s, n)
    end
end

local function safe_table_concat(max_string_len)
    return function(t, sep, i, j)
        i = i or 1
        j = j or #t
        if i > j then return "" end

        local len = 0

        for _, str in ipairs(t) do
            if type(str) == "string" then len = len + #str end
        end

        if len > max_string_len then string_limit_error(max_string_len) end
        return table.concat(t, sep, i, j)
    end
end

local function safe_getinfo()
    return function(f, what)
        -- so umm... obviously: It shouldn't be able to get the function
        -- the rest is okay
        -- I think
        local info = debug.getinfo(f, what)
        info.func = nil
        return info
    end
end
-- Fixes a niche security bug with pcall, where it could get string functions that it isn't supposed to get
local function retain_string_sandbox(f)
    return function(...)
        local sandboxed_string = getmetatable("").__index
        local ret_vals = { f(...) }
        getmetatable("").__index = sandboxed_string

        return unpack(ret_vals)
    end
end

---@param env table?
---@param config slua.env_config
---@return table
function slua.env.basic_env(env, config)
    env = env or {}
    for k, v in pairs({
        _G = env,

        assert = assert,
        error = error,

        ipairs = ipairs,
        next = next,
        pairs = pairs,

        pcall = wrap_with_limiting_function(retain_string_sandbox(pcall), config.limit_function),
        xpcall = wrap_with_limiting_function(function(...)
            -- Restore the string sandbox on error, as in pcall; see docs/string_metatable_restore.md
            local sandboxed_string = getmetatable("").__index

            local args = { ... }
            local to_call = table.remove(args, 1)
            local handler = table.remove(args, 1)

            local new_handler = function(...)
                getmetatable("").__index = sandboxed_string
                handler(...)
            end

            local ret_values = { xpcall(to_call, new_handler, args) }

            getmetatable("").__index = sandboxed_string

            return unpack(ret_values)
        end, config.limit_function),

        select = select,
        tonumber = tonumber,
        tostring = tostring,
        type = type,
        unpack = unpack,

        string = {
            -- pattern matching functions can freeze the server, they are not included here

            byte = string.byte,
            char = string.char,
            find = wrap_with_limiting_function(safe_find, config.limit_function),
            format = wrap_with_limiting_function(safe_format(config.max_string_len), config.limit_function),
            len = string.len,
            lower = string.lower,
            rep = wrap_with_limiting_function(safe_rep(config.max_string_len), config.limit_function),
            reverse = string.reverse,
            sub = string.sub,
            upper = string.upper,
        },

        table = {
            concat = wrap_with_limiting_function(safe_table_concat(config.max_string_len), config.limit_function),
            insert = table.insert,
            maxn = table.maxn,
            remove = table.remove,
            sort = wrap_with_limiting_function(table.sort, config.limit_function),
        },
        math = {
            abs = math.abs,
            acos = math.acos,
            asin = math.asin,
            atan = math.atan,
            atan2 = math.atan2,
            ceil = math.ceil,
            cos = math.cos,
            cosh = math.cosh,
            deg = math.deg,
            exp = math.exp,
            floor = math.floor,
            fmod = math.fmod,
            frexp = math.frexp,
            huge = math.huge,
            ldexp = math.ldexp,
            log = math.log,
            log10 = math.log10,
            max = math.max,
            min = math.min,
            modf = math.modf,
            pi = math.pi,
            pow = math.pow,
            rad = math.rad,
            random = math.random,
            sin = math.sin,
            sinh = math.sinh,
            sqrt = math.sqrt,
            tan = math.tan,
            tanh = math.tanh,
        },
        os = {
            clock = os.clock,
            difftime = os.difftime,
            time = os.time,
        },
        debug = {
            getinfo = wrap_with_limiting_function(safe_getinfo(), config.limit_function),
            traceback = wrap_with_limiting_function(debug.traceback, config.limit_function),
        },
        bit = {
            tobit = bit.tobit,
            tohex = bit.tohex,
            bnot = bit.bnot,
            band = bit.band,
            bor = bit.bor,
            bxor = bit.bxor,
            lshift = bit.lshift,
            rshift = bit.rshift,
            arshift = bit.arshift,
            rol = bit.rol,
            ror = bit.ror,
            bswap = bit.bswap,
        },
    }) do
        env[k] = v
    end
    return env
end

local function safe_split(str, seperator, include_empty, max_splits, sep_is_pattern)
    if sep_is_pattern == true then
        error(
            "In string.split, the last argument (sep_is_pattern) must be false or nil due to sandboxing resource restrictions."
        )
    end
    return string.split(str, seperator, include_empty, max_splits, false)
end

-- you probably want this
---@param env table?
---@param config slua.env_config
---@return table
function slua.env.add_luanti_utils(env, config)
    local wwlf = wrap_with_limiting_function
    local limit_f = config.limit_function

    env = env or {}
    for k, v in pairs({
        dump = wwlf(dump, limit_f),
        dump2 = wwlf(dump2, limit_f),
        math = {
            hypot = wwlf(math.hypot, limit_f),
            sign = math.sign,
            factorial = wwlf(math.factorial, limit_f),
            round = math.round,
        },

        string = {
            split = wwlf(safe_split, limit_f),
            trim = wwlf(string.trim, limit_f),
        },

        table = {
            copy = wwlf(table.copy, limit_f),
            indexof = wwlf(table.indexof, limit_f),
            insert_all = wwlf(table.insert_all, limit_f),
            key_value_swap = wwlf(table.key_value_swap, limit_f),
        },

        vector = {
            new = vector.new,
            zero = vector.zero,
            random_direction = vector.random_direction,
            copy = vector.copy,
            from_string = vector.from_string,
            to_string = vector.to_string,
            direction = vector.direction,
            distance = vector.distance,
            length = vector.length,
            normalize = vector.normalize,
            floor = vector.floor,
            ceil = vector.ceil,
            sign = vector.sign,
            abs = vector.abs,
            apply = vector.apply,
            combine = vector.combine,
            equals = vector.equals,
            sort = vector.sort,
            angle = vector.angle,
            dot = vector.dot,
            cross = vector.cross,
            offset = vector.offset,
            check = vector.check,
            in_area = vector.in_area,
            random_in_area = vector.random_in_area,

            add = vector.add,
            subtract = vector.subtract,
            multiply = vector.multiply,
            divide = vector.divide,

            rotate = vector.rotate,
            rotate_around_axis = vector.rotate_around_axis,
            dir_to_rotation = vector.dir_to_rotation,
        },
    }) do
        if type(env[k]) == "table" and type(v) == "table" then
            for k2, v2 in pairs(v) do
                env[k][k2] = v2
            end
        else
            env[k] = v
        end
    end
    return env
end
