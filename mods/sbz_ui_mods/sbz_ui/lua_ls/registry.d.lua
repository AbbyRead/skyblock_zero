---@meta registry

---Second return value of a page's `build`.
---@class PageOptions
---@field draw_inventory boolean|nil Defaults to true; set false to omit the main player inventory

---One entry registered via `sbz_ui.register_page`.
---@class PageDef
---@field build fun(player: PlayerRef, ctx: PlayerUIState, style: PerPlayerStyle): table, PageOptions|nil Returns the Flow widget for the page body
---@field on_enter? fun(player: PlayerRef, ctx: PlayerUIState, from: string) Runs after `ctx.page` becomes this page; not run for the page a context starts on. Must not redraw
---@field on_leave? fun(player: PlayerRef, ctx: PlayerUIState, to: string) Runs before the page changes (`ctx.page` is still this page). Must not redraw

---Tab button: the fields of `gui.ImageButton` (the strip sets `w` and `h`), plus the registry-only `condition`,
---`hide_lite` and `order`. `texture_name` and `tooltip` may be functions of the player.
---@class ButtonDef: flow.NodeBase
---@field name? string Set by `register_button`; the page a click opens unless `on_event` is set
---@field texture_name string|fun(player: PlayerRef): string
---@field tooltip string|fun(player: PlayerRef): string
---@field on_event? fun(player: PlayerRef, ctx: PlayerUIState): boolean? Runs instead of opening the page of the same name; return true to redraw
---@field pressed_texture_name? string Texture name while pressed
---@field drawborder? boolean Draw the button border
---@field noclip? boolean Draw outside the form
---@field label? string Text label
---@field condition? fun(player: PlayerRef): boolean Hides the button (or greys it out) when false
---@field hide_lite boolean|nil Hide this button when the lite UI variant is configured
---@field order? number Place in the strip, ascending; equal values keep registration order. Defaults to `sbz_ui.button_order.default`
--- Inline flow `style`: state entries (`sel`) must cover `$focused` combinations too, or the theme's :focused style wins

---@class sbz_ui
---@field default string Name of the page shown to a player on join
---@field button_order table<string, number> Sort keys of the built-in tab buttons by name, plus `default` for a button registered without `order`
