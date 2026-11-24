-- Engine integration: let core.register_craft accept `canonical = true`. The engine never sees
-- the field; the recipe store records it instead. Replaces a global, so install exactly once,
-- before any mod registers crafts that rely on the field.

local craft_hook = {}
local installed = false

---@param tag_canonical_craft fun(def: sbz_ui.CanonicalCraftKey) Records a canonical recipe; passed in so engine code needs no recipe module
function craft_hook.install(tag_canonical_craft)
    assert(type(tag_canonical_craft) == "function")
    if installed then return end
    installed = true

    local engine_register_craft = core.register_craft
    ---@param def CraftingRecipeDef|{ canonical?: boolean }
    core.register_craft = function(def)
        if def.canonical then
            -- canonical is only meaningful on recipes that have an output
            tag_canonical_craft(def --[[@as sbz_ui.CanonicalCraftKey]])
            def = table.copy(def)
            def.canonical = nil
        end
        return engine_register_craft(def)
    end
end

return craft_hook
