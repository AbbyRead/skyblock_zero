---@meta icons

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
