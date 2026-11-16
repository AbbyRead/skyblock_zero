# Regular environment
This documents things that are present in lua or luanti, and also present in luacontrollers.
This environment is created by the `slua` mod.

## `_G`
`_G` - a reference to the luacontroller environment
`assert` - unchanged
`error` - unchanged

`ipairs` - unchanged
`pairs` - unchanged
`next` - unchanged

`pcall` - almost unchanged
`xpcall` - almost unchanged

`select` - unchanged
`tonumber` - unchanged
`type` - unchanged
`unpack` - unchanged

`dump` - luanti addition, almost unchanged
`dump2` - luanti addition, almost unchanged

## `string`
All the functions that pattern match aren't available, because limiting pattern matching is impossible.
`string.byte` - unchanged
`string.char` - unchanged
`string.find` - it must be plain
`string.format` - not allowed to make large strings
`string.len` - unchanged
`string.lower` - unchanged
`string.rep` - not allowed to make large strings
`string.reverse` - unchanged
`string.sub` - unchanged
`string.upper` - unchanged

`string.split` - luanti addition, seperator must not be a pattern
`string.trim` - luanti addition, almost unchanged

## `table`
`table.concat` - not allowed to make large strings
`table.insert` - unchanged
`table.maxn` - unchanged
`table.remove` - unchanged

`table.copy` - luanti addition, almost unchanged
`table.indexof` - luanti addition, almost unchanged
`table.insert_all` - luanti addition, almost unchanged
`table.key_value_swap` - luanti addition, almost unchanged

## `math`
All of it is unchanged, except luacontrollers don't have access to `math.randomseed`
Includes `math.hypot`, `math.sign`, `math.factorial` and `math.round` from luanti.

## `os`
`os.clock` - unchanged
`os.difftime` - unchanged
`os.time` - unchanged

## `debug`
`debug.getinfo` - can't return functions
`debug.traceback` - almost unchanged

## `bit`
All of it is unchanged, functions are listed here because they are niche.
`bit.tobit`
`bit.tohex`
`bit.bnot`
`bit.band`
`bit.bor`
`bit.bxor`
`bit.lshift`
`bit.rshift`
`bit.arshift`
`bit.rol`
`bit.ror`
`bit.bswap`

## `vector`
Luanti addition, most of it is unchanged, luacontroller doesn't have access to `vector.metatable`.
See luanti documentation to learn more about vectors.



"almost unchanged" means that it has been changed but the change is not noticeable to the user
