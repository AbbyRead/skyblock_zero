---@meta

---Ordered list of `ItemStack`s, e.g. a recipe's outputs. Nominal on purpose:
---LuaLS lets a plain `ItemStack[]` through where `ItemStack(x)` expects an
---item, so `ItemStack(list)` would go unnoticed. As a class it is flagged;
---index it (`list[1]`) to get a stack.
---@class sbz.ItemStackList
---@field [integer] ItemStack
