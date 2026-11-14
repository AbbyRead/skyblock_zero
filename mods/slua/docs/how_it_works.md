# How slua works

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
