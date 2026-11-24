-- Registries and their register_* functions. Loaded before every file that registers something.

local DEFAULT_CRAFT_DISPLAY_SIZE = 3

-- Pages and tab buttons

---@type table<string, PageDef>
sbz_ui.pages = {}
---@type ButtonDef[]
sbz_ui.buttons = {}
sbz_ui.default = "craft"

---Name -> def index of `sbz_ui.buttons`, which stays an ordered array for display.
local button_by_name = {}

---Assert the fields present in a page def. `build` is only required when `complete`.
local function check_page(what, def, complete)
    assert(type(def) == "table", what .. ": def must be a table")
    if complete or def.build ~= nil then assert(type(def.build) == "function", what .. ": build must be a function") end
    assert(def.on_enter == nil or type(def.on_enter) == "function", what .. ": on_enter must be a function or nil")
    assert(def.on_leave == nil or type(def.on_leave) == "function", what .. ": on_leave must be a function or nil")
end

---Assert the fields present in a button def. `image` and `tooltip` (string or function) are only required when
---`complete`.
local function check_button(what, def, complete)
    assert(type(def) == "table", what .. ": def must be a table")
    if complete or def.image ~= nil then
        assert(
            type(def.image) == "string" or type(def.image) == "function",
            what .. ": image must be a string or function"
        )
    end
    if complete or def.tooltip ~= nil then
        assert(
            type(def.tooltip) == "string" or type(def.tooltip) == "function",
            what .. ": tooltip must be a string or function"
        )
    end
    assert(def.hide_lite == nil or type(def.hide_lite) == "boolean", what .. ": hide_lite must be a boolean or nil")
    assert(def.action == nil or type(def.action) == "function", what .. ": action must be a function or nil")
    assert(def.condition == nil or type(def.condition) == "function", what .. ": condition must be a function or nil")
end

---Registers an inventory page; asserts the name is unused and `def.build` is a function
---@param name string
---@param def PageDef
function sbz_ui.register_page(name, def)
    local what = "Cannot register page"
    assert(type(name) == "string", what .. ": name must be a string")
    what = what .. " '" .. name .. "'"
    check_page(what, def, true)
    assert(not sbz_ui.pages[name], what .. ": already registered (use sbz_ui.override_page)")
    sbz_ui.pages[name] = def
end

---Merges the supplied fields into an already registered page; asserts it exists and any fields are valid
---@param name string
---@param redef table
function sbz_ui.override_page(name, redef)
    local what = "Cannot override page"
    assert(type(name) == "string", what .. ": name must be a string")
    what = what .. " '" .. name .. "'"
    local def = assert(sbz_ui.pages[name], what .. ": not registered")
    check_page(what, redef, false)
    core.log("action", "[sbz_ui] Overriding page '" .. name .. "'")
    -- Merge in place so existing references to the def stay valid
    for key, value in pairs(redef) do
        def[key] = value
    end
end

---Registers a tab button; without `def.action`, a click opens the page of the same name. Asserts the name is unused
---@param name string
---@param def ButtonDef
function sbz_ui.register_button(name, def)
    local what = "Cannot register button"
    assert(type(name) == "string", what .. ": name must be a string")
    what = what .. " '" .. name .. "'"
    check_button(what, def, true)
    assert(not button_by_name[name], what .. ": already registered (use sbz_ui.override_button)")
    def.name = name
    button_by_name[name] = def
    table.insert(sbz_ui.buttons, def)
end

---Merges the supplied fields into an already registered button; asserts it exists and any fields are valid
---@param name string
---@param redef table
function sbz_ui.override_button(name, redef)
    local what = "Cannot override button"
    assert(type(name) == "string", what .. ": name must be a string")
    what = what .. " '" .. name .. "'"
    local def = assert(button_by_name[name], what .. ": not registered")
    check_button(what, redef, false)
    assert(redef.name == nil or redef.name == name, what .. ": name cannot be changed")
    core.log("action", "[sbz_ui] Overriding button '" .. name .. "'")
    for key, value in pairs(redef) do
        def[key] = value
    end
end

-- Settings screens

---Registered settings form tabs, in display order
---@type SettingsScreenDef[]
sbz_ui.settings_screens = {}

---Registers a tab; appended when `pos` is omitted
---@param def SettingsScreenDef
---@param pos? integer
function sbz_ui.register_player_settings_screen(def, pos)
    assert(type(def.name) == "string", "Cannot register settings screen: missing name or not string")
    assert(type(def.display_name) == "string", "Cannot register settings screen: missing display_name")
    assert(type(def.build) == "function", "Cannot register settings screen: missing build or not function")
    table.insert(sbz_ui.settings_screens, pos or (#sbz_ui.settings_screens + 1), def)
end

-- Craft types and crafting tools

---@type table<string, CraftTypeDef>
sbz_ui.registered_craft_types = {}
---Item name set of tools usable for each craft type
---@type table<string, table<string, boolean>>
sbz_ui.registered_crafting_tools = {}

local craft_type_defaults = {
    icon = "ui_craftguide_icon.png",
    width = DEFAULT_CRAFT_DISPLAY_SIZE,
    height = DEFAULT_CRAFT_DISPLAY_SIZE,
    uses_crafting_grid = false,
}

---Fills in defaults for an incomplete/unregistered craft type
---@param name string
---@param options sbz_ui.CraftTypeOptions
---@return CraftTypeDef
function sbz_ui.craft_type_defaults(name, options)
    if not options.description then options.description = name end
    setmetatable(options, { __index = craft_type_defaults })
    -- The metatable supplies the remaining required fields
    return options --[[@as CraftTypeDef]]
end

---Stores `options` itself (with defaults via metatable), so extra fields are kept.
---@param name string
---@param options sbz_ui.CraftTypeOptions
---@return CraftTypeDef def The stored definition.
function sbz_ui.register_craft_type(name, options)
    local def = sbz_ui.craft_type_defaults(name, options)
    assert(type(def.description) == "string")
    assert(type(def.icon) == "string")
    assert(type(def.width) == "number")
    assert(type(def.height) == "number")
    if def.dynamic_display_size then assert(type(def.dynamic_display_size) == "function") end

    sbz_ui.registered_craft_types[name] = def

    sbz_ui.registered_crafting_tools[name] = sbz_ui.registered_crafting_tools[name] or {}

    return def
end

---@param type_name string
---@param item_name string
function sbz_ui.register_crafting_tool(type_name, item_name)
    assert(type(type_name) == "string")
    assert(type(item_name) == "string")

    local tools = sbz_ui.registered_crafting_tools[type_name]
    if not tools then
        tools = {}
        sbz_ui.registered_crafting_tools[type_name] = tools
    end

    tools[item_name] = true
end

-- Crafting callbacks

---Run once, after recipes/categories finish building
---@type fun()[]
sbz_ui.initialized_callbacks = {}
---Run each time a craft is registered
---@type fun(item_name: string, craft: UiCraftRecipe)[]
sbz_ui.craft_registered_callbacks = {}

---@param callback fun()
function sbz_ui.register_on_initialized(callback)
    assert(type(callback) == "function")
    table.insert(sbz_ui.initialized_callbacks, callback)
end

---@param callback fun(item_name: string, craft: UiCraftRecipe)
function sbz_ui.register_on_craft_registered(callback)
    assert(type(callback) == "function")
    table.insert(sbz_ui.craft_registered_callbacks, callback)
end
