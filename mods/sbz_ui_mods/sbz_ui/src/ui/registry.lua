-- Presentation registries: inventory pages, tab buttons and Player Settings screens.

-- Pages and tab buttons

---@type table<string, PageDef>
sbz_ui.pages = {}
---Tab buttons in display order (ascending `order`; equal orders keep registration order)
---@type ButtonDef[]
sbz_ui.buttons = {}
sbz_ui.default = "crafting_grid"

---Sort key of the built-in tab buttons. The gaps leave room for other mods' buttons, and
---`default` is the key of a button registered without `order`.
sbz_ui.button_order = {
    crafting_grid = 10,
    recipe_page = 20,
    home_pos_set = 30,
    home_pos_go = 40,
    fullbright = 50,
    player_settings = 60,
    equipment = 70,
    waypoints = 80,
    clear_inventory = 90,
    default = 100,
    to_core = math.huge, -- Always last
}

---Name -> def index of `sbz_ui.buttons`, which stays an ordered array for display.
local button_by_name = {}

---Insert a button after every button whose `order` is lower or equal.
---@param def ButtonDef
local function insert_button(def)
    local position = #sbz_ui.buttons + 1
    while position > 1 and sbz_ui.buttons[position - 1].order > def.order do
        position = position - 1
    end
    table.insert(sbz_ui.buttons, position, def)
end

---Assert the fields present in a page def. `build` is only required when `complete`.
local function check_page(what, def, complete)
    assert(type(def) == "table", what .. ": def must be a table")
    if complete or def.build ~= nil then assert(type(def.build) == "function", what .. ": build must be a function") end
    assert(def.on_enter == nil or type(def.on_enter) == "function", what .. ": on_enter must be a function or nil")
    assert(def.on_leave == nil or type(def.on_leave) == "function", what .. ": on_leave must be a function or nil")
end

-- Names of the old wrapper fields, mapped to their gui.ImageButton equivalents
local RENAMED_BUTTON_FIELDS = { image = "texture_name", action = "on_event" }

---Assert the fields present in a button def. `texture_name` and `tooltip` (string or function) are only required when
---`complete`.
local function check_button(what, def, complete)
    assert(type(def) == "table", what .. ": def must be a table")
    for old, new in pairs(RENAMED_BUTTON_FIELDS) do
        assert(def[old] == nil, what .. ": `" .. old .. "` was renamed to `" .. new .. "`")
    end
    if complete or def.texture_name ~= nil then
        assert(
            type(def.texture_name) == "string" or type(def.texture_name) == "function",
            what .. ": texture_name must be a string or function"
        )
    end
    if complete or def.tooltip ~= nil then
        assert(
            type(def.tooltip) == "string" or type(def.tooltip) == "function",
            what .. ": tooltip must be a string or function"
        )
    end
    assert(def.hide_lite == nil or type(def.hide_lite) == "boolean", what .. ": hide_lite must be a boolean or nil")
    -- NaN is the only number not equal to itself; it would break the sorted insert
    assert(
        def.order == nil or (type(def.order) == "number" and def.order == def.order),
        what .. ": order must be a number or nil"
    )
    assert(def.on_event == nil or type(def.on_event) == "function", what .. ": on_event must be a function or nil")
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

---Registers a tab button. `def` holds `gui.ImageButton` fields; without `def.on_event`, a click opens the page of
---the same name. `def.order` sets its place in the strip (default `sbz_ui.button_order.default`). Asserts the name is
---unused
---@param name string
---@param def ButtonDef
function sbz_ui.register_button(name, def)
    local what = "Cannot register button"
    assert(type(name) == "string", what .. ": name must be a string")
    what = what .. " '" .. name .. "'"
    check_button(what, def, true)
    assert(not button_by_name[name], what .. ": already registered (use sbz_ui.override_button)")
    def.name = name
    def.order = def.order or sbz_ui.button_order.default
    button_by_name[name] = def
    insert_button(def)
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
    if redef.order ~= nil then
        table.remove(sbz_ui.buttons, table.indexof(sbz_ui.buttons, def))
        insert_button(def)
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
