# slua

A library to help in sandboxing lua, by transpiling the source code (no this is not a joke) (yes, this is likely neccessary).  
See [docs/guide.md] to get started if you want to

Improvements to documentation and code are welcome!

## Problems that this library solves
- Reliable string concatination limiting (see <https://github.com/minetest-mods/mesecons/issues/516>)
- Limiting sandbox execution time without using debug hooks
    - Allows for keeping JIT compilation enabled
    - In sandboxes inside coroutines, you might want to automatically yield when the sandbox is using too much time instead of throwing an error, but you cannot yield in debug hooks

## Projects that use this library
- [Skyblock Zero's luacontrollers](https://codeberg.org/skyblock_zero/skyblock_zero/src/branch/master/mods/sbz_luacontroller)

## Can you trust this?
Well, the worst thing that could happen is likely the server freezing or crashing due to a flaw. (Unless someone finds a vurnability with `setfenv` or JIT compilation if that is enabled)  
Not much different than mesecons luacontrollers i think.

Known flaws:
- There is nothing to help you with memory limiting <https://codeberg.org/skyblock_zero/skyblock_zero/issues/53>

Bad things:
- slua isn't widely used ("nobody other than the author of the library uses or understands this"), so it isn't tested by players
- slua doesn't have much code testing

## How does it solve those problems

It modifies the lua code that is about to get sandboxed. I don't think there is a better solution to this problem than doing that.  
You can try :D i would love if you did!

Slua will:
- replace concatination expressions like `x .. y` with `__slua.concat(x, y)`
- add a function before loop points
    ```lua
    while true do
        
    end
    ```
    Would turn into
    ```lua
    while true do

    __slua.limiting_function() end
    ```
- not allow you to shadow a name (to not allow `__slua.limiting_function()` to be something else, yes this is needed)
    ```lua
        local __slua = {} -- This table should also be immutable when made as a global, so _G["__slu".."a"] = {} would throw an error at runtime
        local function f(__slua) end
    ```
    Would turn into
    ```lua
        local _not_allowed = {} -- It cannot make a syntax error in the code generation stage, so it just does this instead... yeah i know... not optimal... but it's okay!
        local function f(_not_allowed) end
    ```

Slua does this by using a slightly modified version of the `tl` (compiler for the `teal` language).
When you are writing code to be sandboxed to slua, you are technically writing [teal code](https://teal-language.org), but almsost all valid lua code should be valid teal code, so you don't have to think about it.

If you think modifying syntax is not an ideal solution, then you would be correct.  
The original plan with this was to run lua inside lua but i realised i didn't have to.
