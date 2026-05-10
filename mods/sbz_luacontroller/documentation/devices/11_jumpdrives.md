# Jumpdrives!
Luacontrollers can control them!

## `get`
```lua
luacomm_send(links.jumpdrive, {command = "get"})
local response = luacomm_await_response(links.jumpdrive).msg

-- response is:
response = {
    powerstorage = 4, -- the amount of energy inside the jumpdrive
    radius = 1,
    position = {x = 1, y = 1, z = 893},
    target = {x = -122, y = 5, z = 68},
    distance = 40,
    power_req = 8, -- the amount of energy required to jump
}
```

## `reset`
```lua
-- sets the target position to be equal to the jumpdrives own position
luacomm_send(links.jumpdrive, {command = "reset"})
```

## `set`
```lua
luacomm_send(links.jumpdrive, {
    command = "set",

    -- these set the target position
    x = 5, -- optional
    y = 1, -- optional
    z = 80, -- optional

    r = 3 -- sets the radius
})
```

## `simulate` or `show`
```lua
-- does the same thing as the "show" button in jumpdrives
luacomm_send(links.jumpdrive, {command = "simulate"}) -- (can also be {command = "show"})

local response = luacomm_await_response(links.jumpdrive).msg

-- the response could be:
response = {
    success = false,
    msg = "Error: Jump-target is in uncharted area!"
}
```

## `jump`
```lua
luacomm_send(links.jumpdrive, {command = "jump"})

local response = luacomm_await_response(links.jumpdrive).msg

-- the response could be:
response = {
    success = false,
    msg = "Error: Jump-target is in uncharted area!"
}
```

# Fleet controllers
Mostly the same as jumpdrives.

## `get`
```lua
luacomm_send(links.fleet, {command = "get"})
local response = luacomm_await_response(links.fleet).msg

-- response is:
response = {
    active = false, -- if the fleet is doing something currently
    engines = {
        {
            power_req = 5,
            powerstorage = 1,
            radius = 16,
            position = {x=0, y=0, z=0},
            target = {x=0, y=0, z=0},
            distance = 80, -- from engine position to target position
        }, {
            ... -- there can be more engines with that same data
        }
    },
    max_power_req = 99999,
    total_power_req = 100000,
    position = {x=0, y=0, z=0},
    target = {x=0, y=0, z=0},
    distance = 3,
}
```
## `reset` - same as jumpdrive
## `set` - same as jumpdrive
## `simulate` or `show`
```lua
luacomm_send(links.fleet, {command = "simulate"})
local response = luacomm_await_response(links.fleet).msg
-- to see what format the response could be, experiment!
```
## `jump`
```lua
luacomm_send(links.fleet, {command = "jump"})
local response = luacomm_await_response(links.fleet).msg
-- figuring out what the response will be is an excercise for the viewer
```


Have fun!
