---@meta player_settings

---One tab of the Player Settings form.
---@class SettingsScreenDef
---@field display_name string Sidebar button label
---@field name string Unique screen id
---@field build fun(player: PlayerRef, ctx: table): table Returns the Flow widget for the screen body

---@class sbz_ui
