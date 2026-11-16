# Remembering
By default, the luacontroller doesn't remember anything when it is turned off. Every value gets forgotten.

We can make it remember information, using the `read_mem` and `write_mem` functions:
```lua
local mem = read_mem()
mem.started = (mem.started or -1) + 1
print(("I have been started %s times"):format(mem.started))
write_mem(mem)
```

We can also dump the memory:
```lua
print(dump(read_mem()))
```

...and clear it:
```lua
write_mem({})
```

# Limits
The luacontroller memory can only hold [$max_memsize_kb] kilobytes. It uses the luanti function `core.serialize` to serialize it, which is inefficient. So in practice, it's a lot less (especially with binary string data).

Try not relying on tables inside themselves (like `t = {}; t.t = t`) or "links" (like `t = {}; t.t1 = {}; t.t2 = t.t1; assert(t.t1 == t.t2)`). They may become unsupported in the future if anything better than `core.serialize` is available.
The luacontroller memory cannot hold functions, userdata, cdata and threads, it must be serializable.

The luacontroller memory is private, meaning that a local map save cannot see it. But it is a good idea to not store anything sensitive inside luacontrollers if you are in multiplayer.
