-- Lets core.register_craft{ canonical = true, ... } work; the engine never sees the field.
local engine_register_craft = core.register_craft
---@diagnostic disable-next-line: duplicate-set-field
function core.register_craft(def)
    if def.canonical then
        sbz_ui.tag_canonical_craft(def)
        def = table.copy(def)
        def.canonical = nil
    end
    return engine_register_craft(def)
end
