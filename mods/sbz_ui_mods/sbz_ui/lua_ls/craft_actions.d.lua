---@meta craft_actions

---@class CraftPattern
---@field ico string Button texture
---@field pattern integer[] Craft grid slots, row by row, that the pattern fills

---Craft grid actions used by the crafting page; not public API and free to change.
---Failures are returned as translated text (nil on success); the caller shows it.
---@class CraftActions
---@field patterns CraftPattern[] Arrangements offered by the pattern buttons
---@field craft_all_available boolean False when the optional `fakelib` mod is missing; the page then hides the Craft All button
---@field craft_all fun(player: PlayerRef): boolean Craft the previewed recipe until the grid or the inventory runs out. Always false
---@field organize fun(player: PlayerRef, pattern_id: integer): string? Spread one item type over the slots of `patterns[pattern_id]`
---@field rotate_clockwise fun(player: PlayerRef): string? Turn a square grid 90 degrees
---@field clear fun(player: PlayerRef) Move the grid contents to the main inventory; leftovers stay

---@class sbz_ui
---@field craft_actions CraftActions
