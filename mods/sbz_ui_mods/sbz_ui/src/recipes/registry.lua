-- Recipe-domain registries: craft types, crafting tools and the craft-registered listeners.

local DEFAULT_CRAFT_DISPLAY_SIZE = 3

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

-- Craft listeners

---Run each time a craft is registered
---@type fun(item_name: string, craft: UiCraftRecipe)[]
sbz_ui.craft_registered_callbacks = {}

---@param callback fun(item_name: string, craft: UiCraftRecipe)
function sbz_ui.register_on_craft_registered(callback)
    assert(type(callback) == "function")
    table.insert(sbz_ui.craft_registered_callbacks, callback)
end
