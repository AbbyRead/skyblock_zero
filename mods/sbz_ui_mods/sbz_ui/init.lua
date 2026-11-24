--[[
The init.lua file of sbz_ui is the composition root where the mod comes together. It
loads each module in dependency order, installs the engine adapters, and wires the layers
together. Feature modules do not treat this file as a service locator. Anything that
crosses a layer boundary at runtime is connected further down so the relationships stay
clear and easy to follow.

The sbz_ui codebase is organized into layers where dependencies point downward:
presentation (screens, tabs, widgets, and player-facing views) -> application
(coordinators that drive actions and screen refreshes) -> domain (core game rules and
data for recipes, categories, equipment, and waypoints) -> foundation (shared helpers,
layout metrics, config, and per-player session state), with engine integration
(src/engine) installed right here. Take a look at sbz_ui_architecture.dot for the full
map. 

Just a heads-up, if you can't already tell, this init.lua has a bunch of comments erring
on the side of verbose.  Its a big mod, and I want this to be a safe and clear jumping off
point for newcomers.  Let me know if you have a better way of doing it.  -- Abby
]]

-- Path to this mod's own files, used by the dofile() calls below
local MP = core.get_modpath("sbz_ui")

---@class sbz_ui
sbz_ui = {}
-- Compatibility alias for mods written against unified_inventory
unified_inventory = sbz_ui

-- Load order matters: each file below can rely on functions and tables
-- registered onto sbz_ui by the files that came before it.
local files = {
    -- Foundation
    "shared/metrics", -- Layout constants and shared icon textures
    "shared/craft_constants", -- Define recipe-spec, craft-grid and stack-limit constants
    "shared/config", -- Read server flags from minetest.conf
    "shared/util", -- Text helpers, default palette, sounds, permission checks
    "shared/item_info", -- Read item names and listability from item definitions
    "shared/player_store", -- Namespaced per-player session state (cleared once on leave)

    -- Bootstrap
    "bootstrap/lifecycle", -- Ordered initialization phases and the ready state

    -- Themes
    "themes/validate", -- Check theme definitions and config input
    "themes/registry", -- Register themes
    "themes/builtin", -- Define the built-in themes
    "themes/resolve", -- Resolve themes into colors and formspec prepends
    "themes/state", -- Keep each player's theme state and apply it on join

    -- Presentation registries and shared widgets
    "ui/formspecs", -- Flow widgets used by several pages
    "ui/registry", -- Register pages, buttons and settings screens
    "ui/layout", -- Full/lite style and minimum window size, shared by both windows

    -- Recipes (domain)
    "recipes/registry", -- Register craft types, crafting tools and craft listeners
    "recipes/store", -- Store recipes and canonical tags
    "engine/craft_hook", -- Let core.register_craft accept `canonical = true` (needs the store)
    "recipes/group_items", -- Resolve group: ingredients to items
    "recipes/sort", -- Weight items and order recipe lists
    "recipes/types", -- Register built-in craft types and display layouts
    "recipes/match", -- Match and move items for the crafting pages
    "recipes/index", -- Import engine recipes and build the usage index

    -- Equipment registry (categories/rules reads it at initialization; the other equipment
    -- files load with the pages)
    "equipment/registry", -- Register equipment items and the page layer's listeners

    -- Categories (domain)
    "categories/registry", -- Define category registry and tagging API
    "categories/defs", -- List built-in categories
    "categories/rules", -- Assign items to categories by rules

    -- Inventory window
    "inventory/context", -- Track per-player UI state and page transitions
    "inventory/settings", -- Load server/player settings, /ui_lite, change listeners
    "inventory/item_filter", -- Filter item lists by search and category
    "inventory/controller", -- Coordinate filtering, notices and redraws (application layer)
    "inventory/item_click", -- Handle clicks on items in the browser grid
    "inventory/browser_widgets", -- Build the item browser column and the tab strip
    "engine/creative_compat", -- Silence the creative mod's own inventory formspec
    "inventory/shell", -- Build the inventory form; owns `form` and `refresh`
    "inventory/lookup_refill", -- Create lookup and refill slot inventories

    -- Pages
    "crafting/actions", -- Move items around the crafting grid
    "crafting/page", -- Crafting grid page
    "equipment/storage", -- Persist, pack and repair worn gear and its contents
    "equipment/inventory", -- Worn-gear inventory callbacks and engine events
    "equipment/items", -- Register the Portable Storinators and their recipes
    "equipment/page", -- Equipment and Storinator pages
    "crafting/guide", -- Recipe/usage guide page
    "waypoints/model", -- Save waypoints and show them on the HUD
    "engine/join_order", -- Run a join callback before all others
    "waypoints/page", -- Waypoints page

    -- Player settings window
    "player_settings/window", -- Settings window and its HUD/BGM screens
    "player_settings/theme_preview", -- Render live theme preview
    "player_settings/themes_tab", -- Themes settings screen
    "player_settings/fullbright", -- Fullbright lighting toggle

    -- Everything else
    "misc/home", -- Store home position and add home buttons
    "misc/tabs", -- Register privileges and the remaining tab buttons
    "misc/hud", -- Show wielded item name HUD
}

-- Immediate setup hooks for modules that need to activate right after loading,
-- before the next files in the list run.  Each entry receives the table returned
-- by its module's dofile() call via the step(module) invoke below.
local after_load = {
    ["engine/craft_hook"] = function(craft_hook)
        craft_hook.install(sbz_ui.tag_canonical_craft)
    end,
    ["engine/creative_compat"] = function(creative_compat)
        creative_compat.install()
    end,
}

-- Load every module in order and keep its returned table local to init.lua
-- so private wiring functions stay off sbz_ui and out of reach after startup.
local modules = {}
for _, file in ipairs(files) do
    local module = dofile(MP .. "/src/" .. file .. ".lua")
    modules[file] = module
    local step = after_load[file]
    if step then step(module) end
end

-- Cross-layer wiring ----------------------------------------------------------------------

-- Earlier files already attached their public functions to the shared `sbz_ui` table as they
-- loaded.  Now init.lua shoves those functions into the modules that need them, so that
-- lower layers can trigger UI updates without depending directly on the higher-level UI files.

-- Application -> presentation: pass the shell's redraw function (`sbz_ui.refresh`,
-- registered when `inventory/shell` loaded) into the controller so it can trigger redraws.
modules["inventory/controller"].wire(sbz_ui.refresh)

-- Settings -> presentation: pass a callback that opens the main inventory form
-- (`sbz_ui.form`, also created by `inventory/shell`) so the settings window can return
-- to it without importing the shell.
modules["player_settings/window"].wire {
    show_inventory = function(player)
        sbz_ui.form:show(player, sbz_ui.get_context(player))
    end,
}

-- Engine: the waypoint HUD must exist before any other join callback runs.
modules["engine/join_order"].register_first(sbz_ui.waypoints.setup_player)

-- Startup ---------------------------------------------------------------------------------

-- Once all mods have finished registering their items and recipes, run sbz_ui's own
-- setup in strict order before letting external mods run their initialization callbacks:
--   1. `recipes`: Gather all game recipes into a searchable index.
--   2. `categories`: Sort items into UI tabs (depends on recipes and the equipment list
--      that was populated while files were loading above).
modules["bootstrap/lifecycle"].set_phases {
    { name = "recipes", run = sbz_ui.build_recipe_index },
    {
        name = "categories",
        run = function()
            assert(sbz_ui.registered_equipment, "sbz_ui: equipment registry must load before categories")
            sbz_ui.build_categories()
        end,
    },
}
modules["bootstrap/lifecycle"].schedule_initialize()

-- Last: feature leave callbacks above still see their session state when they run.
modules["shared/player_store"].install_leave_cleanup()
