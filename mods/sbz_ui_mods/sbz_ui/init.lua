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
    "metrics", -- Layout constants and shared icon textures
    "craft_constants", -- Define recipe-spec, craft-grid and stack-limit constants
    "util", -- Text helpers, default palette, sounds, permission checks
    "item_info", -- Read item names and listability from item definitions

    -- Themes
    "themes/validate", -- Check theme definitions and config input
    "themes/registry", -- Register themes
    "themes/builtin", -- Define the built-in themes
    "themes/resolve", -- Resolve themes into colors and formspec prepends
    "themes/state", -- Keep each player's theme state and apply it on join

    -- Shared widgets and registries
    "formspecs", -- Flow widgets used by several pages
    "registry", -- Register pages, buttons, craft types, callbacks

    -- Recipes
    "crafting_store", -- Store recipes and canonical tags
    "crafting_sort", -- Weight items and order recipe lists
    "crafting_types", -- Register built-in craft types and display layouts
    "crafting_match", -- Match and move items for the crafting pages
    "crafting_index", -- Import engine recipes and build the usage index

    -- Categories
    "categories", -- Define category registry and tagging API
    "group_items", -- Resolve group: ingredients to items
    "category_defs", -- List built-in categories
    "category_rules", -- Assign items to categories by rules

    -- Inventory window
    "context", -- Track per-player UI state
    "settings", -- Load server/player settings and /ui_lite
    "item_filter", -- Filter item lists by search and category
    "item_click", -- Handle clicks on items in the browser grid
    "browser_widgets", -- Build the item browser column and the tab strip
    "compat", -- Silence the creative mod's own inventory formspec
    "shell", -- Build the inventory window form
    "lookup_refill", -- Create lookup and refill slot inventories

    -- Pages
    "craft_actions", -- Move items around the crafting grid
    "craft_page", -- Crafting grid page
    "equipment/registry", -- Register equipment items and the page layer's listeners
    "equipment/storage", -- Persist, pack and repair worn gear and its contents
    "equipment/inventory", -- Worn-gear inventory callbacks and engine events
    "equipment/items", -- Register the Portable Storinators and their recipes
    "equipment_page", -- Equipment and Storinator pages
    "craftguide_page", -- Recipe/usage guide page
    "waypoints/model", -- Save waypoints and show them on the HUD
    "waypoints/page", -- Waypoints page

    -- Player settings window
    "player_settings", -- Settings window and its HUD/BGM screens
    "theme_preview", -- Render live theme preview
    "player_theme_settings", -- Themes settings screen

    -- Everything else
    "home", -- Store home position and add home buttons
    "misc", -- Register privileges and the remaining tab buttons
    "hud", -- Show wielded item name HUD
}

for _, file in ipairs(files) do
    dofile(MP .. "/" .. file .. ".lua")
end
