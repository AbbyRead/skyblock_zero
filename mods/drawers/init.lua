local MP = core.get_modpath(core.get_current_modname())

drawers = {}
drawers.drawer_visuals = {}
drawers.enable_1x1 = true
drawers.enable_1x2 = true
drawers.enable_2x2 = true
drawers.CONTROLLER_RANGE = 40
drawers.CHEST_ITEMSTRING = "sbz_resources:storinator"

dofile(MP .. "/helpers.lua") -- Basic utilities
dofile(MP .. "/formspecs.lua") -- Modular, complex formspec panes
dofile(MP .. "/visuals.lua") -- Item/Node contents indicator visuals
dofile(MP .. "/api.lua") -- Registration templates (register_drawer)
dofile(MP .. "/controller.lua") -- The Controller node logic
dofile(MP .. "/nodes.lua") -- The actual items (Matter Drawer, Upgrades)
