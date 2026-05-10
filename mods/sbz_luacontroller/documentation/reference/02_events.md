# Events
Documentation of all the events!

All events cause the sandbox to activate. This shouldn't be that relevant.

## `tick`
```lua
-- sent out every second by the switching station
{
    type = "tick",
    supply = 5000000, -- also includes batteries
    demand = 8,
}
```

## `terminal`
```lua
-- sent when a user uses the terminal
{
    type = "terminal",
    msg = "mreoww!"
}
```

## `luacomm`
```lua
-- probably the most used one
{
    type = "luacomm",
    msg = "meowww",
    from_pos = {x=0, y=0, z=0}
}
```

## `wait`
```lua
-- sent when the luacontroller finished waiting
{
    type = "wait",
}
```

## `program`
```lua
-- sent when the luacontroller started
-- this is a reference to mesecons luacontrollers
-- ... this is useless
{
    type = "program"
}
```
