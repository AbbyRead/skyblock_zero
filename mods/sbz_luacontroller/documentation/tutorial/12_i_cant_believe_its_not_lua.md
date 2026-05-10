# I Can't Believe It's Not Lua
(these are nerd things that should ideally be invisible to you if everything is working correctly, i just want to write about it)

Luacontrollers process code with a lightly modified version of `tl` (the compiler for the Teal language) before running it.
You can learn about it in [URL:https://teal-language.org/] if you want to, **all types are ignored when compiling so it's useless** and i don't recommend relying on it. This behavior may change (luacontrollers can move to something simpler).

The only thing that isn't possible to do in Teal, but is possible in luaJIT, is to obtain `cdata` by using the syntax for it (for example `5ull` *in luaJIT* gives you cdata). All other things should be possible.

All of this is handled by the `slua` sandboxing library.

# Why!?
`tl` (the compiler for the Teal programming language) was the only lua to lua compiler i found, that i could easily modify to serve my needs.

# ??? why do you need that
Limiting lua code in luanti using debug hooks is not sufficient and this seems to be the only alternative

## String concatination
In luaJIT at least, there is no way to change the behavior of string concatination. String concatination can create a lot of lag in a very small amount of instructions. This is an issue for things that use debug hooks to limit sandboxed code.

If a debug hook limits code by the time taken, instead of the instructions, it will be very inconsistent and it will result in an unreliable experience for the user.

Using a compiler to modify the source code to turn string concatination into a function call seems to be the only way to limit it in a way that is convenient to the user?

```lua
-- THIS:
a = "hello" .. "world"

-- gets converted to:
a = __slua.concat("hello","world")
```

## debug-hook-less limiting
There doesn't seem to be a way to pause the sandbox with them (it isn't possible to call `coroutine.yield` in a debug hook).

Pausing the sandbox when its taking too much time makes code like this really convenient:
```lua
while true do
   print("meow") -- no worries about the code randomly erroring, just meow
end
```
And allows us to limit by time instead of instructions without annoying the user too much.

Additionally, i don't have to disable JIT compilation for the sandboxed code, and it doesn't mess with debug hooks.

### How?
I can define a limiting function that calls `coroutine.yield("something")` after some amount of time has passed. (I cannot allow the luacontroller to make coroutines)
That function will get called at the start and end of every function in the environment, that can use up a significant amount of time (like `string.rep`).

Then, to prevent someone from freezing the server by just doing
```lua
while true do
end
```
I modify the code to this:
```lua
while true do
__slua.limit_function() end
```

Same with all other ways of looping:
```lua
repeat until false -- original
repeat __slua.limit_function() until false -- modified

do end -- original
do __slua.limit_function() end -- modified

for k, v in pairs(foo) do end -- original
for k, v in pairs(foo) do __slua.limit_function() end -- modified

for i=1,1000000 do end -- original
for i=1,1000000 do __slua.limit_function() end -- modified

-- original
for i=1,1 do
   break -- (it adds it before the break)
end 
-- modified
for i=1,1 do 
   __slua.limit_function() break -- (it adds it before the break)
__slua.limit_function() end

local function x() x() end -- original
local function x() __slua.limit_function() x() end -- modified

function x() x() end -- original
function x() __slua.limit_function() x() end -- modified

x = function() end -- original
x = function() __slua.limit_function() end -- modified

::x:: goto x -- original
::x:: __slua.limit_function() goto x -- modified (adds it before `goto`)
```

# What is this `__slua`?
`__slua` holds the functions that are added to the program when it is compiled.  Currently holds `__slua.limit_function()` and `__slua.concat()`

You can't shadow `__slua`.
```lua
local __slua = "foo" -- original
local _not_allowed = "foo" -- modified
```

You can test this yourself by doing
```lua
local __slua = ":3c"
print(_not_allowed) -- ":3c"
```

`__slua` cannot be used as an identifier anywhere. (You can't even have it as a function argument)

You cannot modify the `__slua` table:
```lua
_G["__slua"] = {} -- Error!
_G["__slua"].limit_function = function() end -- Error!
```

But if you wanted to, you can directly call functions from it, i don't know why you would:
```lua
print(_G["__slua"].concat("meow ", ":3"))
```
