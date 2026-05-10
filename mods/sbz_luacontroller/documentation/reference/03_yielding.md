# Yielding
You should avoid using the `yield` function when possible (because its not the nicest way of doing things), but if you really want to learn about this then this is for you.

```lua

-- this is done automatically when the luacontroller has to pause, it should resume the luacontroller after one globalstep
-- (assuming it is not getting an event with get_event)
yield("timeout")

-- this is the only yield action that returns something (and it will stay that way)
-- it's complex and sometimes it may not work properly
-- due to a bug, sometimes it may return `nil`, to avoid this you can check if its nil and repeat it
-- this is what the get_event() function does
-- this was way simpler to do than figure out the bug's root cause, which would've probably driven me insane
local e = yield({ type = "get_event" })

-- sends a wait event
-- the luacontroller can run just fine after this (it needs to be triggered by another event though)
-- this just sends out a `{ type = "wait" }` event after it has finished
-- what the wait(n) function does, is it keeps checking for that `{ type = "wait" }` event
yield({ type = "wait", time = 8 })
```
