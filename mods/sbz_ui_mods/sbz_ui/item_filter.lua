-- Decides which items the browser lists: category, search text, hidden groups and sorting.

local GROUP_PREFIX = sbz_ui.GROUP_PREFIX
local GROUP_PREFIX_LEN = #GROUP_PREFIX
local TYPE_PREFIX = "type:"

--------------------------------------------------------------------------------
-- Item names and descriptions
--------------------------------------------------------------------------------

---Name part of an item's description: the short description, else the description's first line.
---Other mods append info lines to `description` (sbz_base), so the whole string is never "empty".
---@param def ItemDef
---@return string
local function item_title(def)
    local title = def.short_description
    if type(title) == "string" then return title end
    local desc = def.description
    return type(desc) == "string" and desc:match("^[^\n]*") or ""
end

---Whether the name is more than whitespace and formatting/translation escapes.
---@param def ItemDef|nil
---@return boolean
local function has_description(def)
    return def ~= nil and core.strip_escapes(item_title(def)):trim() ~= ""
end

---Description shown for an item; items without a name show their ID (only listed in "All Items"),
---keeping any info lines other mods appended below the empty name.
---@param name string
---@return string
function sbz_ui.get_item_description(name)
    local def = core.registered_items[name]
    if not def then return name end
    local desc = type(def.description) == "string" and def.description or ""
    if has_description(def) then return desc end
    local first, rest = desc:match("^([^\n]*)\n(.*)$")
    if rest and core.strip_escapes(first):trim() == "" and core.strip_escapes(rest):trim() ~= "" then
        return name .. "\n" .. rest
    end
    return name
end

---Whether an item definition should appear in the browser at all
---@param def ItemDef
---@return boolean
function sbz_ui.is_itemdef_listable(def)
    return (not def.groups.not_in_creative_inventory or def.groups.not_in_creative_inventory == 0)
        and has_description(def)
end

---Groups hidden by `hide_groups_ifempty`, each mapped to the one category that still shows it
---@type table<string, string>
sbz_ui.hidden_group_home = { sub_block = "sub_blocks" }

---@param player_name string
---@return string
local function player_lang(player_name)
    local info = core.get_player_information(player_name)
    return info and info.lang_code or ""
end

--------------------------------------------------------------------------------
-- Building the list
--------------------------------------------------------------------------------

---The pre-sorted list of names a category draws from.
---@param category string
---@return string[]
local function source_list(category)
    if category == "most" then return sbz_ui.items_list end
    if category == "all" then return sbz_ui.all_items_list end
    return sbz_ui.category_items_sorted[category] or {}
end

---Return a check that is false for items in a group the `hide_groups_ifempty` setting hides.
---Searching, or browsing "All Items", shows everything.
---@param player PlayerRef
---@param filter string
---@param category string
---@return fun(def: ItemDef): boolean
local function group_visibility_check(player, filter, category)
    if filter ~= "" or category == "all" then
        return function()
            return true
        end
    end

    local setting = sbz_ui.get_setting(player, "hide_groups_ifempty")
    local hidden_groups = {}
    for _, group in ipairs(string.split(type(setting) == "string" and setting or "", ",")) do
        hidden_groups[#hidden_groups + 1] = string.trim(group)
    end

    return function(def)
        for _, group in ipairs(hidden_groups) do
            local in_group = (def.groups[group] or 0) ~= 0
            -- The category that owns the group still lists it
            if in_group and sbz_ui.hidden_group_home[group] ~= category then return false end
        end
        return true
    end
end

-- Query matchers: each returns a function(name) -> truthy when the item matches the search text.

---"group:a,b" matches items that are in every listed group.
---@param lfilter string Lowercase query
---@return fun(name: string): boolean
local function group_matcher(lfilter)
    local groups = lfilter:sub(GROUP_PREFIX_LEN + 1):split(",")
    return function(name)
        local def = core.registered_items[name]
        if not def then return false end
        for _, group in ipairs(groups) do
            if (def.groups[group] or 0) == 0 then return false end
        end
        return true
    end
end

---"type:<craft type>" matches items that craft type produces, or burns in the case of fuel.
---Tools of the craft type are collected in the second return value so they can be listed first.
---@param type_name string
---@return fun(name: string): boolean matches
---@return string[] tools Filled while matching
local function craft_type_matcher(type_name)
    local producible = sbz_ui.items_by_craft_type[type_name] or {}
    local tool_set = sbz_ui.registered_crafting_tools[type_name] or {}
    local tools = {}
    local function matches(name)
        if tool_set[name] then
            tools[#tools + 1] = name
            return false
        end
        return producible[name] == true
    end
    return matches, tools
end

---Plain text matches the item name or description, in English or the player's language.
---@param player_name string
---@param lfilter string Lowercase query; empty matches everything
---@param is_shown fun(def: ItemDef): boolean
---@return fun(name: string): boolean
local function text_matcher(player_name, lfilter, is_shown)
    local lang = player_lang(player_name)
    return function(name)
        local def = core.registered_items[name]
        if not def or not is_shown(def) then return false end
        if lfilter == "" then return true end

        local desc = type(def.description) == "string" and def.description or ""
        return string.find(name:lower(), lfilter, 1, true)
            or string.find(core.strip_escapes(desc):lower(), lfilter, 1, true)
            or string.find(core.get_translated_string(lang, desc):lower(), lfilter, 1, true)
    end
end

---Order by browser weight, then by name: the translated description in A-Z mode, else the item name.
---@param player_name string
---@param names string[]
---@param sort_az boolean|nil
---@return string[] sorted
local function sort_names(player_name, names, sort_az)
    local lang = sort_az and player_lang(player_name)
    local weights = sbz_ui.item_sort_weight.browser

    local entries = {}
    for i, name in ipairs(names) do
        local key = name
        if sort_az then
            local def = core.registered_items[name]
            if has_description(def) then key = core.strip_escapes(core.get_translated_string(lang, def.description)) end
            key = key:lower()
        end
        entries[i] = { name = name, weight = weights[name] or 0, key = key }
    end

    table.sort(entries, function(a, b)
        if a.weight ~= b.weight then return a.weight < b.weight end
        if a.key ~= b.key then return a.key < b.key end
        return a.name < b.name
    end)

    local sorted = {}
    for i, entry in ipairs(entries) do
        sorted[i] = entry.name
    end
    return sorted
end

---Item names for the browser, sorted. May reset `ctx.category` when the player cannot see it.
---@param player PlayerRef
---@param ctx PlayerUIState
---@param filter string
---@return string[] items
local function build_filtered_items(player, ctx, filter)
    local player_name = player:get_player_name()
    local lfilter = filter:lower()

    local category = ctx.category or "most"
    if not sbz_ui.is_category_visible(category, player) then
        category = "most"
        ctx.category = category
    end

    local hide_uncraftable = sbz_ui.get_setting(player, "hide_uncraftable_items")
        and not core.is_creative_enabled(player_name)

    -- Pick how the search text is read
    local matches, tools_first
    if lfilter:sub(1, GROUP_PREFIX_LEN) == GROUP_PREFIX then
        matches = group_matcher(lfilter)
    elseif lfilter:sub(1, #TYPE_PREFIX) == TYPE_PREFIX then
        matches, tools_first = craft_type_matcher(lfilter:sub(#TYPE_PREFIX + 1))
    else
        matches = text_matcher(player_name, lfilter, group_visibility_check(player, filter, category))
    end

    local candidates = {}
    for _, name in ipairs(source_list(category)) do
        -- Items without a description (shaped-variant aliases and the like) are only listed in "All Items"
        local listable = category == "all" or has_description(core.registered_items[name])
        if listable and (not hide_uncraftable or sbz_ui.get_recipe_list(name) ~= nil) and matches(name) then
            candidates[#candidates + 1] = name
        end
    end

    local sorted = sort_names(player_name, candidates, ctx.sort_az)
    if not tools_first then return sorted end

    for _, name in ipairs(sorted) do
        tools_first[#tools_first + 1] = name
    end
    return tools_first
end

--------------------------------------------------------------------------------
-- Applying a filter to a player
--------------------------------------------------------------------------------

---@param player PlayerRef
---@param ctx PlayerUIState
---@param filter string
local function apply_filter(player, ctx, filter)
    ctx.items = build_filtered_items(player, ctx, filter)
    ctx.index = 1
    ctx.filter = filter
end

---Re-run the item filter and sort; call `refresh` afterwards to redraw.
---@param player PlayerRef|nil
---@param filter string
function sbz_ui.apply_filter(player, filter)
    if not player then return end
    apply_filter(player, sbz_ui.get_context(player), filter)
end

---Set the search filter across all categories; call from `on_event` and return true.
---@param player PlayerRef
---@param ctx PlayerUIState
---@param text string
function sbz_ui.set_filter(player, ctx, text)
    sbz_ui.play_click(player:get_player_name())
    ctx.category = "most"
    apply_filter(player, ctx, text)
    ctx.form.searchbox = text
end
