---Category definitions, keyed by name
---@type table<string, RegisteredCategoryDef>
sbz_ui.registered_categories = {}
---Item name set belonging to each category
---@type table<string, table<string, boolean>>
sbz_ui.registered_category_items = {}
---Categories in display/sort order
---@type CategoryListEntry[]
sbz_ui.category_list = {}
---Sorted item name list per category
---@type table<string, string[]>
sbz_ui.category_items_sorted = {}

-- Set by category_rules.lua once categorization has run
sbz_ui.categories_initialized = false

-- Categories without an explicit index share this one and sort by name, after the ordered ones
-- (see category_defs.lua for the index of every built-in category).
local DEFAULT_CATEGORY_INDEX = 100

---------------------------------------------------------------------------
-- Shared helpers
---------------------------------------------------------------------------

---@param groups table<string, number>|nil Item groups; the engine always fills them in for registered items.
---@param name string
---@return boolean
function sbz_ui.has_group(groups, name)
    return groups ~= nil and (groups[name] or 0) ~= 0
end

---@param value string|string[]|nil
---@return string[]
function sbz_ui.as_list(value)
    if type(value) == "string" then return { value } end
    if type(value) == "table" then return value end
    return {}
end

local function warn_bad_item(item)
    core.log("warning", "[sbz_ui] Cannot register category item: " .. dump(item))
end

---------------------------------------------------------------------------
-- Category registry
---------------------------------------------------------------------------

---Rebuild `sbz_ui.category_list` from `sbz_ui.registered_categories`, sorted by index, then by name.
local function update_category_list()
    local category_list = {}
    for category, def in pairs(sbz_ui.registered_categories) do
        table.insert(category_list, {
            name = category,
            label = def.label or category,
            description = def.description or "",
            symbol = def.symbol,
            index = def.index or DEFAULT_CATEGORY_INDEX,
            condition = def.condition,
        })
    end
    table.sort(category_list, function(a, b)
        if a.index ~= b.index then return a.index < b.index end
        local a_name, b_name = a.name:lower(), b.name:lower()
        if a_name ~= b_name then return a_name < b_name end
        return a.name < b.name
    end)
    sbz_ui.category_list = category_list
end

---@param category_name string
local function ensure_category_exists(category_name)
    if not sbz_ui.registered_categories[category_name] then
        sbz_ui.registered_categories[category_name] = {
            symbol = "unknown_item.png",
            label = category_name,
        }
    end
    if not sbz_ui.registered_category_items[category_name] then sbz_ui.registered_category_items[category_name] = {} end
end

---@param category_name string
local function rebuild_category_sorted(category_name)
    local items = sbz_ui.registered_category_items[category_name]
    if not items then
        sbz_ui.category_items_sorted[category_name] = nil
        return
    end

    local list = {}
    for item_name in pairs(items) do
        list[#list + 1] = item_name
    end
    table.sort(list)
    sbz_ui.category_items_sorted[category_name] = list
end

---Rebuilds every entry in `category_items_sorted`
function sbz_ui.build_category_sorted_lists()
    for category_name in pairs(sbz_ui.registered_category_items) do
        rebuild_category_sorted(category_name)
    end
end

---@param category_name string
---@param key string
---@param value any
local function set_field(category_name, key, value)
    ensure_category_exists(category_name)
    sbz_ui.registered_categories[category_name][key] = value
    update_category_list()
end

---@param category_name string
---@param symbol string
function sbz_ui.set_category_symbol(category_name, symbol)
    set_field(category_name, "symbol", symbol)
end
---@param category_name string
---@param label string
function sbz_ui.set_category_label(category_name, label)
    set_field(category_name, "label", label)
end
---@param category_name string
---@param description string
function sbz_ui.set_category_description(category_name, description)
    set_field(category_name, "description", description)
end
---@param category_name string
---@param index number
function sbz_ui.set_category_index(category_name, index)
    set_field(category_name, "index", index)
end

local CONFIG_FIELDS = { "symbol", "label", "description", "index", "condition" }

---@param category_name string
---@param config CategoryDef|nil
function sbz_ui.register_category(category_name, config)
    config = config or {}
    ensure_category_exists(category_name)
    local def = sbz_ui.registered_categories[category_name]
    for _, key in ipairs(CONFIG_FIELDS) do
        if config[key] ~= nil then def[key] = config[key] end
    end
    update_category_list()
    if config.items then sbz_ui.add_category_items(category_name, config.items) end
end

---@param category_name string
function sbz_ui.remove_category(category_name)
    sbz_ui.registered_categories[category_name] = nil
    sbz_ui.registered_category_items[category_name] = nil
    sbz_ui.category_items_sorted[category_name] = nil
    update_category_list()
end

---------------------------------------------------------------------------
-- Visibility
---------------------------------------------------------------------------

---@param entry { condition: (fun(player: PlayerRef): boolean)|nil }
---@param player PlayerRef
---@return boolean
local function is_entry_visible(entry, player)
    if not entry.condition then return true end
    local ok, visible = pcall(entry.condition, player)
    return ok and visible and true or false
end

---Categories the player's category bar shows, in order.
---@param player PlayerRef
---@return table[] category_list
function sbz_ui.get_visible_categories(player)
    local visible = {}
    for _, entry in ipairs(sbz_ui.category_list) do
        if is_entry_visible(entry, player) then visible[#visible + 1] = entry end
    end
    return visible
end

---@param category_name string
---@param player PlayerRef
---@return boolean
function sbz_ui.is_category_visible(category_name, player)
    local def = sbz_ui.registered_categories[category_name]
    return def ~= nil and is_entry_visible(def, player)
end

---------------------------------------------------------------------------
-- Tags: manual placement of items into categories
---------------------------------------------------------------------------

---@type table<string, string[]>
sbz_ui.item_tags = {}

---Tag an item with one or more categories. Safe to call before the item is registered.
---@param name string
---@param categories string|string[]
function sbz_ui.tag_item(name, categories)
    local tags = sbz_ui.item_tags[name] or {}
    for _, category in ipairs(sbz_ui.as_list(categories)) do
        tags[#tags + 1] = category
    end
    sbz_ui.item_tags[name] = tags
end

---sbz_ui.tag_items({ ["some_mod:item"] = { "tools", "weird" } })
---
---A tag replaces the inferred categories for that item, so list
---every category the item should belong to.
---@param map table<string, string|string[]> item name -> categories
function sbz_ui.tag_items(map)
    for name, categories in pairs(map) do
        sbz_ui.tag_item(name, categories)
    end
end

---sbz_ui.tag_category("machines", { "some_mod:item" })
---
---Tag many items with the same category.
---@param category string
---@param names string[]
function sbz_ui.tag_category(category, names)
    for _, name in ipairs(names) do
        sbz_ui.tag_item(name, category)
    end
end

-- Prefer setting `ui_category = "..."` (string or list)
-- directly on an item definition.

---Before categorization runs this is a tag; afterwards it adds to the category directly.
---@param category_name string
---@param items string[]
function sbz_ui.add_category_items(category_name, items)
    ensure_category_exists(category_name)
    local direct = sbz_ui.categories_initialized
    local item_set = sbz_ui.registered_category_items[category_name]
    for _, item in ipairs(items) do
        if type(item) ~= "string" then
            warn_bad_item(item)
        elseif direct then
            item_set[item] = true
        else
            sbz_ui.tag_item(item, category_name)
        end
    end
    if direct then rebuild_category_sorted(category_name) end
end

---@param category_name string
---@param item string
function sbz_ui.add_category_item(category_name, item)
    sbz_ui.add_category_items(category_name, { item })
end

---@param category_name string
---@param item string
function sbz_ui.remove_category_item(category_name, item)
    local items = sbz_ui.registered_category_items[category_name]
    if not items then return end
    items[item] = nil
    rebuild_category_sorted(category_name)
end

---Every category containing `item`
---@param item string
---@return string[] categories
function sbz_ui.find_categories(item)
    local categories = {}
    for category, items in pairs(sbz_ui.registered_category_items) do
        if items[item] then table.insert(categories, category) end
    end
    return categories
end

---Returns an arbitrary one when the item is in several categories.
---@param item string
---@return string|nil
function sbz_ui.find_category(item)
    return sbz_ui.find_categories(item)[1]
end
