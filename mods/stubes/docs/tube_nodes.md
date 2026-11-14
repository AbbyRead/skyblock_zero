# Tube nodes

## Name format

A tube name is (in Lua syntax):

```lua
modname .. ':' .. tube_prefix .. '_' .. dir .. xc .. yc .. zc .. nxc .. nyc .. nzc
```

* `xc` means "is the side +X connected?", `yc` means "is the side +Y connected?" and so on.
* `nxc` means "is the side -X connected?" (`n` means negative, so negative `xc` gives `nxc`).
* `xc`, `yc`, `zc`, `nxc`, `nyc`, `nzc` are all 1 or 0.
* `dir` is the direction of the tube as a wallmounted value (`param2`).
* The last 7 characters of a name are `dir` followed by the six connection digits (see `stube.get_tube_name_info` in [tube_info.lua](../tube_info.lua)).
* To save node count, not all configurations are valid tubes. If `dir` points to a connection that does not exist, that tube does not exist.

Note from upstream: there is a better approach that could be done.

## Naming examples

Z+ is north and Z- is south, so `nzc` is set if the tube is connected from the south.

1. A tube in the shape of "|", where the direction "^" points in is the y axis: `yc=1`, `nyc=1`, all else zero.
2. A tube in the shape of "+", where the direction ">" points in is the x axis: `yc=1`, `nyc=1`, `xc=1`, `nxc=1`, all else zero.

## Number of registered nodes

Registration follows what pipeworks calls its ["old approach"](https://github.com/mt-mods/pipeworks/blob/6e11868d1b32d316d60061c78460d260ac92ed6a/tubes/registration.lua#L176). The "new approach" mentions that textures must be rotated, which would complicate things.

Tubes are also directional, so there are not just 64 tubes: there are 384 at maximum, of which some are invalid. About 160 are invalid, so about 224 nodes are registered.
