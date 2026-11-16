# Item Database
Allows you to look up information on items and nodes, and their recipes.

## `search`
```lua
luacomm_send(links.itemdb, {
    type = "search",
    search = "Hello", -- optional, matches item if it contains that string in its name

    group = "matter", -- optional, searches by group
    value = 5, -- optional, matches item if the items `group` value is equal to this
    value_below = 3, -- optional, matches item if the items `group` value is below this
    value_above = 8, -- optional, matches item if the items `group` value is above this
})

local list = luacomm_await_response(links.itemdb).msg -- a list of items, if you didn't include any optional fields you will get a list of every item
```

## `get_def`
```lua
luacomm_send(links.itemdb, {
    type = "get_def",
    item = "sbz_resources:matter_dust",
})

local item_definition = luacomm_await_response(links.itemdb).msg -- you will get the item definition of the item you put in (yes that would be too difficult to document here, play around and see what info is useful to you)
```

## `get_recipe`
```lua
luacomm_send(links.itemdb, {
    type = "get_recipe",
    item = "sbz_resources:matter_dust",
})

local recipes = luacomm_await_response(links.itemdb).msg

-- recipes can be
recipes = {
	{
		items = { "sbz_resources:the_core" },
		output = "sbz_resources:matter_dust",
		type = "punching",
	},
	{
		items = { "sbz_resources:emitter" },
		output = "sbz_resources:matter_dust",
		type = "punching",
	},
    ...
}
```

## `get_uses`
```lua
luacomm_send(links.itemdb, {
    type = "get_uses",
    item = "sbz_resources:matter_dust",
})

local uses = luacomm_await_response(links.itemdb).msg

-- uses can be:
uses = {
	{
		items = {
			"sbz_resources:matter_dust",
			"sbz_resources:matter_dust",
			"sbz_resources:matter_dust",
			"sbz_resources:matter_dust",
			"sbz_resources:antimatter_blob",
			"sbz_resources:matter_dust",
			"sbz_resources:matter_dust",
			"sbz_resources:matter_dust",
			"sbz_resources:matter_dust",
		},
		method = "normal",
		output = "sbz_decor:antimatter_sign",
		type = "normal",
		width = 3,
	},
	{
		items = {
			"unifieddyes:colorium",
			"sbz_resources:matter_dust",
			"sbz_resources:matter_dust",
		},
		method = "normal",
		output = "unifieddyes:coloring_tool",
		type = "normal",
		width = 1,
	},
    ...
}
```
