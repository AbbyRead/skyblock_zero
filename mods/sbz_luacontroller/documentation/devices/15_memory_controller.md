# Memory controller
This device lets the luacontroller keep a lot of data in it, that data is compressed.
It can only store **string** data.

## `reset`
```lua
luacomm_send(links.memcontroller, {type = "reset"}) -- deletes everything (scary)
```

## `get`
```lua
luacomm_send(links.memcontroller, {type = "get", key = "my_key"})
local value = luacomm_await_response(links.memcontroller).msg
```

## `set`
```lua
luacomm_send(links.memcontroller, {type = "set", key = "my_key", value = "meow :3"})
local response = luacomm_await_response(links.memcontroller).msg

-- response can look like
response = {
    type = "set",
    error = "Cannot fit data in memory controller." -- will not be sent if it went okay
    -- also will not be sent if you got the types wrong, sorry
}
```

## `delete`
```lua
luacomm_send(links.memcontroller, {type = "delete", key = "someone_elses_key"}) -- deletes that key
```
