-- Server flags from minetest.conf (docs/SETTINGS.md). tools/settings_doc_check.py covers doc sync too.

local lfs = require("lfs")

---Setting key -> config field and default, for every flag sbz_ui.config holds.
local FLAGS = {
    { key = "sbz_ui_enable_craft_organize", field = "enable_craft_organize", default = true },
    { key = "sbz_ui_enable_craft_rotate", field = "enable_craft_rotate", default = true },
    { key = "sbz_ui_enable_craft_clear", field = "enable_craft_clear", default = true },
    { key = "sbz_ui_enable_craft_all", field = "enable_craft_all", default = true },
    { key = "sbz_ui_enable_craftguide_craft", field = "enable_craftguide_craft", default = true },
    { key = "sbz_ui_enable_craftguide_give", field = "enable_craftguide_give", default = false },
    { key = "sbz_ui_enable_clear_inventory", field = "enable_clear_inventory", default = true },
    { key = "sbz_ui_enable_trash_slot", field = "enable_trash_slot", default = true },
    { key = "sbz_ui_drop_equipment_on_death", field = "drop_equipment_on_death", default = false },
    { key = "sbz_ui_fullbright_enabled", field = "fullbright_enabled", default = true },
    { key = "sbz_ui_fullbright_require_server_or_creative", field = "fullbright_require_server_or_creative", default = true },
    { key = "sbz_ui_enable_home_set_go_buttons", field = "enable_home_set_go_buttons", default = false },
    { key = "sbz_ui_require_creative_home_set_go", field = "require_creative_home_set_go", default = false },
}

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

    for _, flag in ipairs(FLAGS) do
        it(flag.key .. " defaults to " .. tostring(flag.default) .. " and can be flipped", function()
            sbz_env.load()
            assert.equal(flag.default, sbz_ui.config[flag.field])

            sbz_env.load { settings = { [flag.key] = not flag.default } }
            assert.equal(not flag.default, sbz_ui.config[flag.field])
        end)
    end

    it("falls back to 80 when sbz_ui_max_item_name_length is not a number", function()
        sbz_env.load { settings = { sbz_ui_max_item_name_length = "long" } }

        assert.equal(80, sbz_ui.config.max_item_name_length)
    end)

    it("accepts 0 or less for no limit", function()
        sbz_env.load { settings = { sbz_ui_max_item_name_length = 0 } }

        assert.equal(0, sbz_ui.config.max_item_name_length)
    end)

    describe("per-player overrides", function()
        it("lets the player's hide_disabled_buttons beat the server value", function()
            local env = sbz_env.load { settings = { sbz_ui_hide_disabled_buttons = true } }
            local player = env.add_player("alice")
            assert.is_true(sbz_ui.get_setting(player, "hide_disabled_buttons"))

            sbz_ui.set_setting(player, "hide_disabled_buttons", false)

            assert.is_false(sbz_ui.get_setting(player, "hide_disabled_buttons"))
            assert.is_true(sbz_ui.get_setting(nil, "hide_disabled_buttons")) -- server value stays
        end)

        it("lets the player's hide_uncraftable_items beat the server value", function()
            local env = sbz_env.load { settings = { sbz_ui_hide_uncraftable_items = true } }
            local player = env.add_player("alice")
            local other = env.add_player("bob")

            sbz_ui.set_setting(player, "hide_uncraftable_items", false)

            assert.is_false(sbz_ui.get_setting(player, "hide_uncraftable_items"))
            assert.is_true(sbz_ui.get_setting(other, "hide_uncraftable_items"))
        end)
    end)

    describe("docs/SETTINGS.md", function()
        ---Keys the code reads with core.settings:get*("sbz_ui_...").
        local function keys_read()
            local read = {}
            local function scan(dir)
                for entry in lfs.dir(dir) do
                    local path = dir .. "/" .. entry
                    if entry:sub(1, 1) ~= "." then
                        if lfs.attributes(path, "mode") == "directory" then
                            scan(path)
                        elseif entry:match("%.lua$") then
                            local text = assert(io.open(path)):read("*a"):gsub("%-%-[^\n]*", "")
                            for key in text:gmatch('core%.settings:get[%w_]*%(%s*"(sbz_ui_[%w_]+)"') do
                                read[key] = true
                            end
                        end
                    end
                end
            end
            scan(sbz_env.root .. "/src")
            return read
        end

        ---Documented keys and their default text.
        local function keys_documented()
            local documented = {}
            for line in assert(io.open(sbz_env.root .. "/docs/SETTINGS.md")):lines() do
                local key, default = line:match("^|%s*`(sbz_ui_[%w_]+)`%s*|%s*`([^`]*)`")
                if key then documented[key] = default end
            end
            return documented
        end

        local function sorted_keys(set)
            local list = {}
            for key in pairs(set) do
                list[#list + 1] = key
            end
            table.sort(list)
            return list
        end

        it("documents every setting the code reads", function()
            assert.is_true(#sorted_keys(keys_read()) >= 15) -- guards against a scan that finds nothing
            local documented = keys_documented()
            local missing = {}
            for _, key in ipairs(sorted_keys(keys_read())) do
                if documented[key] == nil then missing[#missing + 1] = key end
            end

            assert.same({}, missing)
        end)

        it("only documents settings the code reads", function()
            local read = keys_read()
            local stale = {}
            for _, key in ipairs(sorted_keys(keys_documented())) do
                if not read[key] then stale[#stale + 1] = key end
            end

            assert.same({}, stale)
        end)

        it("lists the defaults the code uses", function()
            sbz_env.load()
            local wrong = {}
            for _, key in ipairs(sorted_keys(keys_documented())) do
                local name = key:sub(#"sbz_ui_" + 1)
                local actual = sbz_ui.config[name]
                if actual == nil then actual = sbz_ui.get_setting(nil, name) end
                local documented = keys_documented()[key]
                if tostring(actual) ~= documented then
                    wrong[#wrong + 1] = ("%s: docs %s, code %s"):format(key, documented, tostring(actual))
                end
            end

            assert.same({}, wrong)
        end)
    end)
end)
