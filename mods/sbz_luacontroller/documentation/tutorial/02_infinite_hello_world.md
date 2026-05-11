# Something less simple
Let's do something less simple:
```lua
while true do
   print("Meow")
end
```
The luacontroller will print the line `Meow`, *infinitely*. (or until you run out of energy)

Naturally, we can calculate the amount of messages printed per second:
```lua
local t0 = os.clock()
local messages = 0
while true do
   local t = os.clock() - t0
   print(("Printing %s messages per second"):format(messages/t))
   messages = messages + 1
end
```
(The amount will change if you are looking at the Terminal tab, because the function is updating the UI)

## Limits
Luacontrollers will temporarily stop activating if they produce more than [$lag_per_second_max]ms of lag in one second.

If a luacontrollers code is running for *roughly* [$lag_until_stop]ms, it will stop and activate in the next globalstep, this is not important.
