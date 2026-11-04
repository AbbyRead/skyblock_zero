---@meta init

---Minimal player object that merges with the Luanti API definitions if they
---are loaded. The catch-all field avoids false warnings without them.
---@class ObjectRef
---@field get_player_name fun(self: ObjectRef): string
---@field set_inventory_formspec fun(self: ObjectRef, formspec: string)
---@field [string] any

---Per-form state. Fields other than `form` are free for your own use.
---@class flow.Context
---@field form table<string, any> Values of named elements, such as `ctx.form.my_field`. May be `nil` for elements that have not been drawn yet.
---@field [string] any

---Builds the root element. May be called at any time by flow.
---@alias flow.BuildFunc fun(player: ObjectRef, ctx: flow.Context): flow.Node

---Selector table for inline styles. String keys are style properties and
---array entries are sub-styles. Numbers and booleans are converted to strings.
---@class flow.InlineStyle
---@field [integer] flow.SubStyle
---@field [string] string|number|boolean|nil

---@class flow.SubStyle
---@field sel string Comma-separated selectors, such as `$hovered, $pressed`.
---@field [string] string|number|boolean

---Position or anchor, where `0` is the top/left and `1` is the bottom/right.
---@class flow.WindowVector
---@field x number
---@field y number

---Properties of every element.
---@class flow.NodeBase
---@field style? flow.InlineStyle Inline style, may contain sub-styles.
---@field tooltip? string Tooltip shown when hovering over the element.

---Root element settings. Only used on the element returned by the build
---function.
---@class flow.ContainerBase
---@field no_prepend? boolean Stop prepends from `player:set_formspec_prepend()` applying to this form.
---@field window_position? flow.WindowVector Where on the screen the form is placed. `0` is the top/left of the screen and `1` the bottom/right.
---@field window_anchor? flow.WindowVector Which part of the form is placed at the position. `0` is the top/left of the form and `1` the bottom/right.
---@field window_padding? flow.WindowVector Minimum padding around the form, as a fraction of the screen. Larger forms are scaled down.
---@field fbgcolor? string Fullscreen background color (ColorString).
---@field bg_fullscreen? boolean|"both"|"neither" Apply `bgcolor` to the whole screen.

---Internal form state returned by `render_to_formspec_string`.
---@class flow.RenderInfo
---@field w number Form width.
---@field h number Form height.
---@field formspec_version integer Target formspec version.

---Handle returned by `flow.make_gui`.
---@class flow.Form
local Form = {}

---Show the form to a player. Passing a player name is deprecated.
---@param player ObjectRef|string
---@param ctx? table<string, any> Initial context.
function Form:show(player, ctx) end

---Show the form as a non-interactive HUD. Requires the hud_fs mod.
---@param player ObjectRef
---@param ctx? table<string, any> Initial context.
function Form:show_hud(player, ctx) end

---Close the form if it is the one the player has open.
---@param player ObjectRef
function Form:close(player) end

---Remove the HUD created by `show_hud`.
---@param player ObjectRef
function Form:close_hud(player) end

---Use the form as the player's inventory. Reuses the existing context if
---`ctx` is not given.
---@param player ObjectRef
---@param ctx? table<string, any>
function Form:set_as_inventory_for(player, ctx) end

---Reset the player's inventory formspec if it was set by this form.
---@param player ObjectRef
function Form:unset_as_inventory_for(player) end

---Redraw the form for a player if they have it open.
---@param player ObjectRef
function Form:update(player) end

---Redraw the form for every player with it open where `func` returns true.
---@param func fun(player: ObjectRef, ctx: flow.Context): boolean?
function Form:update_where(func) end

---Render to a formspec string (Luanti's text format for menus), for use by
---mods that expect one. The
---`formspec_version[]` and `size[]` elements are left out and returned in
---`info`, unless `standalone` is true.<br>
---The returned function takes submitted fields and returns true when the
---form must be rendered again.
---@overload fun(self: flow.Form, player: ObjectRef, ctx: table<string, any>?, standalone: true): string, fun(fields: table<string, any>): boolean?
---@param player ObjectRef
---@param ctx? table<string, any>
---@param standalone? false
---@return string formspec
---@return fun(fields: table<string, any>): boolean? process_event
---@return flow.RenderInfo info
function Form:render_to_formspec_string(player, ctx, standalone) end

---Flow library.
---@class flow
---@field widgets flow.Widgets Element constructors.
---@field make_gui fun(build_func: flow.BuildFunc): flow.Form Create a form.
---@field get_context fun(): flow.Context, ObjectRef Context and player of the form being built. Errors outside a build function.
flow = {}
