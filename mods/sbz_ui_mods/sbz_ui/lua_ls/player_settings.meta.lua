---@meta player_settings

---One tab of the Player Settings form.
---@class SettingsScreenDef
---@field display_name string Sidebar button label
---@field name string Unique screen id
---@field build fun(player: core.PlayerRef, ctx: table): table Returns the Flow widget for the screen body

---@class sbz_ui
---@field settings_form table Flow form of the Player Settings screen
---@field show_settings_formspec fun(player: core.PlayerRef) Opens the settings form on the last viewed screen
