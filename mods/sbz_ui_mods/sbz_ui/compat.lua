-- Compatibility with the optional creative mod.

-- Stop the creative mod from drawing its own inventory formspec
local creative = rawget(_G, "creative") or rawget(_G, "creative_inventory")
if creative then
    function creative.set_creative_formspec(player, start_i, page_num)
        return
    end
end
