---@meta routing_node_register

--- You must not add any new non-optional parameters
--- i mean thats not part of the license, its just, i'd rather you not, or it will be a real pain in the butt to update?
---@class stube.RoutingState: table
---@field items table Routing nodes can store tubes hovewer they like
---@field updated_at number Not really used, as routing blocks can't update outside of their trigger
---@field to_remove? boolean

---@class stube.RoutingNodeDef
---@field update fun(state:stube.RoutingState, hpos: number):nil
---@field accept fun(state:stube.RoutingState, item:stube.TubedItem, pos: vector, dir: integer):boolean Returns if the thing that held the item should detach it (so, for example: if ?.accept(...) then tube_state[dir]=nil end)
---@field iterate_items fun(state:stube.RoutingState, f:fun(item:stube.TubedItem, dir:integer?):nil) Used when deleting all items or something
---@field speed number Delay between updates, but routing nodes always update after tubes
