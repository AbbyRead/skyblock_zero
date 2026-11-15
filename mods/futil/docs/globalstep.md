# Globalstep

Usage notes for `futil.register_globalstep` (`minetest/globalstep.lua`), moved here from the header comment of that file. The `def` fields are also summarized in [API.md](../API.md).

## Fixed period, no catchup

Execute the globalstep after the specified period. The actual amount of time elapsed is passed to the function, and will always be greater than or equal to the length of the period.

```lua
futil.register_globalstep({
    period = 1,
    func = function(elapsed) end,
})
```

## `catchup = "single"`

Execute the globalstep after the specified period. If more time has elapsed than the period specified, the remainder will be counted against the next cycle, allowing the execution to "catch up". The expected time between executions will tend towards the specified period. **IMPORTANT**: do not specify a period which is less than the length of the dedicated server step.

```lua
futil.register_globalstep({
    period = 1,
    catchup = "single",
    func = function(period) end,
})
```

## `catchup = "full"`

Execute the globalstep after the specified period. If more time has elapsed than the period specified, the callback will be executed repeatedly until the elapsed time is less than the period, and the remainder will still be counted against the next cycle.

```lua
futil.register_globalstep({
    period = 1,
    catchup = "full",
    func = function(period) end,
})
```

## No period

This is just a light wrapper over a normal globalstep callback, and is only provided for completeness.

```lua
futil.register_globalstep({
    func = function(dtime) end,
})
```
