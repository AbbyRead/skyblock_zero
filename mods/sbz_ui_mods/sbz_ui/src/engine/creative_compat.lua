-- Engine integration: stop the optional creative mod from drawing its own inventory formspec.

local creative_compat = {}
local installed = false

function creative_compat.install()
    if installed then return end
    installed = true

    local creative = rawget(_G, "creative") or rawget(_G, "creative_inventory")
    if creative then
        function creative.set_creative_formspec(player, start_i, page_num)
            return
        end
    end
end

return creative_compat
