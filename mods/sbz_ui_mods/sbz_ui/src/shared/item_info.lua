-- Reads display names, listability and group membership from item definitions; shared by the recipe and browser code.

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

function sbz_ui.has_description(def)
    return def ~= nil and core.strip_escapes(item_title(def)):trim() ~= ""
end

-- Items without a name are only listed in "All Items"; other mods' info lines below the empty name are kept.
function sbz_ui.get_item_description(name)
    local def = core.registered_items[name]
    if not def then return name end
    local desc = type(def.description) == "string" and def.description or ""
    if sbz_ui.has_description(def) then return desc end
    local first, rest = desc:match("^([^\n]*)\n(.*)$")
    if rest and core.strip_escapes(first):trim() == "" and core.strip_escapes(rest):trim() ~= "" then
        return name .. "\n" .. rest
    end
    return name
end

function sbz_ui.is_itemdef_listable(def)
    return (not def.groups.not_in_creative_inventory or def.groups.not_in_creative_inventory == 0)
        and sbz_ui.has_description(def)
end

function sbz_ui.has_group(groups, name)
    return groups ~= nil and (groups[name] or 0) ~= 0
end
