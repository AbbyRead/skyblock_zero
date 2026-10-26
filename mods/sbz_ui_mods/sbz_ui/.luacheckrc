-- Luanti runs LuaJIT.
std = "luajit"
max_line_length = false

-- Callbacks have fixed signatures, so unused arguments are expected.
unused_args = false

-- Written by this mod only.
globals = { "sbz_ui" }

read_globals = {
    -- Engine
    "core", "vector", "ItemStack", "dump", "dump2",

    -- Hard dependencies
    "flow", "flow_extras", "sbz_api",

    -- Optional dependencies (guarded by get_modpath / global_exists)
    "doors", "fakelib", "hb", "playersettings", "stamina", "update_hudbar_positions",

    -- Engine additions to the standard library
    string = { fields = { "split", "trim" } },
    table = { fields = { "copy", "indexof", "key_value_swap", "insert_all", "shuffle" } },
    math = { fields = { "round", "hypot", "sign", "factorial", "pi" } },
}

exclude_files = {
    "docs/**",
}

-- Type stubs for lua_ls only; never executed.
files["lua_ls/**"] = {
    ignore = { "." },
}
