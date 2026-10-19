# API Notes

Types and signatures are in the LuaCATS annotations (`lua_ls/` and inline in the source). This file only holds usage patterns that do not fit there.

## flow_extras.For

Turn a for-style iterator into a list. The callback receives the same values a `for` loop body would.

Spread the result into a container:

```lua
gui.HBox{
	table.unpack(
		flow_extras.For(ipairs{ "a", "b", "c" })(function (index, letter)
			return gui.Label{ label = letter }
		end)
	)
}
```

The result is a plain list of whatever the callback returns:

```lua
local a = flow_extras.For(pairs{ k="v" })(function (key, value)
	return key..value
end)
assert.equals("kv", a[1])
```
