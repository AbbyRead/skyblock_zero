---@meta hud_fs.colorstring_to_number

---Convert a ColorString to an RGB number. Returns `nil` if the ColorString
---cannot be parsed. The alpha channel is dropped.
---
---Uses modlib if it is available (version 54 or newer). Otherwise the
---fallback in `colorstring_to_number.lua` is used, which accepts `#RGB`,
---`#RGBA`, `#RRGGBB`, `#RRGGBBAA` and named colors.
---@alias hud_fs.ColorStringParser fun(col: string): integer?
