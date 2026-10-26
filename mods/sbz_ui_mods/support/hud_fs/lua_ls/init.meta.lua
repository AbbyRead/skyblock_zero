---@meta hud_fs

---Player object or player name.
---@alias hud_fs.Player core.PlayerRef|string

---A formspec string, a formspec_ast tree, or a list of HUD element
---definitions (the tables sent to `hud_add`). See API.md.
---@alias hud_fs.Formspec string|table

---Render formspecs as HUD elements.
---
---HUD IDs and incremental updates are tracked internally.
---@class hud_fs
---@field colorstring_to_number hud_fs.ColorStringParser
hud_fs = {}

---Display or update the HUD `formname`.
---
---An empty formspec closes the HUD. Skip calls when nothing has changed,
---see docs/performance.md.
---@param player hud_fs.Player
---@param formname string|table Unique key of the HUD; flow passes its `Form`.
---@param formspec hud_fs.Formspec
function hud_fs.show_hud(player, formname, formspec) end

---Close the HUD `formname`. Equivalent to showing an empty formspec.
---@param player hud_fs.Player
---@param formname string|table
function hud_fs.close_hud(player, formname) end

---Set the scale of the HUD `formname`.
---
---Future HUDs shown with `formname` use this scale instead of the default
---(64, subject to change). Existing HUDs keep their scale, so this can be
---called while the HUD is open.
---
---The scale is the amount of pixels per co-ordinate. For example, a 1x1 image
---is 10x10 pixels at a scale of 10.
---
---Ignored on MT 5.7.0+ clients if the formspec has a `padding[]` element.
---@param formname string
---@param scale number
function hud_fs.set_scale(formname, scale) end

---Set the base Z-Index of the HUD `formname`.
---
---Future HUDs shown with `formname` use this z-index instead of the default
---(0). A HUD with N elements uses z-index values from `z_index` to
---`z_index + N - 1`, so not every element gets exactly `z_index`.
---
---Do not call this while the HUD is open. Has no effect on clients older
---than 5.2.0.
---@param formname string
---@param z_index integer
function hud_fs.set_z_index(formname, z_index) end
