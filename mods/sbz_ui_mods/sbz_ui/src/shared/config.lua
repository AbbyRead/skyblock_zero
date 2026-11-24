-- Server flags from minetest.conf, read once at load (a change needs a restart).
-- Keep defaults equal to docs/SETTINGS.md (tools/settings_doc_check.py compares the keys).
--
-- Not here: settings a player can override. inventory/settings.lua holds their server defaults.

local DEFAULT_MAX_ITEM_NAME_LENGTH = 80

sbz_ui.config = {
    enable_craft_organize = core.settings:get_bool("sbz_ui_enable_craft_organize", true),
    enable_craft_rotate = core.settings:get_bool("sbz_ui_enable_craft_rotate", true),
    enable_craft_clear = core.settings:get_bool("sbz_ui_enable_craft_clear", true),
    enable_craft_all = core.settings:get_bool("sbz_ui_enable_craft_all", true),
    enable_craftguide_craft = core.settings:get_bool("sbz_ui_enable_craftguide_craft", true),
    enable_craftguide_give = core.settings:get_bool("sbz_ui_enable_craftguide_give", false),
    enable_clear_inventory = core.settings:get_bool("sbz_ui_enable_clear_inventory", true),
    enable_trash_slot = core.settings:get_bool("sbz_ui_enable_trash_slot", true),
    drop_equipment_on_death = core.settings:get_bool("sbz_ui_drop_equipment_on_death", false),
    fullbright_enabled = core.settings:get_bool("sbz_ui_fullbright_enabled", true),
    fullbright_require_server_or_creative = core.settings:get_bool("sbz_ui_fullbright_require_server_or_creative", true),
    enable_home_set_go_buttons = core.settings:get_bool("sbz_ui_enable_home_set_go_buttons", false),
    require_creative_home_set_go = core.settings:get_bool("sbz_ui_require_creative_home_set_go", false),
    max_item_name_length = tonumber(core.settings:get("sbz_ui_max_item_name_length")) or DEFAULT_MAX_ITEM_NAME_LENGTH,
}
