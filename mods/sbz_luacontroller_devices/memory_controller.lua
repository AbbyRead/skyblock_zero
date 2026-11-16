-- What is best for compression? I don't know
local S = core.get_translator("sbz_luacontroller_devices")

local function compress(data)
    return core.compress(data, "zstd")
end
local function decompress(data)
    return core.decompress(data, "zstd")
end

local key_size_limit = 128
local size_limit = 32 * 1024 * 1024 -- 32MB (Changed from 64)

---@return string
local function format_size(size)
    if size < 1024 then
        return ("%s bytes"):format(size)
    elseif size < 1024 ^ 2 then
        return ("%skb"):format(math.floor(size / 1024))
    end
    return ("%s/%s mb"):format(math.floor(size / 1024 ^ 2), size_limit / 1024 ^ 2)
end

core.register_node("sbz_luacontroller_devices:memcontroller", {
    description = S("Memory Controller"),
    info_extra = {
        S("Holds @1mb of text.", tostring(size_limit / 1024 ^ 2)),
        S("Always compresses data."),
        S("Backwards compatibility not guaranteed"),
    },
    tiles = {
        "luac_memcontroller_top.png",
        "luac_gpu_bottom.png",
        "luac_memcontroller_side.png",
    },
    drawtype = "nodebox",
    node_box = {
        type = "fixed",
        fixed = {
            -0.5,
            -0.5,
            -0.5,
            0.5,
            0,
            0.5, -- slab
        },
    },
    paramtype = "light",
    groups = { ui_luacs = 1, matter = 1, charged = 1 },
    on_construct = function(pos)
        local meta = core.get_meta(pos)
        meta:set_int("total_size", 0)
    end,
    _luacomm_receive = function(pos, msg, from_pos)
        if type(msg) ~= "table" then return end
        if type(msg.type) ~= "string" then return end

        local meta = core.get_meta(pos)

        if msg.key and type(msg.key) ~= "string" then return end
        if msg.key and #msg.key > key_size_limit then return end

        if msg.type == "reset" then
            meta:from_table({})
        elseif msg.type == "get" and msg.key then
            if meta:contains("key_" .. msg.key) then
                sbz_luacs.send_luacomm_message(from_pos, {
                    type = msg.type,
                    value = decompress(meta:get_string("key_" .. msg.key)),
                }, pos)
            else
                sbz_luacs.send_luacomm_message(from_pos, {
                    type = msg.type,
                    error = S("Key does not exist."),
                }, pos)
            end
        elseif msg.type == "set" and msg.key then
            local value = msg.value
            if type(value) ~= "string" then return end
            value = compress(value)

            local key_name = "key_" .. msg.key

            local old_value = meta:get_string(key_name)

            local size = meta:get_int("total_size")

            if (size - #old_value + #value) > size_limit then
                sbz_luacs.send_luacomm_message(from_pos, {
                    type = msg.type,
                    error = S("Can't fit data in memory controller."),
                }, pos)
            else
                sbz_luacs.send_luacomm_message(from_pos, { type = msg.type }, pos)

                meta:set_string(key_name, value)
                meta:set_int("total_size", size - #old_value + #value)
                meta:mark_as_private(key_name)
            end
        elseif msg.type == "delete" then
            local key_name = "key_" .. msg.key

            local old_value = meta:get_string(key_name)
            meta:set_int("total_size", meta:get_int("total_size") - #old_value)
            meta:set_string(key_name, "")
        end
        meta:set_string("infotext", ("Storing %s"):format(format_size(meta:get_int("total_size"))))
    end,
})

do -- MemController recipe scope
    local MemController = "sbz_luacontroller_devices:memcontroller"
    local MB = "sbz_resources:matter_blob"
    local LM = "sbz_resources:luanium_memory"
    local Ch = "sbz_resources:lua_chip"
    core.register_craft({
        output = MemController,
        recipe = {
            { MB, MB, MB },
            { LM, Ch, LM },
            { LM, LM, LM },
        },
    })
end
