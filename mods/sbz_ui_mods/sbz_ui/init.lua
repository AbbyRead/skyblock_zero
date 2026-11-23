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

    -- Themes
    "themes/validate", -- Check theme definitions and config input
    "themes/registry", -- Register themes
    "themes/builtin", -- Define the built-in themes
    "themes/resolve", -- Resolve themes into colors and formspec prepends
    "themes/state", -- Keep each player's theme state and apply it on join

    -- Shared widgets and registries
    "shared/formspecs", -- Flow widgets used by several pages
    "shared/registry", -- Register pages, buttons, craft types, callbacks

    -- Recipes
    "recipes/store", -- Store recipes and canonical tags
    "recipes/group_items", -- Resolve group: ingredients to items
    "recipes/sort", -- Weight items and order recipe lists
    "recipes/types", -- Register built-in craft types and display layouts
    "recipes/match", -- Match and move items for the crafting pages
    "recipes/index", -- Import engine recipes and build the usage index

    -- Equipment registry (categories/rules reads it; the other equipment files load with the pages)
    "equipment/registry", -- Register equipment items and the page layer's listeners

    -- Categories
    "categories/registry", -- Define category registry and tagging API
    "categories/defs", -- List built-in categories
    "categories/rules", -- Assign items to categories by rules

    -- Inventory window
    "inventory/context", -- Track per-player UI state
    "inventory/settings", -- Load server/player settings and /ui_lite
    "inventory/item_filter", -- Filter item lists by search and category
    "inventory/item_click", -- Handle clicks on items in the browser grid
    "inventory/browser_widgets", -- Build the item browser column and the tab strip
    "inventory/compat", -- Silence the creative mod's own inventory formspec
    "inventory/shell", -- Build the inventory window form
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

for _, file in ipairs(files) do
    dofile(MP .. "/src/" .. file .. ".lua")
end
