# Sub-Blocks
Sub blocks are partial, octant-based node shapes (steps, slabs, corners, and so on) that you get by cutting certain blocks with the CNC machine. Support for them is included here with the assumption that people might want to create voxel displays and such using them with the Lua Builder device.

## Background
I (AbbyRead this time) made sbz_sub_blocks with a passion for pushing what's possible in theory, firmly into what's possible in practice. It was built off me mapping out all the unique 2x2x2 shapes, as a concept, on paper. I thought it would be convenient and straightforward to use binary increments as a means of verifying I didn't miss any as I went through the list.

So binary, hexadecimal, and bit operations were all thought of from the start. A lot of times in computer science, it's much faster and cheaper to do bit logic operations, compared to using multi-layered conditionals and spacious representations of data. So I built the foundational elements of the sbz_sub_blocks code on that. Since then, I've included functions to make it easier (and more human-readable). But if you really want to go nuts on this stuff and learn something hard but helpful, I very much recommend giving base2, binary operations, hexadecimal notation a go. It's not necessary, but it's cool.

## Clump IDs and octant layout
A full block is divided into 8 *octants* (a.k.a. *clumps*), each identified by a *clump ID* from 0 to 7. A shape's footprint is stored as an 8-bit *octant mask*, where bit N (`1 << N`) is set if clump N is filled.

```
Octant section binary xyz to Clump ID:

 Decimal | Binary |  x  |  y  |  z  | Clump ID
 --------+--------+-----+-----+-----+----------
     0   |  000   |  0  |  0  |  0  |    1
     1   |  001   |  0  |  0  |  1  |    3
     2   |  010   |  0  |  1  |  0  |    5
     3   |  011   |  0  |  1  |  1  |    7
     4   |  100   |  1  |  0  |  0  |    0
     5   |  101   |  1  |  0  |  1  |    2
     6   |  110   |  1  |  1  |  0  |    4
     7   |  111   |  1  |  1  |  1  |    6

           Clump ID Layout
           Top      Bottom
          ------    ------
         | 7  6 |  | 3  2 |   ^ +Z
         | 5  4 |  | 1  0 |  -> +X
          ------    ------
            +Y        -Y

     Clump xyz offsets in binary:
         Top          Bottom
      ----------    ----------
     | 011  111 |  | 001  101 |   ^ +Z
     | 010  110 |  | 000  100 |  -> +X
      ----------    ----------
         +Y            -Y
```

A mask of `0x00` means no clumps are filled, and `0xFF` means all 8 are filled. Anything in between describes a partial shape, like a step or a corner.

### Clump ID to binary xyz round trip
`BINARY_XYZ_OFFSETS_BY_CLUMP_IDS` and its reverse, `CLUMP_IDS_BY_BINARY_XYZ_OFFSETS`, let you convert between the two representations shown in the table above:

```lua
for clump_id = 0, 7 do
    local offset = octants.BINARY_XYZ_OFFSETS_BY_CLUMP_IDS[clump_id]
    local back = octants.CLUMP_IDS_BY_BINARY_XYZ_OFFSETS[offset]
    print(string.format("clump %d -> offset %d -> clump %d", clump_id, offset, back))
end
```

Or if you want to get really clear about it:
```lua
local function to_binary_3bits(n)
    local s = ""
    for i = 2, 0, -1 do
        -- bitop library equivalent of s = s .. ((n >> i) & 1)
        s = s .. bit.band(bit.rshift(n, i), 1)
    end
    return s
end
for clump_id = 0, 7 do
    local offset = octants.BINARY_XYZ_OFFSETS_BY_CLUMP_IDS[clump_id]
    local back = octants.CLUMP_IDS_BY_BINARY_XYZ_OFFSETS[offset]

    print(string.format(
        "clump_id: %d -> offset_xyz: %s -> clump_id: %d",
        clump_id,
        to_binary_3bits(offset),
        back
    ))
end
```

To do the same thing using plain x, y, z coordinate offsets (0 or 1, each):
```lua
for clump_id = 0, 7 do
    -- Get the plain x, y, z coordinate offsets (0 or 1) from the clump ID
    local x, y, z = easy_octants.get_xyz(clump_id)
    -- Get the clump ID back from the plain x, y, z coordinates
    local back = easy_octants.get_clump_id(x, y, z)
    print(string.format(
        "clump_id: %d -> offset_xyz: %d%d%d -> clump_id: %d",
        clump_id,
        x, y, z,
        back
    ))
end
```

## Facedir bits (0-23)
Shapes are oriented using the standard Luanti facedir convention: an integer from 0 to 23 encoding one of the 24 possible axis-aligned rotations of a node (stored in `param2`, alongside separate color bits). So we set `rotation` by that number to choose the rotation we want.

`octants` holds shape/mask lookup tables that are closer to how sbz_sub_blocks is coded.

`easy_octants` is a handful of wrapper functions built on top of the stuff in octants to make it easier to use from the perspective of someone averse to binary representation and bit operations.

## Functions

- `easy_octants.combine_shapes(shape_a_name, facedir_a, shape_b_name, facedir_b)` - Merge two shapes by name and facedir. Returns `new_shape_name, new_facedir`
- `easy_octants.add_clump(shape_name, facedir, clump_id)` - Add a single clump (0-7) to an existing shape. Returns `new_shape_name, new_facedir`.
- `easy_octants.get_clump_id(x, y, z)` - Supply three 1 or 0s in the arguments to get the clump ID
- `easy_octants.get_xyz(clump_id)` - Get a clump ID number back from supplying the x, y and z offsets of a clump inside a sub-block node.
- `easy_octants.shape_from_clump_booleans` - Draw a shape by supplying a table of eight booleans representing clump IDs 7 to 0.

### Combining two shapes by names and facedir values
```lua
local new_shape, new_facedir = easy_octants.combine_shapes("step", 0, "slab", 4)
if new_shape then
    print(string.format("Combined into: %s (facedir %d)", new_shape, new_facedir))
else
    print("Combine failed: " .. new_facedir) -- new_facedir holds the error message here
end
```

### Adding a single clump to a shape
```lua
local new_shape, new_facedir = easy_octants.add_clump("clump", 0, 5)
if new_shape then
    print(string.format("Added clump 5, result: %s (facedir %d)", new_shape, new_facedir))
else
    print("Add clump failed: " .. new_facedir)
end
```

### Getting a clump ID from x, y, z offset args
```lua
-- Top-back-right octant (x=1, y=1, z=1)
local clump_id = easy_octants.get_clump_id(1, 1, 1)
print("Clump ID: ", clump_id) -- outputs 6 as the clump ID
```

## Lookup tables
The tables below are the raw data these easier functions are built on. Use them directly when you need a shape index, a raw octant mask, or every rotation that matches a given mask - otherwise the functions above are usually simpler.

- `SHAPE_STRINGS` - shape index (1-23) to shape name string, e.g. `[2] = "clump"`, `[22] = "notched"`. These strings are what gets affixed to the end of a standard full block's itemstring, along with an underscore that separates it (e.g., sbz_resources:stone has a "boot" variant named sbz_resources:stone_boot, and so on). Note: the [1] = "air" and [23] = "full" shapes and bitmasks don't correspond to any actual material variant suffix. They're mostly just in there as reference so that people can easily make sense of what's possible to describe in 8 bits representing present/absent clumps in a 2x2x2 space.
- `SHAPE_INDEX_BY_NAME` - reverse of `SHAPE_STRINGS`.
- `OCTANT_MASKS_BY_SHAPE` - `[shape_index][facedir_bits + 1]` to octant mask for that shape at that rotation (nested table, 24 entries per shape, 1-indexed so `facedir_bits = i - 1`).
- `SHAPE_DATA_BY_OCTANT_MASK` - octant mask to array of `{ shape_index, facedir_bits }` for every shape/rotation that produces that exact mask. No two *different* shapes ever share a mask, but a shape can reach the same mask at more than one rotation, hence the array. This table uses raw `shape_index` values, not shape name strings.
- `BINARY_XYZ_OFFSETS_BY_CLUMP_IDS` - clump ID (0-7) to its binary xyz offset (0-7, per the table above).
- `CLUMP_IDS_BY_BINARY_XYZ_OFFSETS` - reverse of the above.

### Dumping every mask, for every shape, at every rotation
Let's dump every mask for every shape, at every rotation, to get a feel for the shape of the data:

```lua
for outer_k, inner_table in pairs(octants.OCTANT_MASKS_BY_SHAPE) do
    print(string.format('["%s"] =', octants.SHAPE_STRINGS[outer_k]))

    for inner_k, value in pairs(inner_table) do
        local facedir = inner_k - 1
        local padding = facedir < 10 and " " or ""
        print(string.format("    [%d]%s = 0x%.2X", facedir, padding, value))
    end
end
```

This prints every shape name, followed by an indented line for each of its 24 rotations and the resulting octant mask.

### Shape name + facedir to mask, and back
```lua
local shape_index = octants.SHAPE_INDEX_BY_NAME["clump"]
local mask = octants.OCTANT_MASKS_BY_SHAPE[shape_index][0 + 1] -- facedir_bits = 0
print(string.format("mask: 0x%.2X", mask))
local matches = octants.SHAPE_DATA_BY_OCTANT_MASK[mask]
local first = matches and matches[1]
if first then
    print(string.format(
        "shape=%s facedir=%d",
        octants.SHAPE_STRINGS[first.shape_index],
        first.facedir_bits
    ))
end
```

If you're doing this to figure out what two shapes merge into, skip the raw mask math and use `easy_octants.combine_shapes` (see Functions above) instead.

### Seeing every rotation that produces a mask
Since certain shapes can reach the same octant bitmask at more than one rotation, `SHAPE_DATA_BY_OCTANT_MASK[mask]` is an array that generates as a reverse of the OCTANT_MASKS table.

```lua
local matches_0x42 = octants.SHAPE_DATA_BY_OCTANT_MASK[0x42] -- 66 in decimal
local matches_0x69 = octants.SHAPE_DATA_BY_OCTANT_MASK[0x69] -- 105 in decimal
print("\nMatches bitmask 0x42:")
for i, match in ipairs(matches_0x42) do
    print(string.format(
        '%2d: shape = "%s", facedir = %2d',
        i,
        octants.SHAPE_STRINGS[match.shape_index],
        match.facedir_bits
    ))
end
print("\nMatches bitmask 0x69:")
for i, match in ipairs(matches_0x69) do
    print(string.format(
        '%2d: shape = "%s", facedir = %2d',
        i,
        octants.SHAPE_STRINGS[match.shape_index],
        match.facedir_bits
    ))
end
```

### Rendering a mask as ASCII art (for easy reference)
Handy when you're debugging shapes and want something more visual than a hex number. This walks every shape and every rotation, using `SHAPE_STRINGS` and `OCTANT_MASKS_BY_SHAPE` to drive the output:

```lua
local function bit_char(mask, n)
    return bit.band(mask, bit.lshift(1, n)) ~= 0 and "X" or " "
end
local function render_mask(mask)
    local c = {}
    for n = 0, 7 do c[n] = bit_char(mask, n) end
    return string.format(
  [[
    Top      Bottom
   ------    ------
  | %s  %s |  | %s  %s |   ^ +Z
  | %s  %s |  | %s  %s |  -> +X
   ------    ------
     +Y        -Y
  ]],
        c[7], c[6], c[3], c[2],
        c[5], c[4], c[1], c[0]
    )
end
-- Example: print every rotation of shape 9
local shape_index = 9
local masks = octants.OCTANT_MASKS_BY_SHAPE[shape_index]
for i, mask in ipairs(masks) do
    local facedir = i - 1
    print(string.format("\n%s (facedir %d, mask 0x%.2X)",
        octants.SHAPE_STRINGS[shape_index], facedir, mask))
    print(render_mask(mask))
end
```

## A Minimal Voxel Display Using the Lua Builder
This is a simple reference and test to show all of the shapes in all of the rotations, cycling ad infinitum.

```lua
local material = 'sbz_resources:matter_blob' -- an itemstring registered with sbz_sub_blocks
local tool = 'sbz_resources:matter_annihilator' -- a damage immune digging tool
local total_facedirs = 24 -- Cycles from 0 to 23
local total_shapes = 21   -- Cycles from 2 to 22 (21 total shapes, not including air and full)
local max_cycle_steps = total_facedirs * total_shapes
local SHAPE_STRINGS = octants.SHAPE_STRINGS
local cycle_counter = 0
while true do
    local center = get_pos() -- luacontroller's own position
    local target_pos = vector.offset(center, 0, 1, 0) -- just above this luacontroller
    luacomm_send(links.builder, {
        type = 'dig',
        item = tool,
        pos = target_pos
    })
    local current_facedir = cycle_counter % total_facedirs
    local current_shape = math.floor(cycle_counter / total_facedirs) % total_shapes + 2
    luacomm_send(links.builder, {
        type = 'place',
        item = material .. "_" .. SHAPE_STRINGS[current_shape],
        pos = target_pos,
        rotation = current_facedir, -- the rotation value bits of param2
    })
    print(('Shape: "%s" | Facedir: %s'):format(SHAPE_STRINGS[current_shape], tostring(current_facedir)))
    cycle_counter = (cycle_counter + 1) % max_cycle_steps
    wait(0.5)
end
```

Experiment, and have fun!
