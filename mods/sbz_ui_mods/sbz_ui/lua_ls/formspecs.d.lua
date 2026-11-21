---@meta formspecs

---@class IconSlotDef
---@field inventory_location string
---@field list_name string|nil Defaults to "main"
---@field icon string Texture drawn above the slot
---@field icon_size number Icon width and height, in formspec units
---@field tooltip string|nil
---@field expand boolean|nil
---@field align_h flow.Align|nil
---@field align_v flow.Align|nil

---@class sbz_ui
---@field trash_slot fun(player: PlayerRef): table Trash slot with its label, for pages that place it themselves. Items dropped in it are destroyed.
