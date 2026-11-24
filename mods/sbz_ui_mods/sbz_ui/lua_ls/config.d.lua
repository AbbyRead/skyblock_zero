---@meta config

---Server flags read once at load.
---@class sbz_ui.Config
---@field enable_craft_organize boolean Show the pattern buttons (`sbz_ui_enable_craft_organize`, default true)
---@field enable_craft_rotate boolean Show the rotate buttons (`sbz_ui_enable_craft_rotate`, default true)
---@field enable_craft_clear boolean Show the grid clear button (`sbz_ui_enable_craft_clear`, default true)
---@field enable_craft_all boolean Show "Craft All" (`sbz_ui_enable_craft_all`, default true)
---@field enable_craftguide_craft boolean Show the craft buttons in the craft guide (`sbz_ui_enable_craftguide_craft`, default true)
---@field enable_craftguide_give boolean Show the give buttons in the craft guide (`sbz_ui_enable_craftguide_give`, default false)
---@field enable_clear_inventory boolean Show the Clear Inventory button (`sbz_ui_enable_clear_inventory`, default true)
---@field enable_trash_slot boolean Show the trash slot (`sbz_ui_enable_trash_slot`, default true)
---@field drop_equipment_on_death boolean Drop worn equipment with its storage contents where the player dies (`sbz_ui_drop_equipment_on_death`, default false)
---@field fullbright_enabled boolean Master switch for Fullbright; when false nobody can use it (`sbz_ui_fullbright_enabled`, default true)
---@field fullbright_require_server_or_creative boolean Only allow Fullbright in creative mode or with the `server` privilege (`sbz_ui_fullbright_require_server_or_creative`, default true)
---@field max_item_name_length number Longest wielded item name on the HUD; 0 or less means no limit (`sbz_ui_max_item_name_length`, default 80)

---@class sbz_ui
---@field config sbz_ui.Config
---@field trash_enabled boolean Whether the trash slot is on for everyone (`sbz_ui_trash`, default true)
