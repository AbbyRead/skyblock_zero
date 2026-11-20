---@meta metrics

---Layout constants, in formspec units (1 = one item slot).
---@class sbz_ui.Metrics
---@field slot_gap number Default spacing between list[] slots
---@field slot_size number Default size of list[] slots
---@field btn_gap number Spacing between small icon buttons
---@field gap number Spacing between stacked sections; Flow's default box spacing
---@field column_gap number Spacing between the page column and the browser column
---@field panel_pad number Padding per side added by `sbz_ui.panel`
---@field inv_cols integer Main inventory width, in slots
---@field inv_rows integer Main inventory height, in slots
---@field page_w number Width of the page column: as wide as the main inventory
local Metrics = {}

---Extent of `count` items of `size` separated by `gap`.
---@param count integer
---@param size number
---@param gap number
---@return number
function Metrics.span(count, size, gap) end

---Extent of `count` list slots including the gaps between them.
---@param count integer
---@return number
function Metrics.slots(count) end

---@class sbz_ui
---@field metrics sbz_ui.Metrics
---@field slot_pitch number Alias of `metrics.slot_pitch`
---@field INV_COLS integer Alias of `metrics.inv_cols`
---@field INV_ROWS integer Alias of `metrics.inv_rows`
---@field BTN_SPACING number Alias of `metrics.btn_gap`

---Textures used by more than one file.
---@class sbz_ui.Icons
---@field prev string Left arrow
---@field next string Right arrow
---@field first string Left arrow with a bar (jump to start)
---@field last string Right arrow with a bar (jump to end)
---@field arrow string Crafting arrow
---@field trash string Trash can
---@field dim_modifier string Texture modifier that greys a button out
local Icons = {}

---Greys `texture` out when `dimmed` is true.
---@param texture string
---@param dimmed boolean|nil
---@return string
function Icons.dimmed(texture, dimmed) end

---@class sbz_ui
---@field icons sbz_ui.Icons
