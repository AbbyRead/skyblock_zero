# Communication
Luacomm (stands for luacontroller communication) is how a luacontroller communicates with other nodes.

Let's make a luacontroller communicate *with itself*:
```lua
-- get_pos() gets the luacontrollers own position
luacomm_send(get_pos(), "meow")
local e = luacomm_await_response(get_pos())
print(e.msg)
```
This makes the luacontroller send a message to itself and receive it from itself, not that useful.

### So let's make a luacontroller communicate with *a different* luacontroller.
1) Place two luacontrollers, where the second luacontroller is directly on top of the first one.
2) Give the luacontroller at the bottom the code:
```lua
luacomm_send(vector.add(get_pos(), vector.new(0, 1, 0)), "Meow")
```
3) Give the luacontroller at the top the code:
```lua
local e = luacomm_await_response(vector.subtract(get_pos(), vector.new(0, 1, 0)))
print(e.msg)
```
4) Start the luacontroller at the top, after that start the one at the bottom
You will notice that the luacontroller at the top stops only after the luacontroller at the bottom has been activated.

When you go to the top luacontroller's terminal tab, you should see a `Meow`.
The luacontrollers should have successfully communicated!

### ...but this is annoying
Entering positions directly to `luacomm_send` and `luacomm_await_response` is not convenient.
So you can use **links** instead.

Craft the luacontroller linker tool and punch a luacontroller with it.
If you right-click on any node (shift + right-click if it has UI), you can link it to the luacontroller you punched.

The link will show up in the `links` table under that name. (For example if you created a link with the name `hello`, `links.hello` will have that position.)

You can have two luacontrollers like:
1:
```lua
luacomm_send(links.receiver, "meow")
```
2:
```lua
local e = luacomm_await_response(links.sender)
print(e.msg)
```

Where the first luacontroller has a link a link named `receiver`, that points to the second luacontroller.
And the second luacontroller has a link named `sender`, which points to the first luacontroller. (So both luacontrollers would only have one link.)
And that would work the same as the first example.

# Limits
A luacomm message must not have userdata, threads, cdata or functions.
A luacomm message size must be below [$max_luacomm_message_length]kb.

If a luacontroller is sent a message that exceeds that limit, it will be replaced with nil.
