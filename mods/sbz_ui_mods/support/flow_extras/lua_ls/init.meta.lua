---@meta flow_extras

---@alias Iterator<T> fun(): T?

---@alias FormspecAstTree { type:string, [number]:FormspecAstTree, [string]:any }

---@class formspec_ast
---@field walk fun(flow_tree:FormspecAstTree, truth_table?:TruthTable): Iterator<FormspecAstTree>
---@module '../../formspec_ast/init.lua'

---@alias FlowTree FormspecAstTree

---@alias FlowAlign "auto"|"start"|"end"|"centre"|"fill"|"center"

---@class flow.widget_fields
---@field expand? boolean
---@field [number] FlowTree

---@class flow.widgets.Listring_fields:flow.widget_fields
---@field inventory_location string See Luanti's `list[]` documentation for more information.
---@field list_name string See Luanti's documentation for `list[]` for more information.

---@alias flow.widgets.Listring fun(fields: flow.widgets.Listring_fields): FlowTree

---@class flow.widgets.List_fields:flow.widgets.Listring_fields
---@field w number Width of list in tiles. See Luanti's documentation for `list[]` for more information.
---@field h number Height of list in tiles. See Luanti's documentation for `list[]` for more information.
---@field starting_item_index? number (Default `0`) Zero-based offset index for this list. [See Luanti's documentation for `list[]`][list] for more information.

---@alias flow.widgets.List fun(fields: flow.widgets.List_fields): FlowTree

---@class flow.widgets.VBox_fields:flow.widget_fields
---@field spacing? number
---@field align_v? string

---@alias flow.widgets.VBox fun(fields: flow.widgets.VBox_fields): FlowTree

---@class flow.widgets.HBox_fields:flow.widget_fields
---@field spacing? number
---@field align_h? string

---@alias flow.widgets.HBox fun(fields: flow.widgets.HBox_fields): FlowTree

---@class flow.widgets.Stack_fields:flow.widget_fields

---@alias flow.widgets.Stack fun(fields: flow.widgets.Stack_fields): FlowTree

---@class flow.widgets.Spacer_fields:flow.widget_fields
---@field w number
---@field h number
---@field expand boolean

---@alias flow.widgets.Spacer fun(fields: flow.widgets.Spacer_fields): FlowTree

---@class flow.widgets.Image_fields:flow.widget_fields
---@field w number
---@field h number
---@field texture_name string

---@alias flow.widgets.Image fun(fields: flow.widgets.Image_fields): FlowTree

---@class flow.widgets.Label_fields:flow.widget_fields
---@field label string

---@alias flow.widgets.Label fun(fields: flow.widgets.Label_fields): FlowTree

---@class flow.widgets.Button_fields:flow.widgets.Label_fields

---@alias flow.widgets.Button fun(fields: flow.widgets.Button_fields): FlowTree

---@alias flow.widgets.Nil fun(fields: flow.widget_fields): FlowTree

---@alias flow.widgets.Box flow.widgets.Nil

---@class flow.widgets
---@field flow.widget_fields flow.widget_fields
---@field List_fields flow.widgets.List_fields
---@field List flow.widgets.List
---@field Listring_fields flow.widgets.Listring_fields
---@field Listring flow.widgets.Listring
---@field VBox_fields flow.widgets.VBox_fields
---@field VBox flow.widgets.VBox
---@field HBox_fields flow.widgets.HBox_fields
---@field HBox flow.widgets.HBox
---@field Stack_fields flow.widgets.Stack_fields
---@field Stack flow.widgets.Stack
---@field Spacer_fields flow.widgets.Spacer_fields
---@field Spacer flow.widgets.Spacer
---@field Image_fields flow.widgets.Image_fields
---@field Image flow.widgets.Image
---@field Label_fields flow.widgets.Label_fields
---@field Label flow.widgets.Label
---@field Button_fields flow.widgets.Button_fields
---@field Button flow.widgets.Button
---@field Nil flow.widgets.Nil
---@field Box flow.widgets.Box

---@class flow.Flow
---@field show fun(self: flow.Flow, p:PlayerRef)

---@generic X:table
---@generic Y:userdata
---@class flow
---@field get_context nil|fun(): X, Y
---@field widgets flow.widgets
---@field make_gui fun():flow.Flow

---@module '../../flow/init.lua'
---@module "../tools/search.lua"
---@module "../tools/context.lua"
---@module "../tools/tables.lua"
---@module "../widgets/grid.lua"
---@module "../widgets/list.lua"
---@module "../demo/init.lua"

---A collection of unofficial widgets for flow
---@see flow
---@class flow_extras