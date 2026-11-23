---@meta registry

---Second return value of a page's `build`.
---@class PageOptions
---@field draw_inventory boolean|nil Defaults to true; set false to omit the main player inventory

---One entry registered via `sbz_ui.register_page`.
---@class PageDef
---@field build fun(player: PlayerRef, ctx: PlayerUIState, style: PerPlayerStyle): table, PageOptions|nil Returns the Flow widget for the page body
---@field on_enter? fun(player: PlayerRef, ctx: PlayerUIState, from: string) Runs after `ctx.page` becomes this page; not run for the page a context starts on. Must not redraw
---@field on_leave? fun(player: PlayerRef, ctx: PlayerUIState, to: string) Runs before the page changes (`ctx.page` is still this page). Must not redraw

---@class ButtonDef: flow.NodeBase # Basically flow.Widget.ImageButton for a shitty wrapper
---@field name? string
---@field image string|fun(player: PlayerRef): string
---@field tooltip string|fun(player: PlayerRef): string
---@field hide_lite boolean|nil Hide this button when the lite UI variant is configured
---@field action? fun(player: PlayerRef): boolean? Runs instead of opening the page of the same name; return true to redraw
---@field condition? fun(player: PlayerRef): boolean
---@field type? "image_button"
---@field w? number Width.
---@field h? number Height.
---@field texture_name? string Texture name.
---@field label? string Text label.
---@field noclip? boolean Draw outside the form.
---@field drawborder? boolean Draw the button border.
---@field pressed_texture_name? string Texture name while pressed.
--- Inline flow style; state entries (`sel`) must cover `$focused` combinations too, or the theme's :focused style wins

---@class sbz_ui
---@field default string Name of the page shown to a player on join
