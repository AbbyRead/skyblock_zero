---@meta flow_extras

---@alias Iterator<T> fun(): T?

---@alias FormspecAstTree { type:string, [number]:FormspecAstTree, [string]:any }

---@class formspec_ast
---@field walk fun(flow_tree:FormspecAstTree, truth_table?:TruthTable): Iterator<FormspecAstTree>
---@module '../../formspec_ast/init.lua'

---Any flow element. flow's own definitions are authoritative.
---@alias FlowTree flow.Node

---@alias FlowAlign "auto"|"start"|"end"|"centre"|"fill"|"center"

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