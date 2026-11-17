fmod.check_version({ year = 2023, month = 7, day = 14 }) -- async dofile

---@class futil: fmod.instance
futil = fmod.create()

futil.dofile("util", "init")
futil.dofile("data_structures", "init") -- depends on util
futil.dofile("minetest", "init") -- depends on util and data_structures

---@diagnostic disable-next-line: undefined-global
if INIT == "game" then futil.async_dofile("init") end
