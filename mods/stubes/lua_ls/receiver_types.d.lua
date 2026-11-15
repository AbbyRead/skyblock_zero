---@meta receiver_types

--- Used for compatibility with different kinds of receivers
--- see stube.register_receiver_type
---@class stube.ReceiverTypeDef
---@field is_receiver fun(node: Node.get): boolean
---@field can_connect_to_receiver fun(node: Node.get, tube_dir: integer, as_output: boolean): boolean as_output means if the receiver is an output
---@field receive_item fun(item: stube.TubedItem, from_pos: ivec, pos: ivec, node: Node.get, dir: integer):boolean Returns if it should delete the item from itself. Otherwise it can change item.stack. If it's nil or empty, it's the callers job to destroy that tubed item. from_pos may be the same as `pos`, from_pos is only used in things like pipeworks
---@field edit_node_def (fun(name: string, def: table):nil)? Example: Lets say you want to make STubes receive items from pipeworks, you would add relevant functions to the definition (so def.tube = {...}), `name` MAY NOT BE A VALID NODE NAME
