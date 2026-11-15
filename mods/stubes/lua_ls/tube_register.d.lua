---@meta tube_register

--- Tube capacity is always <the number of connections>+1
---@class stube.TubeDef
---@field textures table
---@field speed number The amount of time between updates, lower is faster
---@field should_update fun(tube_hpos:integer, tube_state:stube.TubeState, node:Node.get):boolean
---@field get_next_pos_and_node fun(tube_hpos:integer, tube_state:stube.TubeState, dir:integer):vector, Node.get
