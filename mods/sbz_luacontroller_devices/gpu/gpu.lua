-- Heavily inspired by the code in the digistuff gpu

-- It heavily relies on integer colors, they are in the form 0xRRGGBB (where R/G/B are hex digits, yes you can write a lua number like this)
-- Does not support or work with transparency

-- I hear you asking, "So, how am i going to read a 1000 line file?"
-- Well, there are sections starting with `-- ===`, that should help you, you should have a keyboard shortcut memorized to your editor's search function
-- If you can break this up in a useful way that would be nice (and i don't mean every single little thing in its own file, you can only do that for april fools)

local S = core.get_translator("sbz_luacontroller_devices")

local all_gpu_buffers = {}
local max_buffers = 8
local max_buffer_size = 128
local max_ms_use = 60

local h = core.hash_node_position
local min, max, abs = math.min, math.max, math.abs

---@class gpu_buffer
---@field xsize integer
---@field ysize integer
---@field data integer[]

-- === Buffer data manipulation utilities ===

-- my hope is that luaJIT inlines this and there will be no cost to it being a function
-- I will pretend like this happens because if it doesn't i will go insane coding this
local function buffer_get(data, x, y, xsize)
    return data[(y - 1) * xsize + x]
end

local function buffer_set(data, x, y, xsize, value)
    data[(y - 1) * xsize + x] = value
end

-- *don't use unless you need it* (and it makes code shorter because you were going to do this anyway)
-- checks if x y is inside xsize and ysize and more than 0
local function buffer_set_safe(data, x, y, xsize, ysize, value)
    if x >= 1 and x <= xsize and y >= 1 and y <= ysize then data[(y - 1) * xsize + x] = value end
end

-- One unique number for x, y in a buffer
-- It is like core.hash_node_position for buffer positions
-- but it would be wrong to call this a hash
local function buffer_unique(x, y, xsize)
    return y * xsize + x
end

-- === Annoying color stuff ===

local band, rshift, lshift = bit.band, bit.rshift, bit.lshift
local function int_color_to_rgb(c)
    return band(rshift(c, 16), 0xff), band(rshift(c, 8), 0xff), band(c, 0xff)
end

local function rgb_to_int_color(r, g, b)
    return lshift(r, 16) + lshift(g, 8) + b
end

local function colorspec_to_int_color(spec)
    local bytes = core.colorspec_to_bytes(spec)
    if not bytes then return 0x0 end

    local r, g, b = bytes:byte(1, 3)
    return rgb_to_int_color(r, g, b)
end

-- === Things that were deemed to be too much for this file ===

local mp = core.get_modpath("sbz_luacontroller_devices")
local blend = assert(loadfile(mp .. "/gpu/blending.lua"))() ---@type function i like defining types like this
local font = assert(loadfile(mp .. "/gpu/font.lua"))() ---@type table
local shader = assert(loadfile(mp .. "/gpu/shader.lua"))(buffer_get, buffer_set, int_color_to_rgb, rgb_to_int_color) ---@type function
local apply_matrix_transform, apply_convolution_matrix = ---@type function, function
    assert(loadfile(mp .. "/gpu/matrix_stuff.lua"))(
        buffer_get,
        buffer_set,
        int_color_to_rgb,
        rgb_to_int_color,
        max_buffer_size
    )

-- === floodfill related ===

local function flood_fill_is_similar(ar, ag, ab, br, bg, bb, tolerance)
    return (abs(ar - br) <= tolerance) and (abs(ag - bg) <= tolerance) and (abs(ab - bb) <= tolerance)
end

-- Its weird like this because of the needless pursuit for optimization sorry
local floodfill_rules = {
    -- 1st rule
    1,
    0,
    -- 2nd rule
    -1,
    0,
    -- 3rd rule
    0,
    1,
    -- 4th rule
    0,
    -1,
}

local floodfill_stack = {}

-- === type annoyances ===
local function validate_area(buffer, x1, y1, x2, y2, dont_switch_x1_y1)
    if
        not (buffer and buffer.xsize and buffer.ysize)
        or type(x1) ~= "number"
        or type(x2) ~= "number"
        or type(y1) ~= "number"
        or type(y2) ~= "number"
    then
        return
    end

    x1 = math.max(1, math.min(buffer.xsize, math.floor(x1)))
    x2 = math.max(1, math.min(buffer.xsize, math.floor(x2)))
    y1 = math.max(1, math.min(buffer.ysize, math.floor(y1)))
    y2 = math.max(1, math.min(buffer.ysize, math.floor(y2)))
    if not dont_switch_x1_y1 then
        if x1 > x2 then
            x1, x2 = x2, x1
        end
        if y1 > y2 then
            y1, y2 = y2, y1
        end
    end
    return x1, y1, x2, y2
end

-- this is a really silly thing to avoid duplicating lines of code
local function generate_valid_matrix_function(sizes)
    return function(mat)
        if type(mat) ~= "table" then return false end

        local chosen_size = #mat
        if not sizes[chosen_size] then return false end

        for _, row in ipairs(mat) do
            if type(row) ~= "table" then return false end
            if #row ~= chosen_size then return false end
            for _, num in ipairs(row) do
                if type(num) ~= "number" then return false end
                if num ~= num then return false end
            end
        end
        return true
    end
end

local valid_transform_matrix = generate_valid_matrix_function({ [2] = true, [3] = true })
local valid_convolution_matrix = generate_valid_matrix_function({ [3] = true, [5] = true })

local function type_int(x)
    if type(x) ~= "number" then return false end
    if math.floor(x) ~= x then return false end
    return true
end

local function type_table(x)
    return type(x) == "table"
end

local function type_index(x)
    if type(x) ~= "number" then return false end
    if not (x == x) then return end
    if x > max_buffers or x < 1 then return false end
    return true
end

local function type_positive_int(x)
    if type(x) ~= "number" then return false end
    if math.floor(x) ~= x then return false end
    if x < 0 then return false end
    return true
end

local function type_any()
    return true
end

local function type_boolean(x)
    return type(x) == "boolean"
end

local function type_number(x)
    return type(x) == "number" and x == x
end

local function type_string(x)
    return type(x) == "string"
end

-- === THE FUN PART (good luck :3) ===

local commands = {
    ["create_buffer"] = {
        type_checks = {
            index = type_index,
            xsize = type_positive_int,
            ysize = type_positive_int,
            fill = type_any,
        },
        f = function(buffers, command)
            command.xsize = max(1, min(command.xsize, max_buffer_size))
            command.ysize = max(1, min(command.ysize, max_buffer_size))
            command.fill = colorspec_to_int_color(command.fill)

            buffers[command.index] = {
                xsize = command.xsize,
                ysize = command.ysize,
                data = {},
            }

            local buffer = buffers[command.index].data
            for i = 1, command.xsize * command.ysize do
                buffer[i] = command.fill
            end
        end,
    },
    ["draw_rect"] = {
        type_checks = {
            index = type_index,
            x1 = type_int,
            y1 = type_int,

            x2 = type_int,
            y2 = type_int,

            fill = type_any,
            edge = type_any,
        },
        f = function(buffers, command)
            local buffer = buffers[command.index]
            if buffer == nil then return end

            local x1, y1, x2, y2 = validate_area(buffer, command.x1, command.y1, command.x2, command.y2)
            if x1 == nil then return end

            local should_fill = command.fill ~= nil

            command.edge = command.edge or command.fill
            local edge = colorspec_to_int_color(command.edge)
            local fill = colorspec_to_int_color(command.fill)

            local data = buffer.data
            local xsize = buffer.xsize

            if should_fill then
                for y = y1, y2 do
                    for x = x1, x2 do
                        buffer_set(data, x, y, xsize, fill)
                    end
                end
            end

            if fill ~= edge then
                for x = x1, x2 do
                    buffer_set(data, x, y1, xsize, edge)
                    buffer_set(data, x, y2, xsize, edge)
                end
                for y = y1, y2 do
                    buffer_set(data, x1, y, xsize, edge)
                    buffer_set(data, x2, y, xsize, edge)
                end
            end
        end,
    },
    ["draw_point"] = {
        type_checks = {
            index = type_index,
            x = type_int,
            y = type_int,
            color = type_any,
        },
        f = function(buffers, command)
            local buffer = buffers[command.index]
            if buffer == nil then return end

            local x, y = validate_area(buffer, command.x, command.y, command.x, command.y)
            if x == nil then return end

            buffer_set(buffer.data, x, y, buffer.xsize, colorspec_to_int_color(command.color))
        end,
    },
    ["draw_circle"] = {
        type_checks = {
            index = type_index,
            radius = type_number,
            x = type_int,
            y = type_int,
            hollow = type_boolean,
            color = type_any,
        },
        f = function(buffers, command)
            local buffer = buffers[command.index]
            if buffer == nil then return end

            local color = colorspec_to_int_color(command.color)
            local r = math.min(math.abs(command.radius), max_buffer_size * 3)

            local x, y = command.x, command.y -- can be outside the buffer even

            -- the names xi and yi mean like when you do `for i=1,...`
            -- i am lazy with the naming

            local data = buffer.data
            local r_squared = r ^ 2
            if command.hollow == false then
                for yi = -r, r do
                    for xi = -r, r do
                        if (yi ^ 2 + xi ^ 2) <= r_squared then
                            local final_x, final_y = x + xi, y + yi
                            buffer_set_safe(data, final_x, final_y, buffer.xsize, buffer.ysize, color)
                        end
                    end
                end
            else
                -- https://en.wikipedia.org/wiki/Midpoint_circle_algorithm
                -- thanks wikipedia
                local t1 = r / 16
                local xi = r
                local yi = 0

                local t2 = 0

                repeat
                    buffer_set_safe(data, x + xi, y + yi, buffer.xsize, buffer.ysize, color)
                    buffer_set_safe(data, x + xi, y - yi, buffer.xsize, buffer.ysize, color)
                    buffer_set_safe(data, x - xi, y + yi, buffer.xsize, buffer.ysize, color)
                    buffer_set_safe(data, x - xi, y - yi, buffer.xsize, buffer.ysize, color)

                    buffer_set_safe(data, x + yi, y + xi, buffer.xsize, buffer.ysize, color)
                    buffer_set_safe(data, x + yi, y - xi, buffer.xsize, buffer.ysize, color)
                    buffer_set_safe(data, x - yi, y + xi, buffer.xsize, buffer.ysize, color)
                    buffer_set_safe(data, x - yi, y - xi, buffer.xsize, buffer.ysize, color)

                    yi = yi + 1

                    t1 = t1 + yi
                    t2 = t1 - xi

                    if t2 >= 0 then
                        t1 = t2
                        xi = xi - 1
                    end
                until xi < yi
            end
        end,
    },
    ["fill"] = {
        type_checks = {
            index = type_index,
            tolerance = type_number,
            x = type_int,
            y = type_int,
            color = type_any,
        },
        f = function(buffers, command)
            local buffer = buffers[command.index]
            if buffer == nil then return end

            local start_x, start_y = command.x, command.y
            if not validate_area(buffer, start_x, start_y, start_x, start_y) then return end

            local tolerance = command.tolerance
            local color = colorspec_to_int_color(command.color)

            local data = buffer.data
            local xsize, ysize = buffer.xsize, buffer.ysize

            local target_color = buffer_get(data, start_x, start_y, xsize)
            if target_color == nil then return end

            local target_r, target_g, target_b = int_color_to_rgb(target_color)

            local sp = 0 -- stack pointer? idk how to name this

            sp = sp + 1
            floodfill_stack[sp] = start_x
            sp = sp + 1
            floodfill_stack[sp] = start_y

            local seen = {}

            -- I think this is alright-optimized, maybe too optimized
            while sp ~= 0 do
                local y = floodfill_stack[sp]
                sp = sp - 1
                local x = floodfill_stack[sp]
                sp = sp - 1

                local r, g, b = int_color_to_rgb(buffer_get(data, x, y, xsize))

                if flood_fill_is_similar(target_r, target_g, target_b, r, g, b, tolerance) then
                    buffer_set(data, x, y, xsize, color)

                    for i = 0, 3 do
                        local rule_x, rule_y = floodfill_rules[(i * 2) + 1], floodfill_rules[(i * 2) + 2]
                        local new_x, new_y = x + rule_x, y + rule_y
                        if
                            (new_x <= xsize)
                            and (new_y <= ysize)
                            and (new_y >= 1)
                            and (new_x >= 1)
                            and not seen[buffer_unique(new_x, new_y, xsize)]
                        then
                            sp = sp + 1
                            floodfill_stack[sp] = new_x
                            sp = sp + 1
                            floodfill_stack[sp] = new_y
                            seen[buffer_unique(new_x, new_y, xsize)] = true
                        end
                    end
                end
            end
        end,
    },
    ["export"] = {
        type_checks = {
            index = type_index,
            x1 = type_int,
            y1 = type_int,

            x2 = type_int,
            y2 = type_int,

            pos = type_any,

            -- default is nested
            export_type = function(x)
                return x == nil or x == "png" or x == "raw" or x == "nested"
            end,
        },
        f = function(buffers, command, gpu_pos)
            local buffer = buffers[command.index]
            if buffer == nil then return end

            local x1, y1, x2, y2 = validate_area(buffer, command.x1, command.y1, command.x2, command.y2)
            if x1 == nil then return end

            if not sbz_luacs.is_vector(command.pos) then return end

            if command.export_type == "png" then
                local data = buffer.data
                local png_data = {}
                for i = 1, (buffer.xsize * buffer.ysize) do
                    png_data[#png_data + 1] = core.colorspec_to_bytes(data[i] + 0xFF000000) -- im not gonna explain this one xD
                end

                local png = core.encode_png(buffer.xsize, buffer.ysize, table.concat(png_data), 1)
                sbz_luacs.send_luacomm_message(command.pos, core.encode_base64(png), gpu_pos)
            elseif command.export_type == "raw" then
                sbz_luacs.send_luacomm_message(command.pos, buffer, gpu_pos)
            else
                local result = {}
                local xsize = buffer.xsize
                for y = y1, y2 do
                    result[(y - y1) + 1] = {}
                    for x = x1, x2 do
                        result[(y - y1) + 1][(x - x1) + 1] = buffer_get(buffer.data, x, y, xsize)
                    end
                end
                sbz_luacs.send_luacomm_message(command.pos, result, gpu_pos)
            end
        end,
    },
    ["load"] = {
        type_checks = {
            index = type_index,
            data = type_table,
            xsize = type_int,
            ysize = type_int,
        },
        f = function(buffers, command)
            local xsize = max(1, min(math.abs(command.xsize), max_buffer_size))
            local ysize = max(1, min(math.abs(command.ysize), max_buffer_size))

            buffers[command.index] = {
                ysize = ysize,
                xsize = xsize,
                data = {},
            }

            local data = buffers[command.index].data
            local supplied_data = command.data
            for i = 1, ysize * ysize do
                if type(supplied_data[i]) ~= "number" then supplied_data[i] = 0 end
                data[i] = supplied_data[i]
            end
        end,
    },
    ["draw_line"] = {
        type_checks = {
            index = type_index,
            x1 = type_int,
            y1 = type_int,

            x2 = type_int,
            y2 = type_int,

            -- antialias = type_boolean, -- dropped this for simpler code
            color = type_any,
        },
        f = function(buffers, command)
            local buffer = buffers[command.index]
            if buffer == nil then return end

            local x1, y1, x2, y2 = validate_area(buffer, command.x1, command.y1, command.x2, command.y2, true)
            if x1 == nil then return end

            local color = colorspec_to_int_color(command.color)
            local dx = math.abs(x2 - x1)
            local sx = x1 < x2 and 1 or -1
            local dy = -math.abs(y2 - y1)
            local sy = y1 < y2 and 1 or -1
            local error = dx + dy

            -- https://en.wikipedia.org/wiki/Bresenham%27s_line_algorithm
            while true do
                buffer_set(buffer.data, x1, y1, buffer.xsize, color)
                local e2 = 2 * error
                if e2 >= dy then
                    if x1 == x2 then break end
                    error = error + dy
                    x1 = x1 + sx
                end
                if e2 <= dx then
                    if y1 == y2 then break end
                    error = error + dx
                    y1 = y1 + sy
                end
            end
        end,
    },
    ["copy"] = {
        type_checks = {
            src = type_index,
            dst = type_index,

            xsize = type_int,
            ysize = type_int,

            dstx = type_int,
            dsty = type_int,

            srcx = type_int,
            srcy = type_int,

            transparent_color = type_any,
            blend_mode = type_any,
        },
        f = function(buffers, command)
            local transparent_color = colorspec_to_int_color(command.transparent_color)
            local blend_mode = command.blend_mode or "normal"
            if type(blend_mode) ~= "string" then return end

            local src_buf = buffers[command.src]
            local dst_buf = buffers[command.dst]
            if src_buf == nil or dst_buf == nil then return end

            local sx, sy, _, _ = validate_area(
                src_buf,
                command.srcx,
                command.srcy,
                command.srcx + command.xsize,
                command.srcy + command.ysize
            )

            local dx, dy, _, _ = validate_area(
                dst_buf,
                command.dstx,
                command.dsty,
                command.dstx + command.xsize,
                command.dsty + command.ysize
            )

            if (sx == nil) or (dx == nil) then return end
            local spx, dpx

            local src_data = src_buf.data
            local dst_data = dst_buf.data
            for y = 0, command.ysize - 1 do
                for x = 0, command.xsize - 1 do
                    spx = buffer_get(src_data, sx + x, sy + y, src_buf.xsize)
                    dpx = buffer_get(dst_data, dx + x, dy + y, dst_buf.xsize)

                    if spx ~= nil and dpx ~= nil then
                        local sr, sg, sb = int_color_to_rgb(spx)
                        local dr, dg, db = int_color_to_rgb(dpx)
                        buffer_set(
                            dst_data,
                            dx + x,
                            dy + y,
                            dst_buf.xsize,
                            rgb_to_int_color(blend(sr, sg, sb, dr, dg, db, blend_mode, transparent_color))
                        )
                    end
                end
            end
        end,
    },
    ["text"] = {
        type_checks = {
            index = type_index,
            x = type_int,
            y = type_int,
            text = type_string,
            color = type_any,
            -- font = type_any, -- unused for now, (was meant to be a selection from different types of fonts)
            -- ...and it may never be used again
            -- unless someone contributes, which would be extremely improbable
            -- maybe i am proven wrong
            -- maybe there is someone with passion for this
            -- maybe that is you?
        },
        f = function(buffers, command)
            local buffer = buffers[command.index]
            if buffer == nil then return end
            local x, y = validate_area(buffer, command.x, command.y, command.x, command.y)
            local color = colorspec_to_int_color(command.color)

            for i = 1, math.min(100, #command.text) do
                local char = font[command.text:sub(i, i)]
                if char == nil then break end
                for chary = 1, #char do
                    local char_xsize = #char[1]
                    for charx = 1, char_xsize do
                        local px = char[chary][charx]
                        if px == true then
                            buffer_set_safe(
                                buffer.data,
                                x + charx + ((i - 1) * (char_xsize + 1)),
                                y + chary,
                                buffer.xsize,
                                buffer.ysize,
                                color
                            )
                        end
                    end
                end
            end
        end,
    },
    ["shader"] = {
        type_checks = {
            index = type_index,
            shader = type_string,
        },
        f = function(buffers, command, pos, from_pos)
            local b = buffers[command.index]
            if b == nil then return end
            shader(b, command.shader, pos, from_pos)
        end,
    },
    ["transform"] = {
        type_checks = {
            index = type_index,
            x1 = type_int,
            y1 = type_int,
            x2 = type_int,
            y2 = type_int,

            transparent_color = type_any,
            matrix = valid_transform_matrix,
            origin_x = type_int,
            origin_y = type_int,
        },
        f = function(buffers, command)
            local buffer = buffers[command.index]
            if buffer == nil then return end

            local x1, y1, x2, y2 = validate_area(buffer, command.x1, command.y1, command.x2, command.y2)
            if not x1 then return end

            local transparent_color = colorspec_to_int_color(command.transparent_color)
            local matrix, origin_x, origin_y = command.matrix, command.origin_x, command.origin_y
            apply_matrix_transform(buffer, matrix, x1, y1, x2, y2, origin_x, origin_y, transparent_color)
        end,
    },
    ["convolution_matrix"] = {
        type_checks = {
            x1 = type_int,
            x2 = type_int,
            y1 = type_int,
            y2 = type_int,
            index = type_index,
            matrix = valid_convolution_matrix,
        },
        f = function(buffers, command)
            local buffer = buffers[command.index]
            if buffer == nil then return end
            local x1, y1, x2, y2 = validate_area(buffer, command.x1, command.y1, command.x2, command.y2)
            if x1 == nil then return end

            apply_convolution_matrix(buffer, command.matrix, x1, y1, x2, y2)
        end,
    },
}

local function type_check(obj, checks)
    for k, f in pairs(checks) do
        if not f(obj[k]) then return false end
    end
    return true
end

local function exec_command(buffers, command, pos, from_pos)
    local command_type = command.type
    local action = commands[command_type]
    if not action then return end
    local type_checks = action.type_checks

    local ok = type_check(command, type_checks)
    if not ok then return end

    action.f(buffers, command, pos, from_pos)
end

core.register_node("sbz_luacontroller_devices:gpu", {
    description = S("GPU"),

    groups = { matter = 1, ui_luacs = 1 },
    is_ground_content = false,
    tiles = {
        "luac_gpu_bottom.png",
        "luac_gpu_bottom.png",
        "luac_gpu_side.png",
        "luac_gpu_side.png",
        "luac_gpu_side.png",
        "luac_gpu_side.png",
    },
    -- sounds = sbz_api.sounds.machine(),

    _luacomm_receive = function(pos, msg, from_pos)
        if type(msg) ~= "table" then return end
        if type(msg[1]) ~= "table" then msg = { msg } end

        local meta = core.get_meta(pos)
        local lag = meta:get_int("lag") or 0

        local last_measured = meta:get_int("last_measured")
        if last_measured ~= os.time() then lag = 0 end

        local buffers = all_gpu_buffers[h(pos)]
        if not buffers then
            buffers = {}
            all_gpu_buffers[h(pos)] = buffers
        end

        for i = 1, #msg do
            if lag > max_ms_use then break end
            local t0 = sbz_api.clock_ms()
            exec_command(buffers, msg[i], pos, from_pos)
            lag = math.floor(lag + (sbz_api.clock_ms() - t0))
        end

        if last_measured ~= os.time() then
            meta:set_string("infotext", ("Lag: %s/%sms"):format(lag, max_ms_use))
            meta:set_int("last_measured", os.time())
        end
        meta:set_int("lag", lag)
    end,
})

mesecon.register_on_mvps_move(function(moved_nodes)
    for i = 1, #moved_nodes do
        local moved_node = moved_nodes[i]
        if rawget(all_gpu_buffers, h(moved_node.oldpos)) then
            all_gpu_buffers[h(moved_node.pos)] = all_gpu_buffers[h(moved_node.oldpos)]
            all_gpu_buffers[h(moved_node.oldpos)] = nil
        end
    end
end)

do -- GPU recipe scope
    local GPU = "sbz_luacontroller_devices:gpu"
    local Ch = "sbz_resources:lua_chip"
    local LC = "sbz_luacontroller:luacontroller_off"
    local MC = "sbz_luacontroller_devices:memcontroller"
    core.register_craft({
        output = GPU,
        recipe = {
            { Ch, Ch, Ch },
            { Ch, LC, Ch },
            { Ch, MC, Ch },
        },
    })
end
