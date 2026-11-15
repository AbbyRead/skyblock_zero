---@meta flow_extras.search
--luacheck: no max comment line length

---@alias TruthTable table<any, boolean>

---Arguments given to flow_extras.search and others
---@see flow_extras.search
---@class flow_extras.search_Args
---@field tree FlowTree Tree to search within
---@field key? string Key to search for, defaulting to `"type"`
---@field value? any Value to look for on that key. Uses equals
---@field values? any[] If flow_extras.search_Args.value not provided, any value in this is looked for instead. Uses equals
---@field first_of_each? boolean Given multiple values, each value will only be found one time.
---@field check_root? boolean Should we check the root?
