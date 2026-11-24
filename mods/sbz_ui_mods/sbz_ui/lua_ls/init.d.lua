---@meta _

---@class sbz_ui
---@field categories_initialized boolean
---@field player_store table Namespaced per-player session state (shared/player_store.lua)
---@field initialize fun() Run the startup phases and `register_on_initialized` callbacks once; idempotent. Scheduled by init.lua
---@field is_ready fun(): boolean True once `initialize` has finished
