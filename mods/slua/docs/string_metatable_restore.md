# Restoring the string metatable in xpcall

Sandboxes get their own `string` library through the string metatable's `__index` (see `retain_string_sandbox` in [env.lua](../env.lua)). This note explains why the sandboxed `xpcall` has to restore it.

The string metatable needs to be set back to the sandboxed string library (often `env.string`), because a function that escapes the string sandbox could error in the middle of it being escaped, and `xpcall`/`pcall` could catch that error without the string sandbox being restored. So `xpcall` restores it.

## Example of code that could be buggy

```lua
local function func_that_is_in_environment()
    local sandboxed_string = getmetatable("").__index
    error("SOMETHING WENT WRONG!!! OH NO!!!!")
    getmetatable("").__index = sandboxed_string
    return 5
end
```

The sandbox could then do:

```lua
insecure_implementation_of_pcall(func_that_is_in_environment)
print(("a"):rep(9999999999999)) -- gets unsandboxed string.rep in the metatable
```

`pcall` has the same issue and is handled by `retain_string_sandbox`.
