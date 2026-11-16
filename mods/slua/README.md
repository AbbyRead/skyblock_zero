# slua

A library to help in sandboxing lua, by transpiling the source code (no this is not a joke) (yes, this is likely necessary).  
See [docs/guide.md](docs/guide.md) to get started.

Improvements to documentation and code are welcome!

## Problems that this library solves
- Reliable string concatenation limiting (see <https://github.com/minetest-mods/mesecons/issues/516>)
- Limiting sandbox execution time without using debug hooks
    - Allows for keeping JIT compilation enabled
    - In sandboxes inside coroutines, you might want to automatically yield when the sandbox is using too much time instead of throwing an error, but you cannot yield in debug hooks

## Projects that use this library
- [Skyblock Zero's luacontrollers](https://codeberg.org/skyblock_zero/skyblock_zero/src/branch/master/mods/sbz_luacontroller)

## Can you trust this?
Well, the worst thing that could happen is likely the server freezing or crashing due to a flaw. (Unless someone finds a vulnerability with `setfenv` or JIT compilation if that is enabled)  
Not much different than mesecons luacontrollers i think.

Known flaws:
- There is nothing to help you with memory limiting <https://codeberg.org/skyblock_zero/skyblock_zero/issues/53>

Bad things:
- slua isn't widely used ("nobody other than the author of the library uses or understands this"), so it isn't tested by players
- slua doesn't have much code testing

## Dependencies

None. The teal (`tl`) compiler is bundled in `tl/`.

## Usage

```lua
local env_config = {
    max_string_len = 64000,
    limit_function = slua.get_default_limit_function(8, "timeout"),
}
local env = slua.env.init_environment({}, env_config)
slua.env.basic_env(env, env_config)

local co, err = slua.create_sandbox { env = env, code = "return 1 + 1" }
if co then
    print(slua.run_sandbox(co, env))
end
```

See [docs/guide.md](docs/guide.md) for what `env_config` means.

## Documentation

- [docs/guide.md](docs/guide.md) - how to set up a sandbox and environment
- [API.md](API.md) - API reference
- [docs/how_it_works.md](docs/how_it_works.md) - how the source transformation works
- [docs/env_docs.md](docs/env_docs.md) - functions in the default environments
- [docs/security.md](docs/security.md) - reporting vulnerabilities, sandbox risks
- [docs/string_metatable_restore.md](docs/string_metatable_restore.md) - why xpcall restores the string metatable
- [docs/modifications_to_tl.md](docs/modifications_to_tl.md) - changes made to `tl`
- [tests/README.md](tests/README.md) - running the tests
- [COPYRIGHT.md](COPYRIGHT.md) - fork and license details

This is a hard fork of [slua](https://codeberg.org/skyblock_zero/slua), used in Skyblock Zero.
