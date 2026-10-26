---@meta formspec_elements

---A pre-joined string (used as-is) or a list of parts (joined with the element's separator).
---@alias FsList
---| string
---| string[]

---Raw formspec element builders (`formspec_elements.lua`).
---@class sbz_ui.fs
---@field listcolors fun(slot_bg_normal: string, slot_bg_hover: string, slot_border?: string, tooltip_bgcolor?: string, tooltip_fontcolor?: string): string Takes the 2, 3 or 5 argument form
---@field bgcolor fun(bgcolor: string, fullscreen?: boolean|"both"|"neither", fbgcolor?: string): string
---@field background9 fun(x: number, y: number, w: number, h: number, texture_name: string, auto_clip: boolean, middle?: integer|table): string `auto_clip`: x/y are offsets and w/h are ignored (the texture covers the whole formspec). `middle`: a number (all sides) or a table {x,y} / {x,y,x2,y2}; negative x2/y2 are passed through for the client to resolve
---@field tableoptions fun(opts: FsList): string
---@field style fun(selectors: FsList, props: FsList): string
---@field style_type fun(selectors: FsList, props: FsList): string

---@class sbz_ui
---@field fs sbz_ui.fs
