# STubes

An attempt to be a decent solution to transportation of ItemStacks in Luanti.

Hard fork of [stubes](https://codeberg.org/skyblock_zero/stubes), used in Skyblock Zero. See [COPYRIGHT.md](COPYRIGHT.md) for fork and license details.

## Dependencies

* `pipeworks` (the `sbz_pipeworks` folder in Skyblock Zero)

## Usage

STubes registers its own tubes and routing nodes (junctions, overflow gates). Configuration lives at the top of [init.lua](init.lua). The mod is flagged experimental, so its tubes are hidden from the creative inventory unless `stube.experimental` is set to `false`.

## Documentation

* [docs/design_notes.md](docs/design_notes.md) - project status, terminology, performance
* [docs/compatibility.md](docs/compatibility.md) - supported receiver mods
* [docs/saving_items.md](docs/saving_items.md) - how tubed items are saved
* [docs/tube_nodes.md](docs/tube_nodes.md) - tube node names and node count
* [docs/TODO.md](docs/TODO.md) - open tasks
