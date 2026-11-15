---@meta

---Subset of the Luanti API used by formspec_ast. Outside Luanti, init.lua
---supplies a minimal stand-in for part of it. The real `core` global comes
---from the Luanti definitions library.
---@class formspec_ast.Luanti
---@field is_yes fun(str: string): boolean
---@field formspec_escape fun(text: string): string
---@field log fun(level: string, text?: string)
---@field is_player fun(obj: any): boolean
---@field show_formspec fun(player_name: string, formname: string, formspec: string)
---@field get_modpath fun(modname: string): string?
---@field get_current_modname fun(): string?

---Formspec AST library. See the README for an overview.
---@class formspec_ast
---@field modpath string Mod directory. Only valid while the mod loads.
---@field core formspec_ast.Luanti Luanti API or stand-in. Only valid while the mod loads.
---@field safe_interpret fun(tree: string|formspec_ast.Tree): string?, string? Equivalent to `unparse(safe_parse(tree))`.
formspec_ast = {}

-- Standalone stand-ins defined by init.lua outside Luanti.

---@class stringlib
---@field trim fun(str: string): string Remove leading and trailing whitespace.

---@class tablelib
---@field copy fun(obj: any, seen?: table): any Deep copy, preserving shared references.
