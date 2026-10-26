local S = core.get_translator("areas")

local old_is_protected = core.is_protected
---@param pos vector
---@param name string
---@return boolean
local function is_protected(pos, name)
    if not areas:canInteract(pos, name) then return true end
    return old_is_protected(pos, name)
end
core.is_protected = is_protected

core.register_on_protection_violation(function(pos, name)
    if not areas:canInteract(pos, name) then
        local owners = areas:getNodeOwners(pos)
        core.chat_send_player(name, S("@1 is protected by @2.", core.pos_to_string(pos), table.concat(owners, ", ")))
    end
end)
