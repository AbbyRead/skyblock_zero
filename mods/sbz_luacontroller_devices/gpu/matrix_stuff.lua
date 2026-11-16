-- yes this is similar to what is in digistuff because i contributed something similar to this to digistuff
-- this lacks interpolation because i think it would look bad and also less complexity

local buffer_get, buffer_set, int_color_to_rgb, rgb_to_int_color, max_buffer_size = ... ---@type function, function, function, function, integer

-- (unlike the matrix_invert_3x3 function, i did this one myself)
local function matrix_invert_2x2(mat)
    local a, b, c, d = mat[1][1], mat[1][2], mat[2][1], mat[2][2]
    local inv_det = 1 / ((a * d) - (b * c))

    return {
        { d * inv_det, -b * inv_det },
        { -c * inv_det, a * inv_det },
    }
end

-- this function specifically, was created by an LLM (modified)
-- from digistuff, where i was the one to contribute it
-- yea i feel bad
local function matrix_invert_3x3(mat)
    local a, b, c, d, e, f, g, h, i =
        mat[1][1], mat[1][2], mat[1][3], mat[2][1], mat[2][2], mat[2][3], mat[3][1], mat[3][2], mat[3][3]

    local inv_det = 1 / (a * (e * i - f * h) - b * (d * i - f * g) + c * (d * h - e * g))

    return {
        { (e * i - f * h) * inv_det, (c * h - b * i) * inv_det, (b * f - c * e) * inv_det },
        { (f * g - d * i) * inv_det, (a * i - c * g) * inv_det, (c * d - a * f) * inv_det },
        { (d * h - e * g) * inv_det, (b * g - a * h) * inv_det, (a * e - b * d) * inv_det },
    }
end

local function matrix_transform_2x2(mat, x, y)
    local a, b, c, d = mat[1][1], mat[1][2], mat[2][1], mat[2][2]
    return a * x + b * y, c * x + d * y
end

local function matrix_transform_3x3(mat, x, y)
    local a, b, c, d, e, f, g, h, i =
        mat[1][1], mat[1][2], mat[1][3], mat[2][1], mat[2][2], mat[2][3], mat[3][1], mat[3][2], mat[3][3]

    local z = g * x + h * y + i
    if z == 0 then z = 1 end

    return (a * x + b * y + c) / z, (d * x + e * y + f) / z
end

local rounding_function = math.round

-- yes this doesn't get reset
-- we love side effects
local tmp_data = {}
for i = 1, max_buffer_size ^ 2 do
    tmp_data[i] = 0
end

local function apply_matrix_transform(buffer, matrix, x1, y1, x2, y2, origin_x, origin_y, transparent_color)
    local xsize, ysize = buffer.xsize, buffer.ysize

    local transform = #matrix == 2 and matrix_transform_2x2 or matrix_transform_3x3
    local invert = #matrix == 2 and matrix_invert_2x2 or matrix_invert_3x3
    local inverted_matrix = invert(matrix)

    local data = buffer.data
    for y = y1, y2 do
        for x = x1, x2 do
            local nx, ny = transform(inverted_matrix, x - origin_x, y - origin_y)
            nx = rounding_function(nx + origin_x)
            ny = rounding_function(ny + origin_y)

            -- xsize is not unique to buffer data
            -- buffer data can be treated with any xsize, yes it will be read differently but that does not matter in this case
            -- pseudocode: color_of(x, y) = color_of(nx, ny) or transparent_color

            local new_color
            if nx <= 0 or nx > xsize or ny <= 0 or ny > ysize then
                new_color = transparent_color
            else
                new_color = buffer_get(data, nx, ny, xsize)
            end
            buffer_set(tmp_data, x, y, xsize, new_color)
        end
    end

    for y = y1, y2 do
        for x = x1, x2 do
            buffer_set(data, x, y, xsize, buffer_get(tmp_data, x, y, xsize))
        end
    end
end

-- https://www.youtube.com/watch?v=KuXjwB4LzSA
-- (didn't use any code from it, just used it to understand the concept)
local function apply_convolution_matrix(buffer, matrix, x1, y1, x2, y2)
    local matrix_size = #matrix
    local xsize = buffer.xsize
    local data = buffer.data

    local half = math.floor(matrix_size / 2)

    for y = y1, y2 do
        for x = x1, x2 do
            local r, g, b = 0, 0, 0
            for y_off = -half, half do
                for x_off = -half, half do
                    local target_x = x + x_off
                    local target_y = y + y_off
                    local pixel = buffer_get(data, target_x, target_y, xsize)
                    if pixel ~= nil then
                        local multiply_by = matrix[half + y_off + 1][half + x_off + 1]
                        local nr, ng, nb = int_color_to_rgb(pixel)
                        r = r + nr * multiply_by
                        g = g + ng * multiply_by
                        b = b + nb * multiply_by
                    end
                end
            end
            local min, max, floor = math.min, math.max, math.floor
            r = floor(min(255, max(0, r)))
            g = floor(min(255, max(0, g)))
            b = floor(min(255, max(0, b)))
            buffer_set(tmp_data, x, y, xsize, rgb_to_int_color(r, g, b))
        end
    end

    for y = y1, y2 do
        for x = x1, x2 do
            buffer_set(data, x, y, xsize, buffer_get(tmp_data, x, y, xsize))
        end
    end
end

return apply_matrix_transform, apply_convolution_matrix
