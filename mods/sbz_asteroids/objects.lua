---@param obj ObjectRef
---@return sbz.Asteroid?
function sbz_asteroids.get_asteroid(obj)
    local entity = obj:get_luaentity()
    if not entity then return nil end

    -- Legacy entities identify themselves through `typename`.
    local legacy = (entity --[[@as { typename?: string }]]).typename == "asteroid"

    --stylua: ignore
    if entity.name == "sbz_asteroids:asteroid"
    or entity.name == "sbz_meteorites:meteorite"
    or legacy then
        return entity --[[@as sbz.Asteroid]]
    end
end
