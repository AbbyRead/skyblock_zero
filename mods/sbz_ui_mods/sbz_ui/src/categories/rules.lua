-- Decides which categories every item belongs to. Runs once, after all mods have registered items.
--
-- Precedence for the "thematic" categories (everything except the derived ones listed below):
--   1. `ui_category` on the item definition (string or list of category names)
--   2. tags: sbz_ui.tag_item / tag_items / tag_category;
--      add_category_item(s) before this runs counts as a tag
--   3. the ordered RULES below; the first one that matches wins
-- Always derived from facts, whatever the tags say: reciped, creative_only, chemicals.
-- "weird" is never derived: only ui_category and tags put items there.
-- Computed lists: "most" and "all" (inventory/item_filter.lua) and "uncategorized" (leftovers).
-- Use sbz_ui.explain_categories(name) or /uicat to see why an item landed where it did.

local S = core.get_translator("sbz_ui")

local has_group = sbz_ui.has_group
local as_list = sbz_ui.as_list

---------------------------------------------------------------------------
-- Facts about an item
---------------------------------------------------------------------------

-- Recipe types that obtain an item from the world instead of deriving it from other items
local NOT_DERIVED = { digging = true, digging_chance = true, mapgen_ore = true, punching = true, fuel = true }

-- Marks parts of the machine family that are not caught by a more specific group
local MACHINE_GROUPS = {
    "sbz_machine",
    "sbz_generator",
    "sbz_battery",
    "multiblock_controller",
    "multiblock_item_input",
    "multiblock_item_output",
    "multiblock_power_port",
    "wallsharing",
    "reactor_shell",
    "drawer_connector",
    "smartshop",
    "travelnet",
    "container_link",
    "sbz_power_teleporter",
    "tubedevice_receiver",
    "fluid_pipe_stores",
}
-- Item tubes and fluid pipes. Anything here that also conducts power is a cable as well.
local TUBE_GROUPS = { "tube", "instatube", "stube", "tptube", "sbz_fluid_conducts" }
-- Edible items in these groups are flora as well as consumables
local FLORA_GROUPS = { "sapling", "leaves", "tree", "tree_core", "plant" }
local STORAGE_GROUPS = { "storinator", "drawer", "smartshop_storage", "bagslots" }

local function has_any(groups, list)
    for _, group in ipairs(list) do
        if has_group(groups, group) then return true end
    end
    return false
end

---Chemical formula from a description such as "Iron Ingot (Fe)" or "Invar Powder (FeNi)".
---@param description string
---@return integer|nil distinct_element_symbols
local function formula_symbol_count(description)
    local first_line = core.strip_escapes(description or ""):match("^[^\n]*")
    local formula = first_line:match("%(([^%(%)]+)%)%s*$")
    if not formula then return nil end
    formula = formula:gsub("\226\130[\128-\137]", "") -- UTF-8 subscript digits
    if not formula:match("^%u") or formula:gsub("%u%l?%d*", "") ~= "" then return nil end
    local seen, count = {}, 0
    for symbol in formula:gmatch("%u%l?") do
        if not seen[symbol] then
            seen[symbol] = true
            count = count + 1
        end
    end
    return count
end

---@param name string
---@param def ItemDef
local function gather_facts(name, def)
    local recipes = sbz_ui.crafts_for.recipe[name] or {}
    local derived = false
    for _, recipe in ipairs(recipes) do
        if not NOT_DERIVED[recipe.type or ""] then
            derived = true
            break
        end
    end
    local groups = def.groups
    -- Craftitems with on_use are assumed to be used up, unless they are tool-like
    local consumable = has_group(groups, "eat")
        or (def.type == "craft" and def.on_use ~= nil and def.tool_capabilities == nil)
    return {
        name = name,
        def = def,
        groups = groups,
        recipe_count = #recipes,
        derived = derived,
        creative_only = has_group(groups, "creative")
            or name:find("^sbz_armor:admin_") ~= nil
            or name:find("creative", 1, true) ~= nil,
        wearable = def.armor_type ~= nil or sbz_ui.registered_equipment[name] ~= nil,
        consumable = consumable,
        wieldable = not consumable and (def.type == "tool" or (def.type == "craft" and def.tool_capabilities ~= nil)),
        formula_symbols = formula_symbol_count(def.description),
    }
end

---------------------------------------------------------------------------
-- Ordered rules (first match wins). Each returns a category name, a list of them, or nil.
---------------------------------------------------------------------------

---Rule that puts every item in `group` into `category`.
local function group_rule(name, group, category)
    return {
        name = name,
        test = function(f)
            if has_group(f.groups, group) then return category end
        end,
    }
end

---@type { name: string, test: fun(f: table): string|string[]|nil }[]
local RULES = {
    group_rule("drawer upgrade group", "drawer_upgrade", "upgrades"),
    group_rule("sub_block group", "sub_block", "sub_blocks"),
    {
        name = "chemical formula in description",
        test = function(f)
            if not has_group(f.groups, "chem_element") or not f.formula_symbols then return nil end
            return f.formula_symbols == 1 and "elements" or "compounds"
        end,
    },
    {
        name = "tube/pipe/cable group",
        test = function(f)
            if f.def.type ~= "node" then return nil end
            local conducts = has_group(f.groups, "pipe_conducts")
            if has_any(f.groups, TUBE_GROUPS) then
                -- Powered tubes and pipes are both
                return conducts and { "tubes", "cables" } or "tubes"
            end
            -- Bare cables: conduct power but are neither a machine nor an inventory
            if conducts and not has_any(f.groups, MACHINE_GROUPS) and not has_group(f.groups, "ui_luacs") then
                return "cables"
            end
        end,
    },
    {
        name = "armor or equipment",
        test = function(f)
            if f.wearable then return "wearables" end
        end,
    },
    {
        name = "consumable",
        test = function(f)
            if not f.consumable then return nil end
            if has_any(f.groups, FLORA_GROUPS) then return { "consumables", "flora" } end
            return "consumables"
        end,
    },
    {
        name = "wieldable non-consumable",
        test = function(f)
            if f.wieldable then return "tools" end
        end,
    },
    {
        name = "storage group or name",
        test = function(f)
            if has_any(f.groups, STORAGE_GROUPS) or f.name:find("storinator", 1, true) then return "storage" end
        end,
    },
    {
        name = "plant group",
        test = function(f)
            if has_any(f.groups, FLORA_GROUPS) then return "flora" end
        end,
    },
    {
        name = "machine group",
        test = function(f)
            if f.def.type ~= "node" then return nil end
            if has_any(f.groups, MACHINE_GROUPS) or has_group(f.groups, "ui_luacs") then return "machines" end
        end,
    },
    {
        name = "craftitem",
        test = function(f)
            if f.def.type == "craft" then return "parts" end
        end,
    },
    {
        name = "placeable node",
        test = function(f)
            if f.def.type == "node" then return "nodes" end
        end,
    },
}

---------------------------------------------------------------------------
-- Resolution
---------------------------------------------------------------------------

---@type table<string, { category: string, source: string }[]>
sbz_ui.category_reasons = {}

---Primary categories: where the item is decided to belong, by tag or by rule.
---@return string[] categories
---@return string source
local function resolve_primary(f)
    local tagged = as_list(f.def.ui_category)
    if #tagged > 0 then return tagged, "ui_category field" end
    tagged = sbz_ui.item_tags[f.name]
    if tagged and #tagged > 0 then return tagged, "tag" end
    for _, rule in ipairs(RULES) do
        local category = rule.test(f)
        if category then return as_list(category), "rule: " .. rule.name end
    end
    return {}, ""
end

-- Weird audit only: rule categories where having no recipe is normal
local NO_RECIPE_OK = {
    tools = true,
    consumables = true,
    wearables = true,
    flora = true,
    sub_blocks = true,
    elements = true,
    compounds = true,
    tubes = true,
    cables = true,
    chemicals = true,
}

---Untagged item that may deserve the Weird tag: strange group, or no recipe where one is expected.
---Shaped variants are described by their base node.
---@param f table
---@param placed table<string, true> categories the item ended up in
local function is_weird_candidate(f, placed)
    if placed.sub_blocks then return false end
    if has_group(f.groups, "strange") then return true end
    if f.recipe_count > 0 or f.creative_only then return false end
    for category in pairs(placed) do
        if NO_RECIPE_OK[category] then return false end
    end
    return true
end

---Remove the placements a previous run made, so categorizing is repeatable.
local function clear_placements(name)
    for _, reason in ipairs(sbz_ui.category_reasons[name] or {}) do
        local set = sbz_ui.registered_category_items[reason.category]
        if set then set[name] = nil end
    end
end

---@param name string
---@param def ItemDef
---@return boolean uncategorized
---@return boolean weird_candidate
local function categorize_item(name, def)
    clear_placements(name)
    local f = gather_facts(name, def)
    local reasons, placed, specific = {}, {}, false

    local function assign(category, source)
        if placed[category] then return end
        if not sbz_ui.registered_categories[category] then
            core.log("warning", ("[sbz_ui] %s: unknown category %q (%s)"):format(name, category, source))
            return
        end
        placed[category] = true
        reasons[#reasons + 1] = { category = category, source = source }
        -- Sorted lists are rebuilt once at the end, so skip add_category_item's per-call sort
        sbz_ui.registered_category_items[category][name] = true
        if category ~= "reciped" then specific = true end
    end

    local primary, source = resolve_primary(f)
    for _, category in ipairs(primary) do
        assign(category, source)
    end
    local from_rule = source:find("^rule") ~= nil

    -- Derived categories
    if f.derived then assign("reciped", "derived: has a crafting-style recipe") end
    if f.creative_only then assign("creative_only", "derived: creative group or admin item") end
    if placed.elements or placed.compounds then assign("chemicals", "derived: element or compound") end

    -- Being "reciped" alone is not a real category
    local uncategorized = not specific
    if uncategorized then assign("uncategorized", "no tag or rule matched") end

    sbz_ui.category_reasons[name] = reasons
    return uncategorized, from_rule and is_weird_candidate(f, placed)
end

---Placeholder names that are not items a player could ever see.
local NEVER_LISTED = { [""] = true, air = true, ignore = true, unknown = true }

local function categorize_all()
    -- Hidden items only belong to "All Items"
    local all = {}
    for name in pairs(core.registered_items) do
        if not NEVER_LISTED[name] then all[#all + 1] = name end
    end
    table.sort(all)
    ---Every registered item name, hidden ones included
    ---@type string[]
    sbz_ui.all_items_list = all

    local uncategorized, weird_candidates = {}, {}
    for _, name in ipairs(sbz_ui.items_list) do
        local is_uncategorized, is_weird = categorize_item(name, core.registered_items[name])
        if is_uncategorized then uncategorized[#uncategorized + 1] = name end
        if is_weird then weird_candidates[#weird_candidates + 1] = name end
    end
    return uncategorized, weird_candidates
end

---Summarize the result in the server log; leftovers are logged as warnings because they are gaps.
local function log_report(uncategorized, weird_candidates)
    local parts = {}
    for _, entry in ipairs(sbz_ui.category_list) do
        local list = sbz_ui.category_items_sorted[entry.name]
        if list and entry.name ~= "most" and entry.name ~= "all" then parts[#parts + 1] = entry.name .. "=" .. #list end
    end
    core.log(
        "verbose",
        "[sbz_ui] Category sizes: "
            .. table.concat(parts, " ")
            .. " most="
            .. #sbz_ui.items_list
            .. " all="
            .. #sbz_ui.all_items_list
    )
    if #uncategorized > 0 then
        core.log(
            "warning",
            ("[sbz_ui] %d item(s) have no category; tag them or add a rule: %s"):format(
                #uncategorized,
                table.concat(uncategorized, ", ")
            )
        )
    end
    if #weird_candidates > 0 then
        core.log(
            "verbose",
            ("[sbz_ui] %d untagged item(s) may be Weird (strange group or no recipe); tag the ones that are: %s"):format(
                #weird_candidates,
                table.concat(weird_candidates, ", ")
            )
        )
    end
end

local function validate_categorization_references()
    -- Check item tags in sbz_ui.item_tags
    for item_name, _ in pairs(sbz_ui.item_tags) do
        if not core.registered_items[item_name] then
            core.log("warning", ("[sbz_ui] Unregistered item found in item_tags: %s"):format(item_name))
        end
    end

    -- Check category button symbols (from categories/defs.lua)
    for category_name, def in pairs(sbz_ui.registered_categories) do
        local symbol = def.symbol
        if symbol and symbol:find(":") and not core.registered_items[symbol] then
            core.log("warning", ("[sbz_ui] Category %q has unregistered item symbol: %s"):format(category_name, symbol))
        end
    end
end

---Tag and sort every registered item. Run once by the bootstrap `categories` phase, after the
---recipe phase and with `sbz_ui.registered_equipment` already populated; before any
---`register_on_initialized` callback.
function sbz_ui.build_categories()
    validate_categorization_references()
    local uncategorized, weird_candidates = categorize_all()
    sbz_ui.build_category_sorted_lists()
    sbz_ui.categories_initialized = true
    log_report(uncategorized, weird_candidates)
end

---@param name string
---@return { category: string, source: string }[]
function sbz_ui.explain_categories(name)
    return sbz_ui.category_reasons[name] or {}
end

core.register_chatcommand("uicat", {
    params = S("[<item name>]"),
    description = S("Show which inventory categories an item is in, and why. Defaults to the wielded item."),
    func = function(player_name, param)
        local item = param:trim()
        if item == "" then
            local player = core.get_player_by_name(player_name)
            item = player and player:get_wielded_item():get_name() or ""
        end
        if item == "" or not core.registered_items[item] then return false, S("Unknown item: @1", item) end
        local reasons = sbz_ui.explain_categories(item)
        if #reasons == 0 then return true, S("@1: not categorized (hidden or unlisted item)", item) end
        local lines = { item .. ":" }
        for _, reason in ipairs(reasons) do
            lines[#lines + 1] = ("  %s <- %s"):format(reason.category, reason.source)
        end
        return true, table.concat(lines, "\n")
    end,
})
