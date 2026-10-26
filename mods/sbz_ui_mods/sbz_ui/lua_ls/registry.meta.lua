---@meta registry

---Second return value of a page's `build`.
---@class PageOptions
---@field draw_inventory boolean|nil Defaults to true; set false to omit the main player inventory

---One entry registered via `sbz_ui.register_page`.
---@class PageDef
---@field build fun(player: core.PlayerRef, ctx: PlayerUIState, style: PerPlayerStyle): table, PageOptions|nil Returns the Flow widget for the page body
---@field on_enter? fun(player: core.PlayerRef, ctx: PlayerUIState, from: string) Runs after `ctx.page` becomes this page; not run for the page a context starts on. Must not redraw
---@field on_leave? fun(player: core.PlayerRef, ctx: PlayerUIState, to: string) Runs before the page changes (`ctx.page` is still this page). Must not redraw

---@class ButtonDef
---@field name? string
---@field image string
---@field tooltip string
---@field hide_lite boolean|nil Hide this button when the lite UI variant is configured
---@field action? fun(player: core.PlayerRef) Runs instead of opening the page of the same name
---@field condition? fun(player: core.PlayerRef): boolean

---@class sbz_ui
---@field pages table<string, PageDef>
---@field buttons ButtonDef[]
---@field default string Name of the page shown to a player on join
---@field register_page fun(name: string, def: PageDef) Registers an inventory page; asserts the name is unused and `def.build` is a function
---@field override_page fun(name: string, def: table) Merges the supplied fields into an already registered page; asserts it exists and any fields are valid
---@field register_button fun(name: string, def: ButtonDef) Registers a tab button; without `def.action`, a click opens the page of the same name. Asserts the name is unused
---@field override_button fun(name: string, def: table) Merges the supplied fields into an already registered button; asserts it exists and any fields are valid
---@field registered_craft_types table<string, CraftTypeDef>
---@field initialized_callbacks fun()[] Run once, after recipes/categories finish building
---@field craft_registered_callbacks fun(item_name: string, craft: UiCraftRecipe)[] Run each time a craft is registered
---@field registered_crafting_tools table<string, table<string, boolean>> Item name set of tools usable for each craft type
---@field register_craft_type fun(name: string, options: CraftTypeDef)
---@field craft_type_defaults fun(name: string, options: table): CraftTypeDef Fills in defaults for an incomplete/unregistered craft type
---@field register_crafting_tool fun(type_name: string, item_name: string)
---@field register_on_initialized fun(callback: fun())
---@field register_on_craft_registered fun(callback: fun(item_name: string, craft: UiCraftRecipe))
---@field settings_screens SettingsScreenDef[] Registered settings form tabs, in display order
---@field register_player_settings_screen fun(def: SettingsScreenDef, pos?: integer) Registers a tab; appended when `pos` is omitted
