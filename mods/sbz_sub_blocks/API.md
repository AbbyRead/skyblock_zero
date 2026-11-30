# SBZ Sub-Blocks: API Reference

Reference for everything other mods and tools can call or read. For the design
rationale and internals, see [ARCHITECTURE.md](ARCHITECTURE.md).

Contents:

1. [Quick start](#1-quick-start)
2. [Conventions](#2-conventions)
3. [Public functions](#3-public-functions)
4. [Public tables and flags](#4-public-tables-and-flags)
5. [Submodule reference](#5-submodule-reference)
6. [What registration creates](#6-what-registration-creates)
7. [Group reference](#7-group-reference)
8. [Recipes](#8-recipes)
9. [Cookbook](#9-cookbook)

Stability: functions and tables documented in sections 3 and 4 are the
intended integration surface. Section 5 exposes internals that other mods may
use, but they are more likely to change. Anything prefixed with an underscore
(such as `_shape_info`) is semi-private.

---

## 1. Quick start

```lua
-- Register the full node first.
core.register_node("mymod:marble", {
    description = "Marble",
    tiles = { "mymod_marble.png" },
    groups = { cracky = 2 },
})

-- Derive all 21 shapes. Default options are fine for most nodes.
sbz_sub_blocks.register("mymod:marble")
```

After this call you have `mymod:marble_slab`, `mymod:marble_stair`, ... and
the matching crafting recipes.

`mod.conf` for a dependent mod:

```
depends = sbz_sub_blocks
```

## 2. Conventions

- **Sub-block names** are `<base name>_<shape>`, for example
  `mymod:marble_stair`. The shape suffix is one of the 21 names in
  [section 4.1](#41-shape-names).
- **Facedir** means the 0-23 orientation value, `param2 % 32`.
- **Color bits** are `param2 - facedir`. Sub-blocks use `colorfacedir` when the
  base node has any color paramtype2, and `facedir` otherwise.
- **Axis strings** are `"+X"`, `"-X"`, `"+Y"`, `"-Y"`, `"+Z"`, `"-Z"`.
- **Shape index** is the integer used inside `octants` (1-23). Convert with
  `octants.SHAPE_STRINGS` and `octants.SHAPE_INDEX_BY_NAME`.
- **Octant mask** is an 8-bit integer; bit N means clump N is filled.
- **Tile order** is Luanti's: `+Y -Y +X -X +Z -Z`.
- **Load time.** `register` must run while the game loads, after the base node
  exists. It registers nodes, LBMs, crafts, and an `on_joinplayer` callback.

## 3. Public functions

### `sbz_sub_blocks.register(name, reg_def)`

Creates every shape node for an existing full node.

| Parameter | Type | Description |
|---|---|---|
| `name` | string | Registered node name. Must exist in `core.registered_nodes` (asserted). |
| `reg_def` | table, `"leveled"`, or nil | Options. See below. |

Returns nothing. Raises an error if `name` is not a registered node.

#### `reg_def` fields

| Field | Type | Default | Description |
|---|---|---|---|
| `leveled` | boolean | `false` | Also register `<name>_leveled` and set the `cnc_leveled` group. The string `"leveled"` is shorthand for `{ leveled = true }`. |
| `align` | boolean | auto | Force world-aligned (`true`) or node-aligned (`false`) textures. If unset, `textures.default_align(def)` decides. |
| `tiles` | table | base `tiles` | Override the tile list the sub-blocks start from. |
| `tex` | table | `nil` | Legacy hand-tiled textures: `stair_front`, `stair_side`, `stair_cross`. Only used when the inner-texture path does not apply (no `inner_tiles` on the base). |
| `rotation_offset` | integer | `0` | Extra 90-degree steps added to every shape's offset. |
| `rotation_offsets` | table | `{}` | Per-shape override: `{ stair = 1 }`. **Replaces** the default offset for that shape (the scalar `rotation_offset` still adds on top). |
| `corner_style_shapes` | table | `{}` | Per-shape override of corner vs. flat-on facing: `{ cubby = true }`. |

#### Fields read from the base node definition

| Field | Effect |
|---|---|
| `description` | Prefix of every sub-block description. |
| `tiles` | Base textures (padded to 6 faces). |
| `inner_tiles` | If present, enables inner-texture compositing and defaults textures to node-aligned. |
| `paramtype2` | Any of `color`, `colorfacedir`, `color4dir`, `colorwallmounted`, `colordegrotate` makes sub-blocks `colorfacedir`. |
| `groups` | Copied to sub-blocks (filtered for machines). `groups.sbz_machine == 1` enables attribute filtering. |
| `sounds` | `place` and `place_failed` sounds are played during placement. |
| `recycle_into`, `recycle_type` | Drive the recycle recipes. See [section 8](#8-recipes). |
| `info_extra` | String or list. The CNC note is appended to it. |
| Everything else | Copied as-is for non-machine bases. For machine bases only the keys in `SAFE_KEYS` survive. |

#### Side effects

- Registers 21 shape nodes, 3 legacy alias nodes, and 3 LBMs per call (see
  [section 6](#6-what-registration-creates)), plus `<name>_leveled` if enabled.
- Registers crafting recipes.
- Calls `core.override_item` on the base node: adds groups `cnc` and
  `cnc_leveled`, and appends a CNC note to `info_extra`.
- Fills `sbz_sub_blocks._shape_info` for each new node.

Examples:

```lua
-- Defaults.
sbz_sub_blocks.register("mymod:marble")

-- Leveled variant too.
sbz_sub_blocks.register("mymod:dirt", "leveled")

-- Custom offsets and legacy textures.
sbz_sub_blocks.register("mymod:brick", {
    rotation_offset = 1,
    rotation_offsets = { stair = 3 },
    corner_style_shapes = { cubby = true },
    tex = {
        stair_front = "mymod_brick_front.png",
        stair_side = "mymod_brick_side.png",
        stair_cross = "mymod_brick_cross.png",
    },
})
```

### `sbz_sub_blocks.place_shape_direct(pos, item_name, facedir_bits, color_bits)`

Places a sub-block at `pos` with an explicit orientation. Intended for
machines and other non-player placers. Skips the raycast, click geometry,
merge logic, protection checks, and item consumption.

| Parameter | Type | Description |
|---|---|---|
| `pos` | vector | Target position. Must be `buildable_to`. |
| `item_name` | string | A registered sub-block name, such as `mymod:marble_stair`. |
| `facedir_bits` | integer, optional | 0-23. Default `0`. |
| `color_bits` | integer, optional | Added to the facedir to form `param2`. Default `0`. |

Returns `true` on success, or `false, reason`. Reasons:

| Reason string | Cause |
|---|---|
| `"not a registered sub-block shape"` | `item_name` is not in `_shape_info`. |
| `"facedir_bits must be an integer 0-23"` | Non-integer or out of range. |
| `"target position isn't buildable_to"` | Target node is not replaceable. |

On success it sets the node and plays the node's `place` sound at `pos`. The
caller must check `core.is_protected` and take the item from any inventory.

```lua
-- Place an upright stair, protection checked by the caller.
if not core.is_protected(pos, owner) then
    local ok, why = sbz_sub_blocks.place_shape_direct(pos, "mymod:marble_stair", 0)
    if not ok then core.log("warning", "place failed: " .. why) end
end
```

### `sbz_sub_blocks.register_leveled_node(name, def, reg_def)`

Registers `<name>_leveled`. Called by `register` when `reg_def.leveled == true`.
Can be called directly, but then the `cnc_leveled` group is the caller's
responsibility. **Experimental**; see
[ARCHITECTURE.md, section 14](ARCHITECTURE.md#14-known-gaps-and-things-to-verify).

The leveled node is a copy of `def` with description `<desc> - Leveled`,
`drawtype = "nodebox"`, `paramtype2 = "leveled"`, a `leveled` nodebox
spanning the full cube, `sunlight_propagates = true`,
`use_texture_alpha = "clip"`, and `is_ground_content = false`.

### `sbz_sub_blocks:leveled_node_tool` (item)

A craftitem that raises and lowers leveled nodes. It is registered by
`leveled.lua` and is hidden from the creative inventory.

| Action | Effect |
|---|---|
| Place | +1 step |
| Dig | -1 step |
| Sneak + action | 2 steps |
| Aux + action | 2 steps, radius 5, same Y plane, linear falloff |
| Aux + Sneak + action | As above with radius 30 |
| Zoom + action | Removes the node |

A step is 8 level units. Range is 10 and liquids are pointable.

## 4. Public tables and flags

### 4.1 Shape names

`slab`, `stair`, `chevron`, `corner`, `notched`, `hinge`, `checkered`,
`sconce`, `step`, `boot`, `cubby`, `clump`, `hateful_bow`, `hedgehog`,
`triple_diagonal`, `triple_notched`, `triagonal`, `triagonally_notched`,
`lefty`, `righty`, `rabbit`.

For sizes, complements, and defaults for each, see the shape inventory in
[ARCHITECTURE.md, section 3](ARCHITECTURE.md#shape-inventory).

### 4.2 `sbz_sub_blocks._shape_info`

`table<string, ShapeInfo>`, keyed by sub-block node name. Populated by
`register`. Use it to test whether a node is a sub-block and to find its base.

| Field | Type | Description |
|---|---|---|
| `base` | string | Name of the full node. |
| `shape` | string | Shape name. |
| `rotation_offset` | integer | Effective 90-degree offset (already combined). |
| `corner_style` | boolean or nil | Resolved corner style. |
| `facing_mode` | string | `"corner"`, `"side"`, `"slab"`, or `"flat"`. |

Legacy alias nodes are **not** in this table.

```lua
local info = sbz_sub_blocks._shape_info[core.get_node(pos).name]
if info then
    core.chat_send_all(info.base .. " cut as " .. info.shape)
end
```

For a check that does not depend on a semi-private table, test
`core.get_item_group(name, "sub_block") > 0`.

### 4.3 Tunables

| Name | Type | Default | Description |
|---|---|---|---|
| `sbz_sub_blocks.enable_smart_placement` | boolean | `true` | When `false`, `placement_and_rotation` falls back to plain `core.item_place` (no click-derived rotation). Merging still runs. |
| `sbz_sub_blocks.default_rotation_offsets` | `{[shape]=integer}` | see below | Per-shape 90-degree offset, game-wide. Read at registration time, so change it before calling `register`. |
| `sbz_sub_blocks.default_corner_style` | `{[shape]=boolean}` | see below | `true` = corner-fitting, `false` = side/flat-on. |
| `sbz_sub_blocks.default_facing_modes` | `{[shape]=string}` | see below | Fallback when `corner_style` is nil. |

Default rotation offsets: `corner=1, notched=1, clump=3, hinge=0, chevron=1,
checkered=0, sconce=0, boot=0, cubby=3, hateful_bow=0, hedgehog=0,
triple_diagonal=0, triple_notched=2, triagonal=3, triagonally_notched=1,
lefty=2, righty=0, rabbit=1, step=2`. Unlisted shapes (`slab`, `stair`) use 0.

Default corner style: `true` for every shape except `cubby` (`false`), with
`slab`, `stair`, and `step` unset.

### 4.4 `sbz_sub_blocks.facedir_axis_rotation`

`table<facedir, integer[9]>`. `facedir_axis_rotation[f][op]` is the facedir you
get by rotating facedir `f` about an axis:

| `op` | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
|---|---|---|---|---|---|---|---|---|---|
| Rotation | +X | +Y | +Z | -X | -Y | -Z | X180 | Y180 | Z180 |

Color bits are not part of this table; strip them first.

```lua
local f = node.param2 % 32
local color = node.param2 - f
node.param2 = color + sbz_sub_blocks.facedir_axis_rotation[f][2] -- 90 deg about +Y
```

### 4.5 Other

| Name | Description |
|---|---|
| `sbz_sub_blocks.S` | Translator for the `sbz_sub_blocks` textdomain. |
| `sbz_sub_blocks.shapes` | Module table, see [5.1](#51-sbz_sub_blocksshapes). |
| `sbz_sub_blocks.crafting` | Module table, see [5.2](#52-sbz_sub_blockscrafting). |
| `sbz_sub_blocks.rotation` | Module table, see [5.3](#53-sbz_sub_blocksrotation). |
| `sbz_sub_blocks.octants` | Module table, see [5.4](#54-sbz_sub_blocksoctants). |
| `sbz_sub_blocks.textures` | Module table, see [5.5](#55-sbz_sub_blockstextures). |

There are no events or callbacks for observing merges or placements.

## 5. Submodule reference

### 5.1 `sbz_sub_blocks.shapes`

Pure data.

| Field | Type | Description |
|---|---|---|
| `NODE_BOXES` | `{[shape]=number[][]}` | Fixed nodebox lists, each box `{x1,y1,z1,x2,y2,z2}`. |
| `SHAPE_LIST` | `string[]` | Sorted shape names, derived from `NODE_BOXES`. |
| `SHAPE_HUMAN_NAMES` | `{[shape]=string}` | Translated display names. |
| `OLD_SHAPE_NAMES` | `{[shape]=string}` | `corner="stair_outer"`, `notched="stair_inner"`, `chevron="half_stair"`. |

### 5.2 `sbz_sub_blocks.crafting`

| Member | Signature | Description |
|---|---|---|
| `register_backcrafts_for_node` | `(node_name, shape_list)` | Registers all back-crafting recipes for one base node. Called by `register`. Creates its own dedup table. |
| `register_backcraft` | `(node_name, shape_suffix, sub_block_name, registered_combos)` | Registers recipes for one shape. Pass one fresh `{}` as `registered_combos` per base node. |
| `RECIPE_FRACTION` | `{[shape]={numerator, denominator}}` | Size of each shape as a fraction of a full block. Intended for reference by the CNC machine and recipes. |

### 5.3 `sbz_sub_blocks.rotation`

| Member | Signature | Returns | Description |
|---|---|---|---|
| `placement_and_rotation` | `(itemstack, placer, pointed_thing, rotation_offset, facing_mode)` | itemstack | Places with click-derived rotation. Falls back to plain `core.item_place` if `placer` is nil or smart placement is off. |
| `raycast_facedir` | `(pointed_thing, facing_mode)` | facedir or nil | Orientation implied by the hit. `pointed_thing` needs `under`, `intersection_point`, and `intersection_normal`. Returns nil if any is missing. |
| `apply_rotation_offset` | `(param2, steps)` | param2 | Rotate `steps` x 90 degrees within the facedir group. Expects a bare facedir (0-23). |
| `resolve_facing_mode` | `(shape, corner_style)` | string | See [ARCHITECTURE.md, section 6](ARCHITECTURE.md#facing-mode-resolution). |
| `get_rotation_check_order` | `(start_facedir)` | `integer[24]` | Walk-ordered facedirs starting at `start_facedir`. **Do not mutate**; it is the shared precomputed table. |
| `ROTATION_CHECK_ORDER` | `integer[24][]` | - | Backing table, indexed `start_facedir + 1`. |
| `find_facedir` | `(normal, up, right)` | facedir or nil | Axis strings in, facedir out. |
| `get_facedir_normal` | `(facedir)` | axis string or nil | The reference face normal of a facedir. |
| `WUV_FRAME_BY_NORMAL` | `{[axis_enum]={u,v,facedir}}` | - | W/U/V frames. Axis enums are `P_X=1 P_Y=2 P_Z=3 M_X=4 M_Y=5 M_Z=6`. Not used internally. |

Facing modes: `"corner"`, `"side"`, `"flat"`, `"slab"`.

### 5.4 `sbz_sub_blocks.octants`

Shape-merge data model. Functions work on shape *indices*, not names.

#### Tables

| Member | Description |
|---|---|
| `SHAPE_STRINGS` | `{[index]=name}`. Indices 1-23, `air` = 1, `full` = 23. |
| `SHAPE_INDEX_BY_NAME` | `{[name]=index}`. |
| `OCTANT_MASKS_BY_SHAPE` | `{[index]={mask_fd0, ..., mask_fd23}}`; Lua arrays, so facedir `f` is at position `f + 1`. |
| `SHAPE_DATA_BY_OCTANT_MASK` | `{[mask]={ {shape_index, facedir_bits}, ... }}`. |
| `BINARY_XYZ_OFFSETS_BY_CLUMP_IDS` | `{[clump_id]=xyz_bits}` where xyz bits = `x*4 + y*2 + z`. |
| `AXIS_SQUARE_ORDER` | Axes spanning each face's plane: `y={"x","z"}`, `x={"y","z"}`, `z={"x","y"}`. |
| `PALETTE_8_TO_256` | Extended-palette index matching each of the 8 `colorfacedir` colors. |

`CLUMP_IDS_BY_BINARY_XYZ_OFFSETS` is local to `octants.lua` and is not exported.

#### Functions

| Function | Signature | Returns |
|---|---|---|
| `get_octant_mask_by_shape_index` | `(shape_index, facedir_bits?)` | mask or nil. `facedir_bits` defaults to 0. |
| `find_shape_indices_by_octant_mask` | `(mask)` | array of `{shape_index, facedir_bits}` or nil. |
| `find_shape_index_by_octant_mask` | `(mask)` | first `{shape_index, facedir_bits}` or nil. |
| `combine_shapes_by_index` | `(index_a, facedir_a, index_b, facedir_b)` | `new_mask, matches`; or nil if the two overlap, if the union has no named shape (then `matches` is nil), or if either input is unknown. |
| `add_clump_to_shape` | `(shape_index, facedir_bits, clump_id)` | `new_mask, matches`, or nil if the clump is already present or the shape is unknown. |
| `try_merge_shape` | `(itemstack, placer, full_block_name, pointed, is_neighbor_retry?)` | updated itemstack or nil. Swaps the node on success. |
| `try_merge_clump` | `(itemstack, placer, full_block_name, pointed, is_neighbor_retry?)` | updated itemstack or nil. Swaps the node on success. |

`try_merge_*` are the two entry points used by `on_place`. They mutate the
world and consume an item (outside creative mode), so they are not suitable for
queries. Use `combine_shapes_by_index` and `add_clump_to_shape` for those.

```lua
local o = sbz_sub_blocks.octants
local I = o.SHAPE_INDEX_BY_NAME

-- Two opposite slabs make a full block.
local mask, matches = o.combine_shapes_by_index(I.slab, 0, I.slab, 20)
assert(mask == 0xFF and matches[1].shape_index == I.full)

-- Adding a clump to a lone clump yields a step.
local mask2, m2 = o.add_clump_to_shape(I.clump, 0, 1)
assert(o.SHAPE_STRINGS[m2[1].shape_index] == "step")
```

### 5.5 `sbz_sub_blocks.textures`

| Member | Signature | Returns | Description |
|---|---|---|---|
| `set_textures` | `(images, align_world)` | tiledef[] | Normalizes each tile to a tiledef with `backface_culling = true` and optional `align_style = "world"`. |
| `default_align` | `(def)` | boolean | Default world-alignment decision for a node def. |
| `expand_tiles` | `(tiles)` | tiles | Pads to 6 entries by repeating the last. Returns input unchanged if empty or already 6+. |
| `composite_face` | `(outer, inner, quadrants)` | string | Overlays the listed quadrants (1-4) of `inner` onto `outer`. Returns the plain outer name if `quadrants` or `inner` is nil. |
| `apply_shape_tiles` | `(def_copy, reg_def, shape, tex, inner_tiles)` | nothing | Mutates `def_copy.tiles` for a shape. |
| `SHAPE_INNER_QUADRANTS` | `{[shape]={[face]={quadrants}}}` | - | Quadrant table. Faces in tile order `+Y -Y +X -X +Z -Z`. |
| `COLOR_PARAMTYPE2` | `{[paramtype2]=true}` | - | Set of color paramtype2 values. |

Quadrants number `1 2 / 3 4` (top-left, top-right, bottom-left, bottom-right).
`inner_tiles` textures are expected to be 16x16.

## 6. What registration creates

For one `sbz_sub_blocks.register("mod:name", ...)` call:

| Registered | Count | Name |
|---|---|---|
| Shape nodes | 21 | `mod:name_<shape>` |
| Legacy alias nodes | 3 | `mod:name_stair_outer`, `mod:name_stair_inner`, `mod:name_half_stair` |
| LBMs | 3 | `sbz_sub_blocks:convert_legacy_<id>`, where `<id>` is the legacy node name with non-word characters turned into `_` |
| Leveled node | 0 or 1 | `mod:name_leveled` |
| Crafts | many | See [section 8](#8-recipes) |

Once per game (not per call): `sbz_sub_blocks:leveled_node_tool` and one
`on_joinplayer` inventory migrator.

Shape node details:

- `drawtype = "nodebox"`, `paramtype = "light"`, `is_ground_content = false`,
  `node_placement_prediction = ""`.
- Callbacks: `on_place` (smart placement and merging) and `on_rotate`
  (delegates to `pipeworks.on_rotate`).
- Description: `<base description> <human shape name>`.
- `ui_sort_recipe = 21`.

Legacy alias nodes have an empty description, `drop` pointing at the new shape
node, and `_doc_items_create_entry = false`.

## 7. Group reference

| Group | On | Meaning |
|---|---|---|
| `<shape>` (for example `slab`) | Shape nodes | Value 1. Identifies the shape. |
| `sub_block` | Shape nodes | Value 1. Marks any sub-block. |
| `cnc` | Shape nodes and base node | Value 1. Accepted by the CNC machine. |
| `cnc_leveled` | Base node | 1 if registered with `leveled`, else 0. |
| `ui_decor` | Leveled node tool | UI categorization. |
| `not_in_creative_inventory` | Leveled node tool | Hidden from creative. |

Machine bases (`groups.sbz_machine == 1`) only pass these groups to their
shapes: `cracky choppy crumbly snappy oddly_breakable_by_hand dig_immediate
unbreakable level handy pickaxey matter antimatter strange charged flammable
explody slippery transparent moss_growable ud_param2_colorable falling_node
float radioactive weak_radioactive cold gravity antigravity sand soil plant
ore silktouch burn`. For machine bases the top-level keys that survive are
`description drawtype paramtype paramtype2 place_param2 sunlight_propagates
use_texture_alpha is_ground_content node_placement_prediction tiles
overlay_tiles special_tiles inner_tiles sounds groups drop walkable pointable
diggable buildable_to climbable light_source info_extra damage_per_second
post_effect_color`.

## 8. Recipes

All are registered per base node by `crafting.register_backcrafts_for_node`.
Sizes come from `RECIPE_FRACTION`; "eighths" below are fractions of a block.

**Combine (shapeless).** Complementary shapes become one full block. Requires
both nodes to exist.

| Inputs | Output |
|---|---|
| stair + step | 1 block |
| 2 chevron + step | 1 block |
| corner + chevron | 1 block |
| notched + clump | 1 block |
| boot + cubby | 1 block |
| triple_diagonal + triple_notched | 1 block |
| triagonal + triagonally_notched | 1 block |
| rabbit + hateful_bow | 1 block |

**Recycle (single input).** One sub-block yields `numerator * (amount /
denominator)` of the base node's `recycle_into` item, for example one `stair`
(3/4) of a node with `recycle_into = "sbz_resources:matter_dust 8"` yields 6
dust. Skipped when:

- `recycle_type` is not nil, `"normal"`, or `"regular"` (for example grinding),
- `recycle_into` is missing or empty, or
- `amount < denominator` or `amount % denominator ~= 0`.

**Recombine (shapeless).** `denominator * m` copies of one shape produce
`numerator * m` blocks, for `m = 1 .. floor(8 / denominator)`:

| Shape fraction | Inputs | Outputs |
|---|---|---|
| 1/2 (slab, hinge, checkered, sconce, hedgehog, lefty, righty) | 2, 4, 6, 8 | 1, 2, 3, 4 |
| 1/4 (step, hateful_bow, triagonal) | 4, 8 | 1, 2 |
| 3/4 (stair, triagonally_notched, rabbit) | 4, 8 | 3, 6 |
| 1/8 (clump) | 8 | 1 |
| 3/8 (chevron, boot, triple_diagonal) | 8 | 3 |
| 5/8 (corner, cubby, triple_notched) | 8 | 5 |
| 7/8 (notched) | 8 | 7 |

## 9. Cookbook

### Add shapes for a family of nodes

```lua
for _, name in ipairs({ "mymod:marble", "mymod:granite", "mymod:basalt" }) do
    sbz_sub_blocks.register(name)
end
```

### Detect a sub-block and get its full node

```lua
local function full_node_of(nodename)
    local info = sbz_sub_blocks._shape_info[nodename]
    return info and info.base or nodename
end
```

### Change a shape's default rotation for one material

```lua
-- The stair art for this node is drawn rotated a quarter turn.
sbz_sub_blocks.register("mymod:odd_brick", {
    rotation_offsets = { stair = 1 },
})
```

### Build a node with per-shape inner textures

```lua
core.register_node("mymod:circuit", {
    description = "Circuit Block",
    tiles = { "mymod_circuit_outer.png" },
    inner_tiles = { "mymod_circuit_inner.png" },
    groups = { cracky = 2 },
})
-- Cut faces show the inner texture in the correct quadrants.
sbz_sub_blocks.register("mymod:circuit")
```

### Cut a block from a script

```lua
-- Place a slab upright, color index 0, then read it back.
local pos = vector.new(0, 10, 0)
if sbz_sub_blocks.place_shape_direct(pos, "mymod:marble_slab", 0, 0) then
    local info = sbz_sub_blocks._shape_info[core.get_node(pos).name]
    assert(info.shape == "slab")
end
```

### Visualize the mask tables

```
python3 util/generate_visualizations_html.py   # writes bitmask_isometric_visuals.html
python3 util/generate_visualizations_png.py    # needs cairosvg and Pillow
```
