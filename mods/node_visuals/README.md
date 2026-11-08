# Node Visuals API

A Skyblock Zero original mod that provides general utility for attaching visual entities to node faces that automatically align, orient, and rotate according to the node's `facedir` (param2).

Offsets are node-local: `x` = right, `y` = up, `z` = out of the front face.

## Typical usage (single display)

``` lua
local OPTS = { offset = { x = 0, y = 0, z = 0.51 }, size = { x = 0.6, y = 0.6 } }

local function respawn(pos)
    node_visuals.remove_visuals(pos)
    node_visuals.set_visual(pos, item_name_of(pos), OPTS)
end

core.register_node("mod:node", {
    paramtype2 = "facedir",
    on_rotate = node_visuals.on_rotate(respawn),
    on_destruct = function(pos) node_visuals.remove_visuals(pos) end,
})

-- Create, update or remove the display to match an item name ("" removes it).
-- Call on inventory changes and from a run_at_every_load LBM.
node_visuals.set_visual(pos, item_name, OPTS)
```

## Functions

- `set_visual(pos, item_name, opts)` - idempotent ensure-one-display. Does not move or rotate an existing one.
- `spawn_visual(pos, param2, item_name, opts)` - spawn one visual. `opts.staticdata` goes to the entity's `on_activate`.
- `find_visuals(pos, entity_name)` - ObjectRefs owned by a node.
- `remove_visuals(pos, entity_name)`
- `on_rotate(respawn)` - screwdriver callback: swap param2, call `respawn(pos)`.
- `get_visual_properties(item_name, size, node_size)` - entity properties that show an item.
- `get_inventory_image(item_name)`, `is_3d_node(item_name)` - item rendering helpers.
- `get_facedir`, `get_object_rotation`, `get_node_vectors` - facedir math.

Visuals are matched to their node by the entity's `parent_pos`, so custom entities must persist `parent_pos` in their staticdata.

`node_visuals:display` is not pointable, so clicks reach the node.

Rotate by respawning, not by moving the entity: clients interpolate moved entities, which looks loose.
