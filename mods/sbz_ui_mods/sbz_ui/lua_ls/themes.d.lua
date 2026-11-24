---@meta themes

---@class Palette
---@field dark0 ColorString
---@field dark1 ColorString
---@field dark2 ColorString
---@field dark3 ColorString
---@field dark4 ColorString
---@field gray ColorString
---@field light0 ColorString
---@field light1 ColorString
---@field light2 ColorString
---@field light3 ColorString
---@field light4 ColorString
---@field bright_red ColorString
---@field bright_green ColorString
---@field bright_yellow ColorString
---@field bright_blue ColorString
---@field bright_purple ColorString
---@field bright_aqua ColorString
---@field bright_orange ColorString
---@field neutral_red ColorString
---@field neutral_green ColorString
---@field neutral_yellow ColorString
---@field neutral_blue ColorString
---@field neutral_purple ColorString
---@field neutral_aqua ColorString
---@field neutral_orange ColorString
---@field faded_red ColorString
---@field faded_green ColorString
---@field faded_yellow ColorString
---@field faded_blue ColorString
---@field faded_purple ColorString
---@field faded_aqua ColorString
---@field faded_orange ColorString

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

---@class Themeflow.Widget.ImageButton
---@field shared string Style fragment shared by every state; supports `@@KEY` substitution
---@field states ThemeButtonStateFragments Fragments for button/button_exit elements
---@field image_states ThemeButtonStateFragments|nil Fragments for image_button/item_image_button; falls back to `states`

---@class ThemeBackgroundDef
---@field image string `@@KEY`-substitutable background image path
---@field middle integer background9[] middle value

---@class ThemeBoxBorder
---@field color ColorString
---@field width number Negative value means pixels rather than formspec coordinate units

---A function receives the raw config (bool settings are booleans), whichever config the caller holds.
---@alias ThemeColorValue ColorString|fun(config: ThemeConfig): ColorString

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
---@field button Themeflow.Widget.ImageButton|nil
---@field background ThemeBackgroundDef|nil
---@field background_color ThemeColorValue|nil
---@field list_bg string|(string|false)[]|nil Slot background texture(s) drawn behind every list, in slot order (looping; `false` skips a slot). nil = no background. Needs a translucent `list_colors[1]` (a warning is logged once otherwise)
---@field list_bg_hotbar string|nil Texture for the main inventory slots that are on the hotbar (the first N, N = the player's hotbar size); other slots use `list_bg`
---@field list_colors (ColorString|fun(config: ThemeConfig): ColorString)[]|nil listcolors[] entries, in order
---@field colors table<string, ThemeColorValue>|nil Keys used by sbz_ui: text, button_text, box, field_bg and field_border (optional; see themed_field), highlight_bg, highlight_fg, title, mono. Other keys are free for other mods (see `get_theme_colors`)
---@field slot_icon_color ThemeColorValue|nil Tint for icons drawn above empty slots (see `icon_slot`); nil keeps the texture as is
---@field box_border ThemeBoxBorder|nil
---@field hypertext_tags ThemeHypertextTags|nil
---@field custom_formspec string|nil Raw formspec fragment appended to this theme's prepend
---@field palette Palette|nil Only `neutral_green` is read, to highlight selected buttons in Player Settings; `sbz_ui.default_palette` when nil

---Player-specific, merged theme settings; keys match the owning theme's `settings` table.
---A few extra fields are injected when read with raw_config=false (see get_theme_config).
---@class ThemeConfig : table<string, any>
---@field FONT string|nil
---@field HUE number|nil
---@field protocol_version integer|nil Only present when raw_config is false; 0 when unknown
---@field colors table<string, ColorString>|nil Only present when raw_config is false
---@field raw ThemeConfig|nil Only present when raw_config is false: a copy of the values before bool settings became fragments

---@alias ThemeData table<string, ThemeDef>

---Resolved theme state of one player. Valid while the stored theme name and
---config strings and the theme table stay the same, so direct meta writes by
---other code are picked up without any invalidation call.
---@class ThemeSnapshot
---@field theme ThemeDef
---@field id string
---@field name_raw string
---@field config_raw string
---@field raw ThemeConfig
---@field config ThemeConfig
---@field colors table<string, ColorString>
---@field list_colors string[]
---@field box_border { width: number, color: string }|nil
---@field slot_icon_color string|false
---@field background string|nil Lazily filled
---@field hypertext string|nil Lazily filled

---Helpers shared by `themes/resolve.lua` and `themes/state.lua`; not public API and free to change.
---@class ThemeResolveInternals
---@field build_snapshot fun(theme: ThemeDef, id: string, name_raw: string, config_raw: string, protocol_version: integer): ThemeSnapshot Resolve everything a player's theme state holds from the stored strings
---@field config_from_saved fun(theme: ThemeDef, saved: string, protocol_version: integer): ThemeConfig Full config of a theme the player may not be using
---@field substitute fun(text: string, variables: table, theme: ThemeDef): string Replace `@@KEY` placeholders
---@field build_hypertext_prepend fun(theme: ThemeDef, config: ThemeConfig): string

---@class sbz_ui
---@field default_theme string Name of the theme used when a player has none set or registered
---@field theme_data ThemeData Registered themes, keyed by internal theme name
---@field DEFAULT_STRING_MAX_LENGTH integer Byte limit of "string" settings without `max_length`---@field theme_order string[] Theme names in registration order
---@field validate_theme_config_input fun(setting_def: ThemeSettingDef, value: any): any, string|nil Coerce a raw field value to the setting's type; returns false (or nil) and an error message on failure. Rejects NaN, infinity, out of range numbers, over-long strings and control characters
---@field validate_theme fun(theme: ThemeDef): string[] Schema problems of a theme (empty when well formed); also logged at load for registered themes
---@field find_missing_theme_textures fun(theme: ThemeDef): string[]|nil Sorted texture names the theme uses that no loaded mod provides; nil when the engine cannot list textures
---@field register_theme fun(id: string, def: ThemeDef): boolean Add a theme: sets `def.id`, appends it to `theme_order` and logs schema and missing-texture problems (never fatal). Returns false when `id` is already registered; errors on a malformed `id` or `def`. Call during load
---@field get_theme_name fun(player: PlayerRef): string Raw stored theme name; "" when unset (use `get_theme_id` for the theme actually in use)
---@field get_theme_id fun(player: PlayerRef): string Registered id of the theme in use: the stored name, or `default_theme` when unset or no longer registered
---@field get_theme fun(player: PlayerRef): ThemeDef Chosen theme, or the default when unset or no longer registered
---@field invalidate_theme_cache fun(player: PlayerRef) Drop the cached theme state of a player. Needed only after changing a theme table in place; stored theme name/config changes are detected on their own and leaving players are cleared automatically
---@field get_theme_config fun(player: PlayerRef, raw_config?: boolean): ThemeConfig Saved config validated against the theme's settings (invalid, stale or unknown entries fall back to defaults); a private copy. `raw_config` skips resolving colors, protocol_version and setting fragments
---@field get_theme_colors fun(player: PlayerRef): table<string, ColorString> A private copy
---@field get_theme_color fun(player: PlayerRef, key: string): ColorString|nil One resolved theme color without copying the table
---@field get_theme_list_colors fun(player: PlayerRef): string[] A private copy of the theme's `list_colors` as plain color strings (hue applied); empty when the theme has none
---@field get_theme_box_border fun(player: PlayerRef): ThemeBoxBorder|nil
---@field prepend_from_theme fun(theme: ThemeDef, config: ThemeConfig): string Build the full formspec_prepend[] string for a theme and config (`config` may be nil)
---@field update_theme fun(player: PlayerRef): string Rebuild and apply the player's formspec_prepend[]; returns it
---@field get_theme_background fun(player: PlayerRef): string Background image path with `@@KEY` substituted. Themes without a background fall back to the default theme, then to the first theme that has one (with that theme's own config); "" if none has
---@field get_slot_icon_texture fun(player: PlayerRef, texture: string): string `texture` tinted with the theme's `slot_icon_color`; unchanged when the theme has none
---@field get_hypertext_prepend fun(player: PlayerRef, theme?: ThemeDef, config?: ThemeConfig): string Theme tags for standalone hypertext[] strings; with neither `theme` nor `config`, uses the player's own theme (cached)
---@field migrate_theme_names fun(player: PlayerRef) Move a saved theme choice and its settings from renamed theme ids to the current ids (see `renamed_themes` in themes/state.lua); idempotent, runs on join
---@field theme_resolve ThemeResolveInternals
