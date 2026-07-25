-- *a lot of instructions* but the instructions that the sandbox can use won't take up much time
local S = core.get_translator("sbz_luacontroller_devices")

local MAX_INSTRUCTIONS = 128 * 128 * 200

local buffer_get, buffer_set, int_color_to_rgb, rgb_to_int_color = ...

local safe_math = table.copy(math)
safe_math.randomseed = nil

local limit = function()
    debug.sethook()
    error("Code used too many instructions.")
end

-- meant to be in double pcall just to be sure
local function simple_sandbox(f)
    return function(...)
        debug.sethook(limit, "", MAX_INSTRUCTIONS)
        local ok, r, g, b = pcall(f, ...)
        debug.sethook()
        if not ok then error(r, 0) end -- like in mesecons luacs
        return r, g, b
    end
end

local floor, min, max = math.floor, math.min, math.max

local function run_fake_shader(new_data, old_data, xsize, ysize, env, f)
    -- The chance this loop gets jit-compiled is like... zero?
    -- So it will be a little slow
    for y = 1, ysize do
        for x = 1, xsize do
            env.x = x
            env.y = y
            local px = buffer_get(old_data, x, y, xsize)
            local old_r, old_g, old_b = int_color_to_rgb(px)
            env.r = old_r
            env.g = old_g
            env.b = old_b

            local r, g, b = f()

            assert(
                not (type(r) ~= "number" or r ~= r or type(g) ~= "number" or g ~= g or type(b) ~= "number" or b ~= b),
                'return format must be in "r, g, b", where r, g, b are integers between 0 and 255'
            )

            r, g, b = floor(min(255, max(0, r))), floor(min(255, max(0, g))), floor(min(255, max(0, b)))

            buffer_set(new_data, x, y, xsize, rgb_to_int_color(r, g, b))
        end
    end
end

run_fake_shader = simple_sandbox(run_fake_shader)

local function apply_shader(buffer, shader, pos, from_pos)
    if shader:byte(1) == 27 then
        return sbz_luacs.send_luacomm_message(from_pos, {
            type = "shader_error",
            err = "No bytecode.",
        }, pos)
    end

    if #shader > 1000 then
        return sbz_luacs.send_luacomm_message(from_pos, {
            type = "shader_error",
            err = S("Shader is too large, it must be smaller than 1000 characters."),
        }, pos)
    end
    if
        shader:find('"', 1, true) --
        or shader:find("'", 1, true)
        or shader:find("[[", 1, true)
        or shader:find("%[=*%[")
    then
        return sbz_luacs.send_luacomm_message(from_pos, {
            type = "shader_error",
            err = S("Shader must not have strings"),
        }, pos)
    end

    local data, xsize, ysize = buffer.data, buffer.xsize, buffer.ysize

    local env = {
        math = table.copy(safe_math),
        get_pixel = function(x, y)
            local px = buffer_get(data, x, y, xsize)
            if px then
                return int_color_to_rgb(px)
            else
                return 0, 0, 0
            end
        end,

        -- variables that change
        r = 0,
        g = 0,
        b = 0,
    }

    local f, errmsg = loadstring(shader)
    if not f then
        return sbz_luacs.send_luacomm_message(from_pos, {
            type = "shader_error",
            err = errmsg,
        }, pos)
    end

    setfenv(f, env)
    if core.global_exists("jit") then jit.off(f, true) end -- if statement just in case we ever decide to support non-jit, unlikely

    local new_data = {}

    ---@diagnostic disable-next-line: redefined-local
    local _, errmsg = pcall(run_fake_shader, new_data, data, xsize, ysize, env, f)
    debug.sethook()
    if errmsg then
        return sbz_luacs.send_luacomm_message(from_pos, {
            type = "shader_error",
            err = errmsg,
        }, pos)
    end
    buffer.data = new_data
end

return apply_shader
