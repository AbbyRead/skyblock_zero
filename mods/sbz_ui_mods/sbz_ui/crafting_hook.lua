-- Lets core.register_craft{ canonical = true, ... } work; the engine never sees the field.
local engine_register_craft = core.register_craft
---@param def CraftingRecipeDef|{ canonical?: boolean }
---@diagnostic disable-next-line: duplicate-set-field -- intentional override of the engine function
function core.register_craft(def)
    if def.canonical then
        -- canonical is only meaningful on recipes that have an output
        sbz_ui.tag_canonical_craft(def --[[@as { output: any, recipe?: any, items?: any }]])
        def = table.copy(def)
        def.canonical = nil
    end
    return engine_register_craft(def)
end
