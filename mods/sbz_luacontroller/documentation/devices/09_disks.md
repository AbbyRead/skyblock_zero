# Disk Drive
Disks allow you to hold data inside items. You can modify them using the disk drive.
Disks store data that is serialized with `core.serialize`, this means that they are bad at storing binary data, the size shown on them is the serialized size.

The disk drive can receive disks using pipeworks, and pipeworks can remove disks when the luacontroller allows them to.

Writing:
```lua
luacomm_send(links.disk_drive, {
    command = "write",
    index = 1, -- The index in the inventory
    name = "My Disk Name", -- optional
    data = {"My data!"}, -- optional, must be below disk size limit
    insert_changes_code = true, -- if true, punching the disk to a luacontroller will change its code
    insert_changes_mem = false, -- if true, punching the disk to a luacontroller will change its mem
})
```

Reading:
```lua
luacomm_send(links.disk_drive, {
    command = "read",
    index = 1,
})
local data = luacomm_await_response(links.disk_drive, 5)
```

Removing:
```lua
-- this places it in a hidden inventory, disk can be taken out with filter injectors, if you want to remove multiple disks make sure to space out the remove commands, because there is only one slot for removing disks
luacomm_send(links.disk_drive, {
    command = "remove",
    index = 1,
})
```
