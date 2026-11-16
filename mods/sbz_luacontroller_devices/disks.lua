-- small size because its item meta and item meta always gets transmitted to the client so we want to make sure that its small, sorry
-- if you solve this problem you are free to make it bigger ^w^
-- (no you cannot compress it, item meta doesn't support compression, more specifically anything that has the string.char(1) will fail in fun ways)
local S = core.get_translator("sbz_luacontroller_devices")

local disk_size_limit = 8 * 1024
local max_name_len_limit = 150

local data_disk = "sbz_luacontroller_devices:data_disk"
core.register_craftitem("sbz_luacontroller_devices:data_disk", {
    description = S("Empty Data Disk"),
    info_extra = S("Can hold @1 kilobytes.", tostring(disk_size_limit / 1024)),
    inventory_image = "luac_data_disk.png",
    groups = { sbz_disk = 1, ui_luacs = 1 },
    disk_capacity = disk_size_limit,
    stack_max = 1, -- how satisfying, this line of code prevents so much complexity
    on_place = function(itemstack, placer, pointed_thing)
        local placer_name = placer and placer:get_player_name() or ""
        local target = pointed_thing.under
        if core.is_protected(target, placer_name) then
            core.record_protection_violation(target, placer_name)
            return itemstack
        end

        local target_node = core.get_node(target)
        if not sbz_luacs.is_luacontroller(target_node.name) then return itemstack end

        local disk_meta = itemstack:get_meta()
        local luac_meta = core.get_meta(target)

        if disk_meta:get_int("insert_changes_code") == 1 then
            local data = core.deserialize(disk_meta:get_string("disk_data"))
            if type(data) ~= "string" then return itemstack end

            sbz_luacs.ui(target, luac_meta, { code = data }, placer) -- scuffed xD
        end
        if disk_meta:get_int("insert_changes_mem") == 1 then
            local disk_data = disk_meta:get_string("disk_data")
            if #disk_data > sbz_luacs.max_memsize then
                core.chat_send_player(placer_name, S("The disk data cannot fit into the luacontroller memory."))
                return itemstack
            end
            luac_meta:set_string("mem", disk_data)
        end
        return itemstack
    end,
})

core.register_node(
    "sbz_luacontroller_devices:disk_drive",
    sbz_api.add_tube_support({
        description = S("Disk Drive"),
        tiles = { "luac_disk_drive.png" },
        groups = { matter = 1, ui_luacs = 1 },
        on_construct = function(pos)
            local meta = core.get_meta(pos)
            local inv = meta:get_inventory()
            inv:set_size("disks", 8)
            inv:set_size("out", 1) -- hidden
            meta:set_string(
                "formspec",
                [[
                formspec_version[7]
                size[10.2,10]
                list[context;disks;0.2,0.2;8,1;]
                list[current_player;main;0.2,5;8,4;]
                listring[]
            ]]
            )
        end,
        allow_metadata_inventory_put = function(pos, listname, index, stack, player)
            if listname == "disks" and stack:get_name() ~= data_disk then return 0 end
            return stack:get_count()
        end,

        input_inv = "disks",
        output_inv = "out",
        _luacomm_receive = function(pos, msg, from_pos)
            if type(msg) ~= "table" then return end
            if type(msg.command) ~= "string" then return end
            if type(msg.index) ~= "number" then return end

            local meta = core.get_meta(pos)
            local inv = meta:get_inventory()

            local disk = inv:get_stack("disks", msg.index)
            if not disk then return end
            local disk_meta = disk:get_meta()

            if msg.command == "write" then
                if msg.data ~= nil then
                    local data = msg.data
                    local ok = sbz_luacs.object_size(data, disk_size_limit, true)
                    if not ok then return end

                    -- yes I know this is horrible for strings with binary data
                    local serialized = core.serialize(data)
                    if not serialized then return end
                    if #serialized > disk_size_limit then return end

                    disk_meta:set_string("disk_data", serialized)
                end

                if type(msg.name) == "string" then
                    if #msg.name >= max_name_len_limit then return end
                    disk_meta:set_string("name", (msg.name):gsub("%c", "")) -- yes I must get rid of all the control characters sorry
                end

                if msg.insert_changes_code ~= nil then
                    disk_meta:set_int("insert_changes_code", msg.insert_changes_code == true and 1 or 0)
                end

                if msg.insert_changes_mem ~= nil then
                    disk_meta:set_int("insert_changes_mem", msg.insert_changes_mem == true and 1 or 0)
                end

                local disk_short_desc = S("Data Disk")
                local name = disk_meta:get_string("name")
                if name and name ~= "" then disk_short_desc = ('"%s" %s'):format(name, disk_short_desc) end

                disk_short_desc = ("%s (%s/%s kb)"):format(
                    disk_short_desc,
                    math.floor(#disk_meta:get_string("disk_data") / 1024),
                    disk_size_limit / 1024
                )

                local disk_long_desc = disk_short_desc

                if disk_meta:get_int("insert_changes_code") == 1 then
                    disk_long_desc = disk_long_desc .. "\nChanges code when inserted into luacontroller"
                end

                if disk_meta:get_int("insert_changes_mem") == 1 then
                    disk_long_desc = disk_long_desc .. "\nChanges mem when inserted into luacontroller"
                end

                disk_meta:set_string("short_description", disk_short_desc)
                disk_meta:set_string("description", disk_long_desc)

                inv:set_stack("disks", msg.index, disk)
            elseif msg.command == "read" then
                sbz_luacs.send_luacomm_message(from_pos, core.deserialize(disk:get_meta():get_string("disk_data")), pos)
            elseif msg.command == "remove" then
                local stack_at_out = inv:get_stack("out", 1)
                if stack_at_out:is_empty() == false then return end
                inv:set_stack("out", 1, disk)
                inv:set_stack("disks", msg.index, ItemStack())
            end
        end,
    })
)

do -- Data Disk recipe scope
    local Data_Disk = "sbz_luacontroller_devices:data_disk"
    local LM = "sbz_resources:luanium_memory"
    local MP = "sbz_resources:matter_plate"
    core.register_craft({
        output = Data_Disk,
        type = "shapeless",
        recipe = { LM, MP },
    })
end

do -- Disk Drive recipe scope
    local Disk_Drive = "sbz_luacontroller_devices:disk_drive"
    local MB = "sbz_resources:matter_blob"
    local Ch = "sbz_resources:lua_chip"
    core.register_craft({
        output = Disk_Drive,
        recipe = {
            { MB, Ch, MB },
            { MB, "", MB },
            { MB, Ch, MB },
        },
    })
end
