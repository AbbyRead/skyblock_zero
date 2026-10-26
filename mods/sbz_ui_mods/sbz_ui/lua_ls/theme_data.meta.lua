---@meta theme_data

---@class Palette
---@field dark0 core.ColorString
---@field dark1 core.ColorString
---@field dark2 core.ColorString
---@field dark3 core.ColorString
---@field dark4 core.ColorString
---@field gray core.ColorString
---@field light0 core.ColorString
---@field light1 core.ColorString
---@field light2 core.ColorString
---@field light3 core.ColorString
---@field light4 core.ColorString
---@field bright_red core.ColorString
---@field bright_green core.ColorString
---@field bright_yellow core.ColorString
---@field bright_blue core.ColorString
---@field bright_purple core.ColorString
---@field bright_aqua core.ColorString
---@field bright_orange core.ColorString
---@field neutral_red core.ColorString
---@field neutral_green core.ColorString
---@field neutral_yellow core.ColorString
---@field neutral_blue core.ColorString
---@field neutral_purple core.ColorString
---@field neutral_aqua core.ColorString
---@field neutral_orange core.ColorString
---@field faded_red core.ColorString
---@field faded_green core.ColorString
---@field faded_yellow core.ColorString
---@field faded_blue core.ColorString
---@field faded_purple core.ColorString
---@field faded_aqua core.ColorString
---@field faded_orange core.ColorString

---@alias ThemeSettingType
---|"bool"
---|"int"
---|"float"
---|"string"

---@alias ThemeSettingRole
---|"hue" int/float: degrees the theme's colors and `@@KEY` textures are rotated by
---|"mono_font" bool: needs `when_true`; true forces that font on every text element

---@alias ThemeSettingWidget
---|"slider" int/float with `min` and `max`
---|"field"
---|"checkbox"

---@class ThemeSettingDef
---@field type ThemeSettingType
---@field default any
---@field description string
---@field min number|nil Only used when type is "int" or "float"
---@field max number|nil Only used when type is "int" or "float"
---@field when_true string|nil "bool" only: formspec fragment substituted when the value is true
---@field when_false string|nil "bool" only: formspec fragment substituted when the value is false
---@field max_length integer|nil "string" only: byte limit, `sbz_ui.DEFAULT_STRING_MAX_LENGTH` when nil. String values are formspec-escaped before `@@KEY` substitution
---@field role ThemeSettingRole|nil What the theme engine does with the value
---@field widget ThemeSettingWidget|nil Settings screen widget; bool is always a checkbox, others default to a field

---@class ThemeButtonStateFragments
---@field normal string|nil
---@field hovered string|nil
---@field focused string|nil
---@field pressed string|nil

---@class ThemeButtonDef
---@field shared string Style fragment shared by every state; supports `@@KEY` substitution
---@field states ThemeButtonStateFragments Fragments for button/button_exit elements
---@field image_states ThemeButtonStateFragments|nil Fragments for image_button/item_image_button; falls back to `states`

---@class ThemeBackgroundDef
---@field image string `@@KEY`-substitutable background image path
---@field middle integer background9[] middle value

---@class ThemeBoxBorder
---@field color core.ColorString
---@field width number Negative value means pixels rather than formspec coordinate units

---A function receives the raw config (bool settings are booleans), whichever config the caller holds.
---@alias ThemeColorValue core.ColorString|fun(config: ThemeConfig): core.ColorString

---@class ThemeHypertextTags
---@field global string|nil Color key applied as the `<global color=...>` tag
---@field big string|nil Color key applied to the `big` tag
---@field bigger string|nil Color key applied to the `bigger` tag
---@field mono string|nil Color key applied to the `mono` tag

---@class ThemeDef
---@field id string|nil Registry key; set when the theme list is finalized
---@field name string
---@field description string
---@field is_default boolean|nil Informational; `sbz_ui.default_theme` decides which theme is the fallback
---@field hue_shiftable boolean|nil Deprecated: use `role = "hue"` on the setting. Makes a setting named "HUE" rotate colors
---@field settings table<string, ThemeSettingDef>|nil
---@field button ThemeButtonDef|nil
---@field background ThemeBackgroundDef|nil
---@field background_color ThemeColorValue|nil
---@field list_bg string|(string|false)[]|nil Slot background texture(s) drawn behind every list, in slot order (looping; `false` skips a slot). nil = no background. Needs a translucent `list_colors[1]` (a warning is logged once otherwise)
---@field list_bg_hotbar string|nil Texture for the main inventory slots that are on the hotbar (the first N, N = the player's hotbar size); other slots use `list_bg`
---@field list_colors (core.ColorString|fun(config: ThemeConfig): core.ColorString)[]|nil listcolors[] entries, in order
---@field colors table<string, ThemeColorValue>|nil Keys used by sbz_ui: text, button_text, box, field_bg and field_border (optional; see themed_field), highlight_bg, highlight_fg, title, mono. Other keys are free for other mods (see `get_theme_colors`)
---@field slot_icon_color ThemeColorValue|nil Tint for icons drawn above empty slots (see `icon_slot`); nil keeps the texture as is
---@field box_border ThemeBoxBorder|nil
---@field hypertext_tags ThemeHypertextTags|nil
---@field custom_formspec string|nil Raw formspec fragment appended to this theme's prepend
---@field palette Palette|nil Reference palette exposed for other mods/UI; unused by the theme engine itself

---Player-specific, merged theme settings; keys match the owning theme's `settings` table.
---A few extra fields are injected when read with raw_config=false (see get_theme_config).
---@class ThemeConfig : table<string, any>
---@field FONT string|nil
---@field HUE number|nil
---@field protocol_version integer|nil Only present when raw_config is false; 0 when unknown
---@field colors table<string, core.ColorString>|nil Only present when raw_config is false
---@field raw ThemeConfig|nil Only present when raw_config is false: a copy of the values before bool settings became fragments

---@alias ThemeData table<string, ThemeDef>

---@class sbz_ui
---@field default_palette Palette Gruvbox-derived fallback color palette
---@field default_theme string Name of the theme used when a player has none set or registered
---@field theme_data ThemeData Registered themes, keyed by internal theme name
---@field theme_order string[] Theme names in registration order
---@field validate_theme_config_input fun(setting_def: ThemeSettingDef, value: any): any, string|nil Coerces a raw field value to the setting's type; returns false (or nil) and an error message on failure. Rejects NaN, infinity, out of range numbers, over-long strings and control characters
---@field DEFAULT_STRING_MAX_LENGTH integer Byte limit of "string" settings without `max_length`
---@field validate_theme fun(theme: ThemeDef): string[] Schema problems of a theme (empty when well formed); also logged at load for registered themes
---@field find_missing_theme_textures fun(theme: ThemeDef): string[]|nil Sorted texture names the theme uses that no loaded mod provides; nil when the engine cannot list textures
---@field register_theme fun(id: string, def: ThemeDef): boolean Adds a theme: sets `def.id`, appends it to `theme_order` and logs schema and missing-texture problems (never fatal). Returns false when `id` is already registered; errors on a malformed `id` or `def`. Call during load
