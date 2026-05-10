# Waiting
Let's wait!
```lua
wait(3)
```
When running this, you can notice the luacontroller being on for 3 seconds, then turning off.


Let's do something slightly more interesting.
```lua
print("wait for it")
wait(3)
print("it")
```
The luacontroller prints `wait for it`, waits 3 seconds, then prints `it`.


We can make a little animation with this.
```lua
local animation = "|/-\\"

while true do
    for i = 1, #animation do
        local char = string.sub(animation, i, i)
        print_clear() -- clears the terminal
        print(char .. " Loading!")
        wait(0.5)
    end
end
```
