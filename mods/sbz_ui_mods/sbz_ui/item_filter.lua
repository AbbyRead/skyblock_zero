local strip_escapes = sbz_ui.strip_escapes
local GROUP_PREFIX = sbz_ui.GROUP_PREFIX
local GROUP_PREFIX_LEN = #GROUP_PREFIX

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
    return def ~= nil and strip_escapes(item_title(def)):trim() ~= ""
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
    if rest and strip_escapes(first):trim() == "" and strip_escapes(rest):trim() ~= "" then
        return name .. "\n" .. rest
    end
    return name
end

-- Groups hidden by the `hide_groups_ifempty` setting, mapped to the one category that still shows them
---Groups hidden by `hide_groups_ifempty`, each mapped to the one category that still shows it
---@type table<string, string>
sbz_ui.hidden_group_home = { sub_block = "sub_blocks" }

---@param player PlayerRef
---@param ctx PlayerUIState
---@param filter string
---@return string[] filtered_items
local function build_filtered_items(player, ctx, filter)
    local player_name = player:get_player_name()

    ---@type fun(name: string): UiCraftRecipe[]|boolean
    local function fprefilter(_)
        return true
    end

    if
        sbz_ui.get_setting(core.get_player_by_name(player_name), "hide_uncraftable_items")
        and not core.is_creative_enabled(player_name)
    then
        fprefilter = function(name)
            return sbz_ui.get_recipe_list(name) ~= nil
        end
    end

    local category = ctx.category or "most"
    if not sbz_ui.is_category_visible(category, player) then
        category = "most"
        ctx.category = category
    end

    ---@type fun(def: ItemDef): boolean
    local function fgroupfilter(_)
        return true
    end

    local hidden_groups = sbz_ui.get_setting(core.get_player_by_name(player_name), "hide_groups_ifempty")
    local blacklist_groups = string.split(type(hidden_groups) == "string" and hidden_groups or "", ",")
    if #blacklist_groups > 0 then
        for i, group in ipairs(blacklist_groups) do
            blacklist_groups[i] = string.trim(group)
        end

        function fgroupfilter(def)
            if #filter > 0 or category == "all" then return true end
            for _, group in ipairs(blacklist_groups) do
                local hidden = (def.groups[group] or 0) ~= 0 and sbz_ui.hidden_group_home[group] ~= category
                if hidden then return false end
            end
            return true
        end
    end

    local registered_items = core.registered_items
    local lfilter = string.lower(filter)
    ---@type fun(name: string): boolean|number|nil
    local ffilter
    ---@type fun(items: string[]): string[]
    local function fsort(t)
        return t
    end

    if lfilter:sub(1, GROUP_PREFIX_LEN) == GROUP_PREFIX then
        local groups = lfilter:sub(GROUP_PREFIX_LEN + 1):split(",")
        function ffilter(name)
            local def = registered_items[name]
            if not def then return false end
            for _, group in ipairs(groups) do
                if (def.groups[group] or 0) == 0 then return false end
            end
            return true
        end
    elseif lfilter:sub(1, 5) == "type:" then
        local type_name = lfilter:sub(6)
        local indexed_items = sbz_ui.items_by_craft_type[type_name] or {}

        local tools = sbz_ui.registered_crafting_tools[type_name] or {}
        local tools_flat = {}

        function ffilter(name)
            if tools[name] then
                table.insert(tools_flat, name)
                return false
            end
            return indexed_items[name] == true
        end

        function fsort(items)
            for _, v in ipairs(items) do
                tools_flat[#tools_flat + 1] = v
            end
            return tools_flat
        end
    else
        local player_info = core.get_player_information(player_name)
        local lang = player_info and player_info.lang_code or ""

        function ffilter(name)
            local def = registered_items[name]
            if not def or not fgroupfilter(def) then return false end
            if #lfilter == 0 then return true end

            local lname = string.lower(name)
            local desc = type(def.description) == "string" and def.description or ""
            local ldesc = string.lower(strip_escapes(desc))
            local llocaldesc = string.lower(core.get_translated_string(lang, desc))
            return string.find(lname, lfilter, 1, true)
                or string.find(ldesc, lfilter, 1, true)
                or string.find(llocaldesc, lfilter, 1, true)
        end
    end

    local filtered_items = {}

    local source
    if category == "most" then
        source = sbz_ui.items_list
    elseif category == "all" then
        source = sbz_ui.all_items_list
    else
        source = sbz_ui.category_items_sorted[category] or {}
    end
    -- Items without a description (shaped-variant aliases and the like) are only listed in "All Items"
    local require_description = category ~= "all"
    for _, name in ipairs(source) do
        if
            (not require_description or has_description(registered_items[name]))
            and fprefilter(name)
            and ffilter(name)
        then
            table.insert(filtered_items, name)
        end
    end

    local sort_az = ctx.sort_az
    local lang
    if sort_az then
        local player_info = core.get_player_information(player_name)
        lang = player_info and player_info.lang_code or ""
    end

    local browser_weight = sbz_ui.item_sort_weight.browser

    local helper = {}
    for i, name in ipairs(filtered_items) do
        local sort_key
        if sort_az then
            local def = registered_items[name]
            local display_name = has_description(def)
                    and strip_escapes(core.get_translated_string(lang, def.description))
                or name
            sort_key = display_name:lower()
        else
            sort_key = name
        end
        helper[i] = { name = name, weight = browser_weight[name] or 0, sort_key = sort_key }
    end

    table.sort(helper, function(a, b)
        if a.weight ~= b.weight then return a.weight < b.weight end
        if a.sort_key ~= b.sort_key then return a.sort_key < b.sort_key end
        return a.name < b.name
    end)

    for i = 1, #helper do
        filtered_items[i] = helper[i].name
    end

    filtered_items = fsort(filtered_items)

    return filtered_items
end

---@param player PlayerRef
---@param ctx PlayerUIState
---@param filter string
local function apply_filter(player, ctx, filter)
    ctx.items = build_filtered_items(player, ctx, filter)
    ctx.index = 1
    ctx.filter = filter
end

---Re-runs the item filter/sort; call `refresh` afterwards to redraw
---@param player PlayerRef|nil
---@param filter string
function sbz_ui.apply_filter(player, filter)
    if not player then return end
    apply_filter(player, sbz_ui.get_context(player), filter)
end

---Sets the search filter across all categories; call from `on_event` and return true
---@param player PlayerRef
---@param ctx PlayerUIState
---@param text string
function sbz_ui.set_filter(player, ctx, text)
    sbz_ui.play_click(player:get_player_name())
    ctx.category = "most"
    apply_filter(player, ctx, text)
    ctx.form.searchbox = text
end

---Whether an item definition should appear in the browser at all
---@param def ItemDef
---@return boolean
function sbz_ui.is_itemdef_listable(def)
    return (not def.groups.not_in_creative_inventory or def.groups.not_in_creative_inventory == 0)
        and has_description(def)
end
