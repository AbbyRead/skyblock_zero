local S = core.get_translator("jumpdrive")
jumpdrive.update_infotext = function(meta)
    local store = meta:get_int("power")
    meta:set_string("infotext", S("Store: ") .. sbz_api.format_power(store, jumpdrive.config.powerstorage))
end
