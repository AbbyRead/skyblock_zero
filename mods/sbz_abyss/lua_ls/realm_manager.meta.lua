---@meta

---A pending realm timer, persisted in mod storage.
---@class sbz_abyss.Timer
---@field name string Registered timer name.
---@field length number Game time (seconds) at which it fires.
---@field args table Packed arguments; `_n` holds the count.

---Persisted timers by id. Also stores the last allocated id under the `id` key.
---@class sbz_abyss.ActiveTimers
---@field id? integer
---@field [integer] sbz_abyss.Timer
