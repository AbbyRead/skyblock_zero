This is not a guide, and it is not an explanation of how slua works, this is API documentation.  
Slua has a common pattern of having `one_high_level_function`, that is made up of multiple lower level functions that you can use to recreate that `one_high_level_function`, and you may need to learn about those lower level functions.  
This API documentation may send you to other functions to avoid repeating itself.

All of this is also fully available in luanti's async environment.

# slua
- `slua = {}` - all slua functions will be in this table

# Env
- One of the more interesting parts of slua (in a bad way, you have to be really careful with this, more careful than in other methods of sandboxing)
- `slua.env = {}`
- This docs will often reference "environment configuration"/"`env_config`", it is a table like:
    ```lua
    env_config = {
        max_string_len = 64000, -- the functions in the environment need to know this, the sandbox can have strings that are longer than this, but most functions will refuse to work with them
        limit_function = slua.get_default_limit_function(8, "timeout"), -- this function should be re-made every time a sandbox starts, (it may not matter that much though)
    }
- `env = slua.env.init_environment(env, env_config)` - Adds the immutable `__slua` table to that environment
    - `env` - Can be a table or nil, gets modified
- `env = slua.env.basic_env(env, env_config)` - Adds basic functions to the environment, without any luanti functions
    - `env` - Can be a table or nil, gets modified
- `env = slua.env.add_luanti_utils(env, env_config)` - Adds luanti functions to the environment, things like `string.split` and `string.trim`, but also `core.get_us_time` and the vector library
    - `env` - Can be a table or nil, gets modified


# Sandbox
- `thread, syntax_errors = slua.create_sandbox(sandbox_options)`
    - `sandbox_options` a table like:
        ```lua
            {
                env = {}, -- An environment, must have __slua table defined
                code = "", -- The input code, may be anything, do not pass a result from `slua.default_compile to this`, as this function will do that already
                chunkname = "hello", -- Must be some string, the tl compiler really does not like if it's left nil. But you can try.
            }
        ```
    - `thread` - coroutine, will be nil if there are `syntax_errors`
        - Do not directly run this with `coroutine.resume`, because then the sandbox can access unsafe string functions through `(""):whatever()` syntax
        - Instead, run it with `slua.run_sandbox`
    - `syntax_errors` - May be a string (a syntax error coming from `loadstring`, or may be an array of teal syntax errors), or may be nil if there aren't any syntax errors
        ```lua
            syntax_error = {
                filename = "something.lua",
                msg = "syntax error", -- tl can often give you really undescriptive syntax errors
                x = 1,
                y = 1, -- But you get the exact position of where it happened
            }

            syntax_errors = { syntax_error, syntax_error, ... } -- or it can also be one string
        ```
- `ok, ... = slua.run_sandbox(co, env, ...)`
    - `co` - the coroutine you got from `slua.create_sandbox`
    - `env` - `env.string` gets used for string metatable sandboxing
    - `...` - arguments passed to the sandbox, `... = coroutine.yield()` on the sandbox side
    - Returns the same things as `coroutine.resume`


# Misc
- `returned_f = slua.make_safer(f, config, ignore_functions_in_arguments)`
    - Makes `returned_f` safer to put in a sandbox by:
        - Checking the length of all the string arguments, and making sure their combined length is less than `config.max_string_len`
        - Escapes string metatable sandboxing exclusively for `returned_f` (see the implications of that in `slua.escape_string_sandbox`
        - `returned_f` calls `config.limit_function()` before and after `f` executes
    - `config` - Meant to be the environment configuration
    - `ignore_functions_in_arguments` - if set to nil/false, `returned_f` will throw an error when it has a function in one of its arguments
        - See `slua.escape_string_sandbox` as to why this is a thing
- `f = slua.get_default_limit_function(time, message)`
    - Returns a function that will call `coroutine.yield(message)` after `time` has passed since the first call of it
    - time is in milliseconds
- `f = slua.escape_string_sandbox(f)`
    - returned function will escape any string metatable sandboxing that has been thrown at it
    - `f` must not call any sandbox-provided functions, unless it re-instates that string metatable sandboxing
    - but what does that actually mean:
        - Strings by default have a metatable, whose `__index` field points to `_G.string` (where `_G` is an unsandboxed environment)
            - This is used when you do `("%something"):format("s")` it is equivalent to `getmetatable("").__index.format("%something", "s")`
        - This can be a problem, because some functions in that aren't safe to put in a sandbox
        - So the string metatable's `__index` field gets changed to `sandboxed_env.string` instead
        - Problem now is, that your code now can't use those unsafe functions, and sandboxed code can modify them
        - To evade that problem, this function creates a new function that temporarily sets the string metatable's `__index` to the regular `string` table for itself, then sets it back to the sandboxed `string` table
        - (I hope this made sense, sorry, I am bad with words)

# tl
- `output_code, syntax_errors = slua.default_compile(code, chunkname)` - `slua.compile` but with default options
    - **This is the only tl-related function you need to know about, all of the 16 000+ lines in the tl compiler were added just for this**
    - `code` - tl code (most valid lua code should be valid tl code)
    - `chunkname` - The file name that shows up when there is a syntax error
    - `output_code` - lua code, may be nil if there are syntax errors
        - *Does not have to be syntactically valid, you should check if `loadstring()` complains*
    - `syntax_errors` is an array of
        ```lua
            syntax_error = {
                filename = "something.lua",
                msg = "syntax error", -- tl can often give you really undescriptive syntax errors
                x = 1,
                y = 1, -- But you get the exact position of where it happened
            }

            syntax_errors = { syntax_error, syntax_error, ... } -- or it can also be one string
        ```
    - Default sandbox options are:
        ```lua
        -- You can read up what these do in documentation for `slua.tl_api.generate`
        {
            preserve_ident = true,
            preserve_newlines = true,
            preserve_hashbang = false,
            sandbox_options = {
                banned_identifiers = { ["__slua"] = true },
                concat_function_name = "__slua.concat",
                before_loop_end = "__slua.limit_function()",
            }
        }
        ```
- `output_code, syntax_errors = slua.compile(code, sandbox_options, chunkname)`
    - `code` -  tl code
    - `sandbox_options` - See documentation for `slua.tl_api.generate`
    - `chunkname` - The file name that shows up when there is a syntax error, required
    - `output_code` - lua code, may be nil if there are syntax errors
        - **Syntax still might not be correct, you should check if `loadstring()` complains**
    - `syntax_errors` - See documentation for `slua.tl_api.parse`

## `tl_api`
- `slua.tl_api` - the `teal.api.v2` module, not all functions are documented here
- `ast, syntax_errors = slua.tl_api.parse(code, name)` - Parses `code` and gives you the `ast`, or `syntax_errors` if the code has them.
    - `code` - tl code (any valid lua code should be valid tl code)
    - `name` - If you want to parse lua code, the name is supposed to end with `.lua`, but this does not matter that much
    - `ast` - may be nil if there are syntax errors
    - `syntax_errors` is an array of
        ```lua
            syntax_error = {
                filename = "something.lua",
                msg = "syntax error", -- tl can often give you really undescriptive syntax errors
                x = 1,
                y = 1, -- But you get the exact position of where it happened
            }

            syntax_errors = { syntax_error, syntax_error, ... } -- or it can also be one string
        ```
- `code = slua.tl_api.generate(ast, "5.1", options)` - Generates code from the AST you got from `slua.tl_api.parse`
    - `options` is a table like
    ```lua
    {
        preserve_ident = true,
        preserve_newlines = true,
        preserve_hashbang = false, -- For those that don't know, this is a thing at the top of the file that tells linux how to run your script, see https://en.wikipedia.org/wiki/Shebang_%28Unix%29 but the TL;DR is that you should set this to false
        sandbox_options = { -- This is something that was added by slua, *it can be nil*
            -- For tables that you don't want the user to be able to shadow (like if you don't want `local __my_internal_table` to be a thing
            -- This will replace that identifier with `_not_allowed`
            -- The standard for an internal table in slua-type sandboxes is `__slua`
            banned_identifiers = { ["__slua"] = true },

            -- This option will replace concatenation (so like `x .. y`, but can be VASTLY more complicated)
            -- with your own function, so that for example `x .. y` may become `__slua.concat(x, y)`
            concat_function_name = "__slua.concat",

            --[[
            An expression to put at "loop points"
            Loop points are really anywhere, where something can loop infinitely, like while loops

            == EXAMPLE:==
            while true do
            end
            == Turns into:==
            while true do
            __slua.limit_function() end

            ==With the __slua.limit_function() actually just being this before_loop_end expression==

            == Functions place that expression at the beginning ==
            function x()
                if y then
                    x()
                elseif z then
                    return false
                end
            end
            ==Turns into==
            function x()
                __slua.limit_function() if y then
                    x()
                elseif z then
                    return false
                end
            end
            --]]
            before_loop_end = "__slua.limit_function()",
        }
    }
    ```

## `slua.tl`
- `slua.tl = { [module_name] = module }` - all modules of tl are in this table, you can use it like `lua_generator = slua.tl["teal.gen.lua_generator"]`, these modules are not documented here.
    - A module of interest may be `teal.gen.lua_compat`, if someone ports the functionality of this to slua's higher level functions (so stuff like `x // y` for integer division wouldn't syntax error) it would be welcome

