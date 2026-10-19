---@meta flow_extras.list
--luacheck: no max comment line length

---@class ThemableList_fields:flow.widgets.List_fields
---@field spacing? number The amount of space between the list tiles. Defaults to `0.25` - the same amount as Luanti out of the box.
---@field bgimg? boolean|string|(string[]) If present, applies each image in order, looping from left to right, top to bottom, on each list tile in the main list, followed by the remainder list, in the same pattern. By default, since `list[]` elements are opaque, you will not be able to see these images. Make use of `flow.widgets.Listcolors` to adjust this as needed. If `bgimg` is `false`, then no `bgimg`s are rendered. If it is `nil`, it defaults to `{ "flow_extras_list_bg.png" }`. If it is a string, it is wrapped in a table.

---@class flow_extras.List_fields:ThemableList_fields
---@field remainder? number If `true`, the remainder will be below the rest of the `list[]`. Otherwise, it is to the right.
---@field remainder_v? boolean (Default `false`) If `true`, the remainder will be below the rest of the `list[]`. Otherwise, it is to the right.
---@field remainder_align? FlowAlign Passed into `align_v` on a `flow.widgets.VBox` if `remainder_v` or `align_h` on a `flow.widgets.HBox` to align the remainder list.
---@field listring? flow.widgets.Listring_fields[] A list of tables each passed to `flow.widgets.Listring`. Prepended with this `list[]`'s location and name, if provided. If not provided, `listring[]`s are not generated.
---@field align_h? FlowAlign If there is a remainder or a listring, this is passed to the the `flow.widgets.VBox` if `remainder_v` or `flow.widgets.Hbox` that wraps the entire element. Otherwise, this element does not exist, and either a `flow.widgets.Stack` or a `flow.widgets.List` is the root.
---@field align_v? FlowAlign If there is a remainder or a listring, this is passed to the the `flow.widgets.VBox` if `remainder_v` or `flow.widgets.Hbox` that wraps the entire element. Otherwise, this element does not exist, and either a `flow.widgets.Stack` or a `flow.widgets.List` is the root.