-- Server flags from minetest.conf (docs/SETTINGS.md). tools/settings_doc_check.py covers doc sync.

describe("server configuration", function()
    it("uses the documented defaults", function()
        sbz_env.load()
        local config = sbz_ui.config

        assert.is_true(config.enable_trash_slot)
        assert.is_true(config.enable_craft_all)
        assert.is_true(config.enable_craft_organize)
        assert.is_false(config.enable_craftguide_give)
        assert.is_false(config.drop_equipment_on_death)
        assert.equal(80, config.max_item_name_length)
    end)

    it("reads overrides from the settings", function()
        sbz_env.load {
            settings = {
                sbz_ui_enable_trash_slot = false,
                sbz_ui_enable_craft_all = false,
                sbz_ui_enable_craftguide_give = true,
                sbz_ui_max_item_name_length = 12,
            },
        }
        local config = sbz_ui.config

        assert.is_false(config.enable_trash_slot)
        assert.is_false(config.enable_craft_all)
        assert.is_true(config.enable_craftguide_give)
        assert.equal(12, config.max_item_name_length)
    end)

    pending("TODO: per-player settings (hide_disabled_buttons, hide_uncraftable_items) override server values")
    pending("TODO: a non-numeric sbz_ui_max_item_name_length falls back to 80")
end)
