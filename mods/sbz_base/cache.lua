---@type table<string, sbz_api.CacheEntry>
sbz_api.all_caches = {}

---Create a cache whose `data` is cleared by `cache_clear_globalstep`.
---@param name string
---@param timer number? Seconds between clears. Default 0.
---@param expire_on_jump_or_move boolean?
---@return sbz_api.Cache
function sbz_api.make_cache(name, timer, expire_on_jump_or_move)
    timer = timer or 0
    local cache = { data = {} }
    sbz_api.all_caches[name] = {
        cache = cache,
        timer_max = timer,
        timer = 0,
        expire_on_jump_or_move = expire_on_jump_or_move,
    }
    return cache
end

---@param delta_time number
sbz_api.cache_clear_globalstep = function(delta_time)
    for k, v in pairs(sbz_api.all_caches) do
        local timer = v.timer
        timer = timer + delta_time
        if timer > v.timer_max then
            v.timer = 0
            v.cache.data = {}
        end
    end
end

core.register_globalstep(sbz_api.cache_clear_globalstep)
