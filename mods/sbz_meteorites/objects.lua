---@param obj ObjectRef
---@return sbz.Meteorite?
function sbz_meteorites.get_meteorite(obj)
    local entity = obj:get_luaentity()
    if not entity then return nil end

    -- Legacy entities identify themselves through `typename`.
    local legacy = (entity --[[@as { typename?: string }]]).typename == "meteorite"

    if entity.name == "sbz_meteorites:meteorite" or legacy then
        return entity --[[@as sbz.Meteorite]]
    end
end
