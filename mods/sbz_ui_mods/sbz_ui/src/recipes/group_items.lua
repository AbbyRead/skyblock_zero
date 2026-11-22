-- Resolves "group:a,b" ingredient specs to the items that match them and a representative item.

local S = core.get_translator("sbz_ui")

---Preferred representative item for common group names
---@type table<string, string>
sbz_ui.registered_group_items = {}

local GROUP_PREFIX = sbz_ui.GROUP_PREFIX
local GROUP_PREFIX_LEN = #GROUP_PREFIX

-- Representative item preference, highest wins
local PREF_REGISTERED_REP = 3
local PREF_EXACT_MATCH = 2
local PREF_FALLBACK = 1

---Human-readable joined group names, and how many
---@param groupname string
---@return string|nil
---@return integer
function sbz_ui.extract_groupnames(groupname)
    local specname = ItemStack(groupname):get_name()
    if specname:sub(1, GROUP_PREFIX_LEN) ~= GROUP_PREFIX then return nil, 0 end
    local group_names = specname:sub(GROUP_PREFIX_LEN + 1):split(",")
    return table.concat(group_names, " " .. S("and") .. " "), #group_names
end

---@param group_name_list string Comma-separated group names
---@return GroupItemResult
local function compute_group_item(group_name_list)
    local candidate_items = sbz_ui.get_matching_items(GROUP_PREFIX .. group_name_list)

    local is_group = {}
    local registered_rep = {}
    for _, group_name in ipairs(group_name_list:split(",")) do
        is_group[group_name] = true
        local rep = sbz_ui.registered_group_items[group_name]
        if rep then registered_rep[rep] = true end
    end

    local count = 0
    local bestitem
    local bestpref = 0
    for item, _ in pairs(candidate_items) do
        local itemdef = core.registered_items[item]
        if not itemdef or not sbz_ui.has_group(itemdef.groups, "not_in_creative_inventory") then
            count = count + 1

            local pref
            if registered_rep[item] then
                pref = PREF_REGISTERED_REP
            elseif is_group[(item:gsub("^[^:]*:", ""))] then
                pref = PREF_EXACT_MATCH
            else
                pref = PREF_FALLBACK
            end
            if pref > bestpref or (pref == bestpref and (not bestitem or item < bestitem)) then
                bestitem = item
                bestpref = pref
            end
        end
    end

    return {
        item = bestitem,
        sole = (count <= 1),
    }
end

local group_item_cache = {}

---@param group_name string
---@return GroupItemResult
function sbz_ui.get_group_item(group_name)
    if not group_item_cache[group_name] then group_item_cache[group_name] = compute_group_item(group_name) end
    return group_item_cache[group_name]
end

local group_to_item_list = {}
local group_LUT_initialized = false

---Builds the group-to-item lookup behind `get_matching_items`; must run once after `sbz_ui.items_list` is populated
function sbz_ui.init_matching_cache()
    for _, name in ipairs(sbz_ui.items_list) do
        for group, value in pairs(core.registered_items[name].groups) do
            if value and value ~= 0 then
                if not group_to_item_list[group] then group_to_item_list[group] = {} end
                group_to_item_list[group][name] = true
            end
        end
    end
    group_LUT_initialized = true
end

---Item name set matching an item name or `group:` spec
---@param specname string
---@return table<string, boolean>
function sbz_ui.get_matching_items(specname)
    assert(group_LUT_initialized)

    if specname:sub(1, GROUP_PREFIX_LEN) ~= GROUP_PREFIX then return { [specname] = true } end

    local accepted = {}
    for i, group in ipairs(specname:sub(GROUP_PREFIX_LEN + 1):split(",")) do
        local item_list = group_to_item_list[group]
        if i == 1 then
            for name, _ in pairs(item_list or {}) do
                accepted[name] = true
            end
        else
            if item_list then
                for name, _ in pairs(accepted) do
                    accepted[name] = item_list[name]
                end
            else
                return {}
            end
        end
    end
    return accepted
end
