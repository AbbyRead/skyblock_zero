---@meta item_info

---@class sbz_ui
---@field has_description fun(def: ItemDef|nil): boolean Whether the name is more than whitespace and formatting/translation escapes.
---@field get_item_description fun(name: string): string Description shown for an item; items without a name show their ID.
---@field is_itemdef_listable fun(def: ItemDef): boolean Whether an item definition should appear in the browser at all.
