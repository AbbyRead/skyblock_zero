-- Recipe-spec, craft-grid and stack-limit constants shared by the crafting, filter and page files.
local DEFAULT_GRID_SIZE = 3
local FALLBACK_STACK_MAX = 256

sbz_ui.CRAFT_GRID_WIDTH = DEFAULT_GRID_SIZE -- Size of the player's "craft" list
sbz_ui.CRAFT_GRID_HEIGHT = DEFAULT_GRID_SIZE
sbz_ui.GROUP_PREFIX = "group:" -- Prefix of group ingredient specs, e.g. "group:wood"
sbz_ui.MATCH_ALL_AMOUNT = -1 -- `amount` meaning "as many as possible"
-- Upper bound for give/craft amounts. No API exposes the engine default (99 per
-- the API docs), so read the same setting; the fallback is SBZ's own value.
-- Per-item limits use ItemStack:get_stack_max() instead.
sbz_ui.DEFAULT_STACK_MAX = tonumber(core.settings:get("default_stack_max")) or FALLBACK_STACK_MAX
