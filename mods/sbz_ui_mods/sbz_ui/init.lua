-- Path to this mod's own files, used by the dofile() calls below
local MP = core.get_modpath("sbz_ui")

---@class sbz_ui
sbz_ui = {}
unified_inventory = sbz_ui

-- Load order matters: each file below can rely on functions/tables
-- registered onto sbz_ui by the files that came before it.
local files = {
    "metrics", -- Define shared layout constants
    "icons", -- Define shared icon textures
    "util", -- Add text helpers and default palette
    "formspec_elements", -- Build raw formspec elements for the theme prepend
    "theme_data", -- Register built-in UI themes
    "player_theme", -- Resolve player themes into formspec prepends
    "formspecs", -- Define shared Flow widgets
    "registry", -- Register pages, buttons, craft types, callbacks
    "crafting_store", -- Store recipes, constants and canonical tags
    "crafting_hook", -- Let core.register_craft accept canonical = true
    "crafting_sort", -- Weight items and order recipe lists
    "crafting_types", -- Register built-in craft types and display layouts
    "crafting_match", -- Match and move items for the crafting pages
    "crafting_index", -- Import engine recipes and build the usage index
    "categories", -- Define category registry and tagging API
    "group_items", -- Resolve group: ingredients to items
    "category_defs", -- List built-in categories
    "category_rules", -- Assign items to categories by rules
    "context", -- Track per-player UI state
    "settings", -- Load server/player settings and /ui_lite
    "item_filter", -- Filter item lists by search and category
    "browser_panel", -- Build browser column widgets
    "item_browser", -- Assemble the main inventory window
    "lookup_refill", -- Create lookup and refill slot inventories
    "craft_page", -- Add crafting grid page
    "equipment", -- Add equipment logic, storage gear and callbacks
    "equipment_page", -- Add Equipment and Storinator pages
    "craftguide_page", -- Add recipe/usage guide page
    "waypoints", -- Add HUD waypoints page
    "player_settings", -- Add Player Settings window
    "theme_preview", -- Render live theme preview
    "player_theme_settings", -- Add Themes settings screen
    "home", -- Store home position and add home buttons
    "misc", -- Register privileges, day/night, sounds, helper buttons
    "hud", -- Show wielded item name HUD
}

for _, file in ipairs(files) do
    dofile(MP .. "/" .. file .. ".lua")
end
