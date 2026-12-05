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

---Registration counter shared by buttons and button providers, so ties in `order` keep registration order across
---both. Kept in a weak table so the defs themselves (which become gui.ImageButton defs) stay free of it.
local registration_seq = 0
local seq_of = setmetatable({}, { __mode = "k" })

local function next_seq()
    registration_seq = registration_seq + 1
    return registration_seq
end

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
    seq_of[def] = next_seq()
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
        seq_of[def] = next_seq() -- Last among the buttons with the same order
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


-- Button providers: tab buttons that depend on the player

---@type table<string, ButtonProviderDef>
local provider_by_name = {}
---Providers in registration order
---@type ButtonProviderDef[]
local provider_list = {}

local warned = {}

---Log a problem once per key; providers run on every redraw
---@param key string
---@param message string
local function warn_once(key, message)
    if warned[key] then return end
    warned[key] = true
    core.log("warning", "[sbz_ui] " .. message)
end

---Registers a button provider: a function that lists tab buttons for one player, called each time the tab strip is
---built. Use it for buttons that come and go with the player's state, such as one button per item in an inventory
---(`register_button` + `condition` needs the buttons known in advance). The provider's buttons are ordered with the
---registered ones by `order`; ties keep registration order, and a provider's buttons keep their list order. Asserts the
---name is unused and `def.buttons` is a function
---@param name string
---@param def ButtonProviderDef
function sbz_ui.register_button_provider(name, def)
    local what = "Cannot register button provider"
    assert(type(name) == "string", what .. ": name must be a string")
    what = what .. " '" .. name .. "'"
    assert(type(def) == "table", what .. ": def must be a table")
    assert(type(def.buttons) == "function", what .. ": buttons must be a function")
    assert(
        def.order == nil or (type(def.order) == "number" and def.order == def.order),
        what .. ": order must be a number or nil"
    )
    assert(def.hide_lite == nil or type(def.hide_lite) == "boolean", what .. ": hide_lite must be a boolean or nil")
    assert(not provider_by_name[name], what .. ": already registered")
    def.name = name
    def.order = def.order or sbz_ui.button_order.default
    seq_of[def] = next_seq()
    provider_by_name[name] = def
    provider_list[#provider_list + 1] = def
end

---Run a provider for one player and return copies of its valid buttons. A provider that errors, or a button that is
---invalid or whose name is already taken, is skipped with one warning instead of breaking the inventory window.
---@param player PlayerRef
---@param provider ButtonProviderDef
---@param seen? table<string, true> Names already listed in this pass; updated
---@return ButtonDef[]
local function expand_provider(player, provider, seen)
    seen = seen or {}
    local ok, list = pcall(provider.buttons, player)
    if not ok then
        warn_once(provider.name .. ":error:" .. tostring(list), ("Button provider '%s' failed: %s"):format(provider.name, tostring(list)))
        return {}
    end
    if type(list) ~= "table" then
        if list ~= nil then
            warn_once(provider.name .. ":type", ("Button provider '%s' must return a list of buttons"):format(provider.name))
        end
        return {}
    end

    local defs = {}
    for _, def in ipairs(list) do
        local dname = type(def) == "table" and def.name or "?"
        local what = ("Button provider '%s' button '%s'"):format(provider.name, tostring(dname))
        local valid, err = pcall(function()
            check_button(what, def, true)
            assert(type(def.name) == "string", what .. ": name must be a string")
            assert(not button_by_name[def.name], what .. ": name is used by a registered button")
            assert(not seen[def.name], what .. ": duplicate name")
        end)
        if valid then
            seen[def.name] = true
            -- The provider may hand out shared tables; never write into them
            local copy = {}
            for key, value in pairs(def) do
                copy[key] = value
            end
            copy.provider = provider.name
            copy.order = copy.order or provider.order
            if copy.hide_lite == nil then copy.hide_lite = provider.hide_lite end
            defs[#defs + 1] = copy
        else
            warn_once(provider.name .. ":" .. tostring(dname) .. ":" .. tostring(err), tostring(err))
        end
    end
    return defs
end

---Every tab button one player can currently see listed, in strip order: registered buttons plus the buttons of all
---providers, sorted by `order` and then registration order. `condition` and `hide_lite` are not applied here. Treat
---the result as read-only: with no providers registered it is `sbz_ui.buttons` itself
---@param player PlayerRef
---@return ButtonDef[]
function sbz_ui.get_buttons(player)
    if #provider_list == 0 then return sbz_ui.buttons end

    local entries = {}
    for _, def in ipairs(sbz_ui.buttons) do
        entries[#entries + 1] = { def = def, order = def.order, seq = seq_of[def], sub = 0 }
    end
    local seen = {}
    for _, provider in ipairs(provider_list) do
        for index, def in ipairs(expand_provider(player, provider, seen)) do
            entries[#entries + 1] = { def = def, order = def.order, seq = seq_of[provider], sub = index }
        end
    end
    table.sort(entries, function(a, b)
        if a.order ~= b.order then return a.order < b.order end
        if a.seq ~= b.seq then return a.seq < b.seq end
        return a.sub < b.sub
    end)

    local buttons = {}
    for index, entry in ipairs(entries) do
        buttons[index] = entry.def
    end
    return buttons
end

---The def a provider lists for a player right now under `button_name`, or nil when it no longer lists it. Used to
---re-check a click on a button that was drawn earlier
---@param player PlayerRef
---@param provider_name string
---@param button_name string
---@return ButtonDef?
function sbz_ui.get_provider_button(player, provider_name, button_name)
    local provider = provider_by_name[provider_name]
    if not provider then return nil end
    for _, def in ipairs(expand_provider(player, provider)) do
        if def.name == button_name then return def end
    end
end

