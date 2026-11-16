# Node Inspector
The node inspector allows the luacontroller to get information about nodes.
It also allows you to find nodes in a area.

## Non-verbose mode
Example:
```lua
luacomm_send(links.node_inspector,
    vector.add(links.node_inspector, vector.new(0, 1, 0)) -- the node above the inspector
)

local response = luacomm_await_response(links.node_inspector, 4) -- the 2nd argument of luacomm_await_response is a timeout
print(dump(response.msg))
```

The response may look like:
```lua
{
    name = "an_sbz_mod:a_node_name",
    param1 = 5, -- This is usually light info
    param2 = 85, -- This can be rotation or/and color, or anything else
}
```

## Verbose mode
This mode will let you see the inventory and metadata fields of the node.

Example:
```lua
luacomm_send(links.node_inspector, 'verbose') -- enables verbose mode
luacomm_send(links.node_inspector, get_pos()) -- get_pos() gets the luacontrollers own position
luacomm_send(links.node_inspector, 'noverbose') -- disables verbose mode (optional)

local response = luacomm_await_response(links.node_inspector, 1)

print(dump(response.msg))
```

The response may look like:

```lua
{
	meta = {
		fields = { -- depends on the node
            <some_field> = "<some_value>",
		},
		inventory = {
            <some_list> = {<some items>}
        },
	},
	node = { -- same as in non-verbose mode
		name = "a_node_name",
		param1 = 0,
		param2 = 0,
	},
}
```
Verbose mode is not enabled by default because the amount of information that it gives may be too large to send.

## Find mode
You can instead find nodes in a area this is how the msg is structured

```
	{
	type = "find"
	nodes = { "nodetype1" , "nodetype2" } -- nodes can be one string or a table
	min = posmin -- the position for the minimum for the bounding box if unset it will pick the max size
	max = posmax


```

# Limitations
- It won't get you information on nodes that the person who placed the node inspector doesn't have access to
- It has a range limit, punch the node to view it.
