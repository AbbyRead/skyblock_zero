# SBZ Sub-Blocks: Architecture

This document explains how `sbz_sub_blocks` is put together and why. For the
function-level reference, see [API.md](API.md).

Contents:

1. [What the mod does](#1-what-the-mod-does)
2. [Module map and load order](#2-module-map-and-load-order)
3. [Core concepts](#3-core-concepts)
4. [Registration pipeline](#4-registration-pipeline)
5. [Placement pipeline](#5-placement-pipeline)
6. [Rotation system](#6-rotation-system)
7. [Merge system](#7-merge-system)
8. [Texture system](#8-texture-system)
9. [Crafting system](#9-crafting-system)
10. [Legacy migration](#10-legacy-migration)
11. [Leveled nodes](#11-leveled-nodes)
12. [Developer tooling](#12-developer-tooling)
13. [Maintenance checklists](#13-maintenance-checklists)
14. [Known gaps and things to verify](#14-known-gaps-and-things-to-verify)

---

## 1. What the mod does

Given any full-size node, `sbz_sub_blocks.register(name, reg_def)` derives a
family of **21 sub-block nodes** from it, one per 2x2x2 shape (slab, stair,
chevron, ...). Each shape is some subset of the eight half-size cubes ("clumps")
that make up a full node.

On top of that the mod provides:

- **Smart placement.** Orientation comes from *where on the clicked face* the
  player clicked, not from the camera direction.
- **Shape merging.** Placing a sub-block into a cell that already holds a
  compatible sub-block of the same material merges the two into whatever shape
  the union makes, up to a full block. Placing a clump fills the empty octant
  at the click location.
- **Back-crafting.** Every shape can be recombined into full blocks, and can be
  recycled into the base node's `recycle_into` components.
- **Inner-texture compositing.** Nodes with `inner_tiles` get per-shape
  textures built with `[combine` so cut faces look correct.
- **Legacy migration.** Old `stair_outer` / `stair_inner` / `half_stair` nodes
  and inventory items are converted automatically.
- **Leveled variants (experimental).** An optional `_leveled` node and a tool
  that edits levels.

The mod began as a fork of the Minetest Game `stairs` mod but contains none of
its code any more (see `README.md` and `COPYRIGHT.md`).

## 2. Module map and load order

| File | Lines | Responsibility |
|---|---|---|
| `init.lua` | 21 | Creates the `sbz_sub_blocks` global, loads modules in order. |
| `shapes.lua` | 205 | Nodebox definitions, human-readable names, legacy name map. Pure data. |
| `crafting.lua` | 167 | Back-crafting recipe registration (combine, recycle, recombine). |
| `rotation.lua` | 622 | Facedir lookup tables, click-to-orientation math, rotation search order. |
| `octants.lua` | 684 | Bitmask model of every shape/orientation, merge logic, clump placement. |
| `textures.lua` | 215 | Tile normalization and per-shape inner-texture compositing. |
| `leveled.lua` | 198 | `_leveled` node variant and the Leveled Node Tool. |
| `register.lua` | 442 | `sbz_sub_blocks.register`, `on_place`, legacy aliases, LBMs, migration. |
| `util/*.py` | - | Offline visualizers for the octant mask tables. |

`init.lua` loads files with `dofile` in this exact order:

```
shapes -> crafting -> rotation -> octants -> textures
       -> (sbz_sub_blocks._shape_info = {}) -> leveled -> register
```

Why the order matters:

- `rotation.lua` publishes `sbz_sub_blocks.facedir_axis_rotation`,
  `default_rotation_offsets`, `default_corner_style`, `default_facing_modes`
  and `enable_smart_placement` as a side effect of loading. `register.lua`
  reads `facedir_axis_rotation` at load time.
- `octants.lua` captures `sbz_sub_blocks.rotation` at load time, so `rotation`
  must already be assigned.
- `leveled.lua` captures `sbz_sub_blocks.textures`.
- `register.lua` goes last because it pulls every other module into locals and
  defines the public `register` and `place_shape_direct` functions.

Module dependency graph (arrow = "uses"):

```
                    +----------+
                    | init.lua |
                    +----+-----+
                         |
   +---------------------+----------------------+
   |                     |                      |
   v                     v                      v
+--------+          +---------+            +-----------+
| shapes |<---------| register|----------->| crafting  |
+--------+          +----+----+            +-----------+
                         |
        +----------------+----------------+
        |                |                |
        v                v                v
  +----------+     +----------+     +----------+
  | rotation |<----| octants  |     | textures |<--- leveled
  +----------+     +----------+     +----------+
```

`octants` also reads `sbz_sub_blocks._shape_info` at runtime (not load time),
which `register.lua` populates.

### External dependencies

| Dependency | How it is used |
|---|---|
| `sbz_ui` | Only declared dependency (`mod.conf`). |
| `pipeworks` | `shared_on_rotate` delegates to `pipeworks.on_rotate`. Not declared in `mod.conf`. |
| `unifieddyes` | `unifieddyes.def{}` supplies the colored-node fields for every shape. Not declared in `mod.conf`. |
| LuaJIT `bit` library | Bit operations on octant masks. |
| CNC machine | Lives outside this mod; it reads the `cnc` and `cnc_leveled` groups set here. |
| `sbz_resources` | Only appears as example data in a comment; no code dependency. |

`pipeworks` and `unifieddyes` are used unconditionally but are not listed in
`depends`. They presumably arrive transitively through `sbz_ui`, which is worth
confirming (see [section 14](#14-known-gaps-and-things-to-verify)).

## 3. Core concepts

**Base node.** The full-size node passed to `register`. It must already be
registered. Sub-block names are derived from it as `<base>_<shape>`.

**Shape.** One of 21 named subsets of the 2x2x2 grid. The nodebox for each is
written in a compact string notation in `shapes.lua` (see below).

**Clump.** One of the 8 half-size cubes in a cell. Clumps have IDs 0-7.

**Octant mask.** An 8-bit integer where bit N is set if clump N is filled.
`0x00` is air, `0xFF` is a full block. Each shape at each of the 24 facedirs
has exactly one mask.

**Facedir.** The low 5 bits of `param2` (values 0-23). For color nodes the
remaining high bits hold the color.

**param2 layout** for `colorfacedir` sub-blocks:

```
 bit: 7 6 5 | 4 3 2 | 1 0
      color |  face | rot
      (3b)  | (axis)| (4 values)
```

`facedir = param2 % 32` (0-23) and `color_bits = param2 - facedir`. The mod
never touches color bits except to carry them through merges.

### Nodebox notation

`shapes.lua` writes boxes as strings and decodes them at load time. Each box is
six symbols, `xyz` minimum then `xyz` maximum. `+` is 0.5, `-` is -0.5, `0` is
0.0. Boxes are separated by `|` and the two corners by `,`; both are ignored by
the decoder, so they are purely for readability.

```
slab  = "---,+0+"           -> x -0.5..0.5, y -0.5..0.0, z -0.5..0.5
stair = "---,+0+|-00,+++"   -> slab, plus the upper +Z half
```

### Clump IDs

Clump IDs are *not* the same as the xyz binary offset. The two mappings are
`BINARY_XYZ_OFFSETS_BY_CLUMP_IDS` and `CLUMP_IDS_BY_BINARY_XYZ_OFFSETS` in
`octants.lua`.

```
   Clump ID layout (viewed from above, +X right, +Z up)

       Top (y=1)      Bottom (y=0)
      +-----+-----+  +-----+-----+
      |  7  |  6  |  |  3  |  2  |   +Z
      +-----+-----+  +-----+-----+    ^
      |  5  |  4  |  |  1  |  0  |    |
      +-----+-----+  +-----+-----+    +--> +X
```

So the x bit is the *low* bit of the ID in inverted form (even IDs are on the
+X side), which is why the nudge code shifts right to move toward +X.

### Shape inventory

The 21 shapes, their size in eighths of a block, and their complement (the
shape that fills the rest of the block, in some orientation):

| Shape | Eighths | Complement | Default rot. offset | Facing mode | Legacy suffix |
|---|---|---|---|---|---|
| `boot` | 3/8 | `cubby` | 0 | corner | - |
| `checkered` | 4/8 | `checkered` | 0 | corner | - |
| `chevron` | 3/8 | `corner` | 1 | corner | `_half_stair` |
| `clump` | 1/8 | `notched` | 3 | corner | - |
| `corner` | 5/8 | `chevron` | 1 | corner | `_stair_outer` |
| `cubby` | 5/8 | `boot` | 3 | side | - |
| `hateful_bow` | 2/8 | `rabbit` | 0 | corner | - |
| `hedgehog` | 4/8 | `hedgehog` | 0 | corner | - |
| `hinge` | 4/8 | `hinge` | 0 | corner | - |
| `lefty` | 4/8 | `lefty` | 2 | corner | - |
| `notched` | 7/8 | `clump` | 1 | corner | `_stair_inner` |
| `rabbit` | 6/8 | `hateful_bow` | 1 | corner | - |
| `righty` | 4/8 | `righty` | 0 | corner | - |
| `sconce` | 4/8 | `sconce` | 0 | corner | - |
| `slab` | 4/8 | `slab` | 0 | slab | - |
| `stair` | 6/8 | `step` | 0 | side | - |
| `step` | 2/8 | `stair` | 2 | side | - |
| `triagonal` | 2/8 | `triagonally_notched` | 3 | corner | - |
| `triagonally_notched` | 6/8 | `triagonal` | 1 | corner | - |
| `triple_diagonal` | 3/8 | `triple_notched` | 0 | corner | - |
| `triple_notched` | 5/8 | `triple_diagonal` | 2 | corner | - |

`octants.lua` adds two pseudo-shapes, `air` (mask `0x00`) and `full`
(mask `0xFF`), giving 23 shape indices. They have no nodes of their own; they
exist so the merge math has identities at both ends.

These facts were cross-checked while writing this document: every shape's
nodebox covers exactly as many clump cells as its mask popcount and as its
`RECIPE_FRACTION` entry; every complement pair sums to 8/8; and no two shapes
share a mask value.

## 4. Registration pipeline

Entry point: `sbz_sub_blocks.register(name, reg_def)` in `register.lua`.

```
register(name, reg_def)
  |
  +-- def = core.registered_nodes[name]           (assert: must exist)
  +-- reg_def = normalize_reg_def(def, reg_def)   (defaults, "leveled" sugar)
  |
  +-- for each shape in SHAPE_LIST (sorted):
  |     register_shape_node(...)
  |       +-- copy def; if sbz_machine base: filter_safe_attributes
  |       +-- add groups: <shape>=1, cnc=1, sub_block=1
  |       +-- expand_tiles(...)                    (pad tiles to 6 faces)
  |       +-- ui_sort_recipe = 21
  |       +-- resolve rotation offset + facing mode
  |       +-- unifieddyes.def{ nodebox, callbacks, tiles ... }
  |       +-- apply_shape_tiles(...)               (inner-texture composite)
  |       +-- core.register_node("<name>_<shape>")
  |       +-- _shape_info["<name>_<shape>"] = {...}
  |       +-- register_legacy_alias(...)           (3 shapes only)
  |
  +-- crafting.register_backcrafts_for_node(name, SHAPE_LIST)
  +-- if reg_def.leveled == true: register_leveled_node(...)
  +-- add_cnc_metadata(...)  (core.override_item on the base node)
```

### Building each sub-block definition

1. **Copy** the base definition (`table.copy`).
2. **Filter** (machine bases only). If `def.groups.sbz_machine == 1`, every
   top-level key not in `SAFE_KEYS` is dropped and every group not in
   `SAFE_GROUPS` is dropped. This keeps cut machine blocks from inheriting
   machine behavior (callbacks, inventories, network groups). Non-machine bases
   are copied whole, so any callbacks on them carry over unless overwritten.
3. **Override** shape-specific fields via `unifieddyes.def{}`: nodebox drawtype,
   `paramtype = "light"`, `paramtype2` of `colorfacedir` (if the base uses any
   color paramtype2) or `facedir`, `on_place`, `on_rotate`, tiles,
   `node_placement_prediction = ""` (disables client prediction so the server
   decides the orientation), `is_ground_content = false`.
4. **Strip** `place_param2` if the paramtype2 is a facedir type, so it cannot
   fight the rotation logic.
5. **Description** is the base description plus the shape's human name.
6. **Tiles** are produced by `apply_shape_tiles` (see
   [section 8](#8-texture-system)).

### Resolving per-shape rotation and facing

For each shape, `register_shape_node` computes once and stores in
`_shape_info`:

```
rotation_offset = reg_def.rotation_offset
                + (reg_def.rotation_offsets[shape]
                   or default_rotation_offsets[shape]
                   or 0)
corner_style    = reg_def.corner_style_shapes[shape]
                  (else default_corner_style[shape])
facing_mode     = rotation.resolve_facing_mode(shape, corner_style)
```

Note the asymmetry: `rotation_offsets[shape]` *replaces* the default for that
shape, while the scalar `rotation_offset` is *added* on top of whichever value
is chosen.

### Side effects on the base node

`add_cnc_metadata` calls `core.override_item` on the base node to add the
`cnc` group, a `cnc_leveled` group (1 if leveled, else 0), and an extra
`info_extra` line saying the node can be cut with the CNC machine. The base
node's `groups` table is edited in place before the override.

## 5. Placement pipeline

Every sub-block node uses the same `on_place`, `shared_on_place` in
`register.lua`. It looks its metadata up from `_shape_info` by item name.

```
shared_on_place(itemstack, placer, pointed_thing)
  |
  | pointed_thing is not a node?  --> return itemstack
  | no _shape_info for item?      --> return itemstack
  |
  | placer.is_fake_player? (e.g. Deployer)
  |     --> random facedir 0-23, keep color bits,
  |         take 1 item unless creative, core.item_place_node
  |
  | raycast_pointed_node(placer)   -- own raycast, 10 nodes, skips
  |     |                             non-pointable and unknown nodes
  |     +-- nothing hit --> place_failed sound, return itemstack
  |
  | try_merge = (shape == "clump") and try_merge_clump or try_merge_shape
  |
  | merged = try_merge(itemstack, placer, base, hit)
  |
  | not merged and hit has intersection_point?
  |     --> retry with under/above swapped, normal negated,
  |         original_pointed = hit, is_neighbor_retry = true
  |
  | merged? --> return the updated itemstack
  |
  | expected_pos = under if it is buildable_to, else above
  | result = placement_and_rotation(...)   -- core.item_place + param2
  | node at expected_pos is our item? --> place sound, return result
  |                                  else place_failed sound, return itemstack
```

Design notes:

- **Why a custom raycast?** `pointed_thing` has no intersection point or
  normal, and the whole system depends on the exact click position on the
  face. The raycast uses the player's eye height and look direction.
- **Why retry on the neighbor?** A click on the *outer* surface of a cell is
  treated as "place next to this block". The neighbor sees the same face from
  the other side, so under/above swap and the normal flips. This lets a player
  merge into an adjacent partially-filled cell by clicking the shared face.
- **Why verify success?** The code does not trust the return value of
  `core.item_place`. It checks that the target position now holds the expected
  item before playing the success sound, and plays `place_failed` otherwise.
- **Fake players** cannot supply look direction, so they skip smart rotation
  and merging and get a random orientation.
- **Direct placement.** `sbz_sub_blocks.place_shape_direct` is a separate,
  non-player path. It takes an explicit facedir and skips the raycast, merge
  logic, protection checks, and item consumption.

## 6. Rotation system

All of this lives in `rotation.lua`.

### Lookup tables

| Table | Purpose |
|---|---|
| `facedir_axis_rotation[facedir][op]` | New facedir after rotating about an axis. `op` is 1-9: `+X +Y +Z -X -Y -Z X180 Y180 Z180`. Public. A `TODO` notes it could back a screwdriver replacement. |
| `FACEDIR_ORIENTATION[facedir]` | Each facedir as `{ normal, up, right }` in world axes. Private. |
| `WUV_FRAME_BY_NORMAL` | W/U/V axis frame per clicked-face normal. Checked against `FACEDIR_ORIENTATION` at load (asserts). Exported but not currently used by the mod itself. |
| `ROTATION_CHECK_ORDER[start+1]` | For each starting facedir, a walk-ordered list of all 24 facedirs. Precomputed at load, with asserts for length 24 and no duplicates. |

### From click to facedir

`raycast_facedir(pointed_thing, facing_mode)`:

1. Compute the hit offset relative to the `under` node center.
2. Pick the dominant axis of `intersection_normal` (ties resolve y, then x,
   then z) and map the hit to local 2D coordinates `(u, v)` on that face.
3. Convert `(u, v)` into a rotation index 0-3 according to the **facing mode**:

| Mode | Behavior |
|---|---|
| `corner` | Quadrant clicked picks the rotation (diagonal fit). |
| `side` | Larger of `|u|`, `|v|` picks one of four cardinal sides. |
| `flat` | Like `side`, but a click within 0.15 of center gives rotation 0. No default shape uses this. |
| `slab` | Click within 0.25 of center lies flat on the face (rotated by quadrant). An outer click stands the slab upright against the adjacent face its quadrant points toward. |

4. Turn the rotation index into `(up, right)` world axes, then find the matching
   facedir by scanning `FACEDIR_ORIENTATION`. A missing match is an `assert`
   failure, deliberately loud.

`apply_rotation_offset(param2, steps)` then rotates the result by extra 90
degree steps *within its group of four* (reversed for the upside-down group
20-23). This corrects a shape whose nodebox is not drawn in the "natural"
default pose, without changing the nodebox.

### Facing-mode resolution

`resolve_facing_mode(shape, corner_style)`:

```
shape == "slab"          -> "slab"
corner_style == nil      -> default_facing_modes[shape] or "side"
corner_style == true     -> "corner"
corner_style == false    -> "side"
```

Because `register` normally passes a non-nil `corner_style` (from
`default_corner_style`), the table `default_facing_modes` only matters for
shapes missing from `default_corner_style`: `slab`, `stair`, `step`.

### Rotation search order

When a merge does not work in the click-derived orientation, the merge code
tries other orientations. The order is a fixed 23-step recipe of `W`/`U`/`V`
quarter-turns (see `ROTATION_ORDER_RECIPE`) chosen to feel like "righty
tighty" turning, while still visiting all 24 orientations exactly once. It is
applied to a `(w, u, v)` frame by `step_frame`.

## 7. Merge system

The data model and algorithms are in `octants.lua`.

### Data model

```
OCTANT_MASKS[shape_index][facedir + 1]  -> 8-bit mask
SHAPE_DATA_BY_OCTANT_MASK[mask]         -> { {shape_index, facedir_bits}, ... }
UPGRADE_TABLE[shape][facedir][clump_id] -> SHAPE_DATA of (mask | clump bit)
POSSIBLE_COMBOS[shape]                  -> shapes that can merge in >= 1 rotation
COMPLEMENTS[shape]                      -> shape that completes a full block
```

- `OCTANT_MASKS` is hand-written. It is the single source of truth for the
  geometry used by merges.
- `SHAPE_DATA_BY_OCTANT_MASK`, `POSSIBLE_COMBOS_HASH`, `SHAPE_INDEX_BY_NAME`,
  and `UPGRADE_TABLE` are derived at load time.
- 255 of the 256 possible masks map to a named shape. Mask `0x2C` (clumps
  2, 3, 5) has no shape, so any merge whose union is `0x2C` is rejected.
- Shape indices are ordered from most to least merge-compatible partners,
  with `air` first and `full` last.

### `try_merge_shape`

Attempts to merge the held item into the node at `pointed.under`.

```
1. Require intersection_point and intersection_normal.
2. Find the clicked face and whether the click was on the cell's OUTER
   boundary (within 0.001 of +/-0.5 along the face normal).
   Outer + not a neighbor retry  -> return nil  (fall through to normal placement)
3. Require the target node and the held item to be sub-blocks of the
   same base node.
4. Complement shortcut: if the held shape is the exact complement of the
   target shape, swap the node to the full block immediately.
5. Reject quickly if POSSIBLE_COMBOS says the pair can never merge.
6. Derive the incoming facedir from the click (raycast_facedir with the
   ORIGINAL pointed_thing on a retry), then apply the rotation offset.
7. Build candidate masks in priority order:
     - outer-boundary click and a 2D nudge exists:  nudged, then base
     - otherwise:                                   base, then nudged
   A candidate is accepted if it does not overlap the existing mask and
   the union is a known shape.
8. If neither works, walk ROTATION_CHECK_ORDER (skipping the first entry,
   already tried) and accept the first non-overlapping, known union.
9. No match -> return nil.
10. Swap the node to the resulting shape/facedir (or the full block),
    keep color bits, play the place sound, consume one item unless in
    creative mode.
```

**2D nudge.** `step`, `slab`, `chevron`, and `hateful_bow` are flat enough that
they can sit at either level of a cell. If the incoming shape's facedir normal
matches the clicked face normal, its mask is shifted one clump-width along the
face normal (`try_nudge_2d`) so it can "slide" toward the clicked face before
the blind rotation search starts. Shifts are by 1 bit for x, 2 for z, and 4 for
y.

### `try_merge_clump`

Specialized for the `clump` shape:

1. Require intersection data. An outer-boundary click returns nil unless this
   is a neighbor retry.
2. Compute the clump ID of the octant adjacent to the clicked face at the
   clicked quadrant (`get_octant_clump_id`).
3. Look up `UPGRADE_TABLE[current_shape][facedir][clump_id]`. If the clump is
   already present, there is no entry and the merge fails.
4. Swap the node to the upgraded shape (or the full block).

### Color handling when producing a full block

Sub-blocks carry 3 color bits (8 colors, from `colorfacedir`). A full block
usually uses a different paramtype2, so `get_full_block_color_param2` remaps:

- `colorwallmounted`: palette index through `PALETTE_8_TO_32`, then shifted
  left 3 bits.
- Anything else: palette index through `PALETTE_8_TO_256`, falling back to the
  raw index.

The mappings are chosen to preserve the visible color (white, red, orange,
yellow, green, cyan, blue, violet).

## 8. Texture system

`textures.lua` has three jobs.

**Normalizing tiles.** `set_textures(images, align_world)` converts each tile
(string or partial tiledef) into a full tiledef with `backface_culling = true`
and, if `align_world` is set, `align_style = "world"`.

**Deciding alignment.** `default_align(def)` returns whether textures should
be world-aligned, in order of precedence:

1. An explicit `align_style` on any existing tile.
2. `false` if the node has `inner_tiles`.
3. Otherwise `true` unless the node's paramtype2 is rotatable
   (`facedir`, `colorfacedir`, `4dir`, `color4dir`, `wallmounted`,
   `colorwallmounted`).

**Compositing per shape.** `apply_shape_tiles` has two paths:

| Path | Condition | Result |
|---|---|---|
| Inner-texture | Node has `inner_tiles` and the shape has an entry in `SHAPE_INNER_QUADRANTS` | For each listed face, overlays the listed 8x8 quadrants of the inner texture onto the outer texture using nested escaped `[combine`. |
| Legacy | `reg_def.tex` provided (`stair_front`, `stair_side`, `stair_cross`) | Uses hand-tiled layouts; `slab`, `notched`, and `corner` have bespoke overrides, all other shapes use a default layout. |

`SHAPE_INNER_QUADRANTS[shape][face]` lists quadrants in reading order
(1 = top-left, 2 = top-right, 3 = bottom-left, 4 = bottom-right) for faces in
Luanti tile order `+Y -Y +X -X +Z -Z`. Faces not listed are left untouched.

`expand_tiles` pads a short `tiles` list to six entries (repeating the last),
mirroring what the engine does but does not write back to
`core.registered_nodes`.

If a legacy override exists for a shape, it always wins, even if it declines to
fill tiles because textures are missing. This preserves historical behavior.

## 9. Crafting system

`crafting.lua` registers recipes per base node, called once per `register`.
Everything is driven by two tables:

- `RECIPE_FRACTION[shape] = { numerator, denominator }`, the shape's size as a
  fraction of one block.
- `COMBO_INFO[shape]`, for shapes with a specific complementary pairing
  (`count` of this shape plus `byproduct_count` of the `byproduct` shape).
  This table is local to `crafting.lua`.

Three recipe families are created:

| Family | Inputs | Output | Notes |
|---|---|---|---|
| **Combine** | `count` x shape + `byproduct_count` x byproduct (shapeless) | 1 full block | From `COMBO_INFO`. Deduplicated by an order-independent pair key. Skipped unless both nodes exist. `chevron` uses 2 chevrons + 1 step. |
| **Recycle** | 1 sub-block | `numerator * (amount / denominator)` of the base's `recycle_into` item | Only when `recycle_type` is nil, `"normal"`, or `"regular"`, and the amount is at least `denominator` and divisible by it. |
| **Recombine** | `denominator * m` copies of one shape (shapeless) | `numerator * m` full blocks | `m` runs from 1 to `floor(8 / denominator)`, so slabs get 2/4/6/8-input recipes, steps get 4/8, clumps get 8. |

All sub-block definitions get `ui_sort_recipe = 21` so these utility recipes
sort to the bottom of the recipe alternatives list.

## 10. Legacy migration

Older worlds contain `<base>_stair_outer`, `<base>_stair_inner`, and
`<base>_half_stair`. They map to the new shapes through `OLD_SHAPE_NAMES`:

| Old suffix | New shape |
|---|---|
| `_stair_outer` | `corner` |
| `_stair_inner` | `notched` |
| `_half_stair` | `chevron` |

Three mechanisms handle them:

1. **Legacy nodes.** `register_legacy_alias` registers each old name as a real
   node (empty description, `drop` pointing at the new node). Registering real
   nodes, rather than `core.register_alias`, is deliberate: aliases resolve
   before LBMs run, so the LBM would never see the old name.
2. **LBMs.** `register_legacy_shape_lbm` registers
   `sbz_sub_blocks:convert_legacy_<id>`, which swaps each legacy node for the
   new shape. For `half_stair` -> `chevron` only, it rotates the facedir twice
   (Y then Z) to undo a visual rotation difference.
3. **Inventory migration.** `migrate_inventory` runs on `on_joinplayer` over
   every list in the player's inventory and renames items with an old suffix.
   Node inventories (chests, etc.) are not touched, but the legacy nodes remain
   registered so stale items there still resolve.

## 11. Leveled nodes

Status: **experimental.** `init.lua` notes "Haven't done much with leveled yet."

`register_leveled_node(name, def, reg_def)` registers `<name>_leveled`, a copy
of the base node with `paramtype2 = "leveled"` and a `leveled` nodebox
spanning a full cube. It is enabled by `reg_def.leveled == true` (or the
`"leveled"` shorthand).

`sbz_sub_blocks:leveled_node_tool` is a craftitem that edits levels. Level
changes work in steps of 8 (`STEP_SIZE`) on a 0-64 scale (max read from the
layer node's `leveled` field, defaulting to 64).

| Input | Effect |
|---|---|
| Place | +1 step. On a full node, adds or raises a layer node on the clicked side. |
| Dig | -1 step |
| Sneak | 2 steps |
| Aux | 2 steps, applied in a radius of 5 on the same Y plane, with falloff |
| Aux + Sneak | As Aux, with radius 30 |
| Zoom | Remove the node |

`modify_node` only acts on nodes that declare `_layered_node` (a full node
pointing at its layer node) or `_full_node` (a layer node pointing back). See
[section 14](#14-known-gaps-and-things-to-verify) for caveats.

## 12. Developer tooling

`util/` contains two Python scripts that render every shape at every facedir
from the octant mask tables, for visual verification:

| Script | Needs | Output |
|---|---|---|
| `generate_visualizations_html.py` | Python 3 only | `bitmask_isometric_visuals.html` in the working directory: one card per facedir with its hex mask. |
| `generate_visualizations_png.py` | `cairosvg`, `Pillow` | `output_pngs/NN_<shape>.png`, grouped into `thruples/` and a stitched `thruples/concatenated/concatenated.png`. |

Both embed their **own copy** of `OCTANT_MASKS`. As of this writing, both copies
are identical to the one in `octants.lua`, but nothing enforces that.

## 13. Maintenance checklists

### Adding a new shape

A new shape has to be recorded in several places, and most failures are
silent. Touch all of these:

1. `shapes.lua`: add to `NODE_BOXES` and `SHAPE_HUMAN_NAMES`
   (`SHAPE_LIST` builds itself).
2. `rotation.lua`: add to `default_rotation_offsets` if it needs one,
   `default_corner_style`, and `default_facing_modes` as appropriate.
3. `textures.lua`: add a `SHAPE_INNER_QUADRANTS` entry (inner-texture nodes
   fall back to untouched tiles without one).
4. `crafting.lua`: add to `RECIPE_FRACTION`, and `COMBO_INFO` if it has a
   complement pairing.
5. `octants.lua`: add a shape index, 24 masks in `OCTANT_MASKS`, entries in
   `POSSIBLE_COMBOS`, `COMPLEMENTS`, and `SHAPE_STRINGS`. Re-evaluate every
   other shape's `POSSIBLE_COMBOS` row.
6. `util/*.py`: copy the new `OCTANT_MASKS` rows.
7. Re-run the visualizers and compare against the nodebox in game.

A missing `SHAPE_HUMAN_NAMES` entry errors at registration (nil
concatenation in the description). A missing octant or inner-quadrant entry
does not fail: the shape just never merges, or keeps its untouched tiles.

### Adding a new base material

```lua
-- Register the full node first, then derive its shapes.
core.register_node("mymod:marble", { --[[ ... ]] })
sbz_sub_blocks.register("mymod:marble", {})
```

See [API.md](API.md) for the options.

## 14. Known gaps and things to verify

These were noticed while reading the code. None were exercised in game, so
treat them as leads, not confirmed bugs.

**Dependencies**

- `pipeworks` and `unifieddyes` are called directly but are absent from
  `mod.conf`.

**Merge path**

- The merge paths (`try_merge_shape`, `try_merge_clump`) call `core.swap_node`
  directly. Within this mod there is no `core.is_protected` check and no
  `core.registered_on_placenodes` / `after_place_node` call on that path. The
  ordinary placement path goes through `core.item_place`, which does check
  protection. `place_shape_direct` states explicitly that the caller owns
  protection.
- Merging to a full block always writes a non-zero param2 (`240` for color
  index 0) because `PALETTE_8_TO_256[0]` is truthy, even when the base node
  has no color paramtype2. Whether that is harmless depends on the base node.
- The full-block color remap assumes the base uses either `colorwallmounted`
  or the 256-entry `color` palette. A base using `colorfacedir` would be
  remapped as if it were `color`.
- `try_nudge_2d` shifts masks without masking per axis, so it assumes the
  shape sits entirely in the half-space it is leaving. This is probably true
  for the guarded cases (normal matches the clicked face) but is worth a unit
  test.
- `POSSIBLE_COMBOS` is hand-maintained and has one asymmetric entry: the
  `hateful_bow` row lists `stair`, but a brute-force check of all masks finds
  no valid `hateful_bow` + `stair` union, and the `stair` row does not list
  `hateful_bow`. This is harmless (the entry is a fast-reject filter that only
  fails to reject) but the table is no longer exactly the true set.

**Rotation comments**

- A comment in `rotation.lua` says `chevron` is "left as flat-on" but the
  table has `chevron = true` (corner style), so it uses the `corner` facing
  mode.
- The `flat` facing mode is implemented but no default shape uses it.

**Leveled nodes**

- `modify_node` requires `_layered_node` / `_full_node` fields, but
  `register_leveled_node` does not set them and nothing else in this mod
  does. Unless another mod sets them, the tool does nothing.
- The tool's `info_extra` text says Shift and Aux multiply by 5; the code
  multiplies by 2. It also says Zoom "resets the level", but the code removes
  the node.
- The tool is flagged `not_in_creative_inventory` with a note that it is
  `!!UNUSED!!`.

**Dead code** (reported by luacheck, harmless)

- `octants.lua`: `EMPTY_OCTANT_MASK`, `bnot`.
- `rotation.lua`: `Y180`, `flip_upside_down`, `FACE_BASE_FACEDIR`.

**Duplicated data**

- `OCTANT_MASKS` exists in three files (`octants.lua` and both Python
  scripts). A small CI check that parses and compares them would prevent drift.
