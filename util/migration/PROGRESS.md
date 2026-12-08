# Migration project progress

- 1a: `/dump_registry [label]` added (mods/sbz_devtools/dump_registry.lua + spec). Pure serializer tested with busted; command itself needs in-engine test.
- 1b: `/nodegrid [filter] [spacing]` and `/nodegrid_clear` added (mods/sbz_devtools/nodegrid.lua; dump_registry.lua now exports `accessible_nodes()`). Layout math checked with luajit; commands need in-engine test.
- 1c: `/itembrowser` added (mods/sbz_devtools/itembrowser.lua). Places `sbz_devtools:item_browser`; right-click opens a paged (500/page) item_image_button grid with search and mod filter. Filter/paging/front-position logic stub-tested with luajit; luacheck clean; UI needs in-engine test.

## Open items

- game.conf has no `version` key, so the default label is "dev"; pass labels explicitly (`/dump_registry 47`). Game version is stored in `meta.game_version` (sbz_api.version).
- Auto-dump on load is off by default; enable with setting `sbz_devtools_dump_on_load = true` (not yet in settingtypes.txt).
- The sbz_progression unlock tables are file-local; the dump reads their keys from the source text of sbz_progression/init.lua (heuristic).
- `.luarc.json` does not ignore `mods/sbz_devtools/spec/`; LuaLS may flag busted globals there.
- The new S() help string is not yet in sbz_devtools locale/.pot.
- The uploaded zip had no `.git` directory; commit tone was not checked against `git log`.
- nodegrid: nodes are placed with swap_node + pcall(on_construct), not set_node, because set_node runs on_construct unprotected (a Lua error would crash the server).
- nodegrid: liquid sources are placed and will flow; flowing liquid spread is not tracked by /nodegrid_clear.
- nodegrid: new S() help strings are not yet in sbz_devtools locale/.pot.

## Needs in-engine test

- `/itembrowser` places the node one step in front (refuses if not air); right-click opens the form, scrollbar thumb/range look right, tooltips show name + description, click gives one item and prints the name, search/mod dropdown/paging redraw correctly, node digs by hand and drops itself.
- First open builds the cache via `dump_registry.build()` (one-off hitch expected); the list is not refreshed until restart.

- `/nodegrid` emerges the area, places in batches without stalling, writes `<world>/nodegrid_errors.log` and `<world>/nodegrid_positions.txt`; `/nodegrid_clear` removes exactly those (also after a restart, and mid-run as cancel).
- on_construct/on_destruct errors are listed in chat; occupied (non-air) spots are skipped, not overwritten.

- `/dump_registry` writes `<world>/registry_<label>.json` with sane counts.
- `core.registered_aliases`, `registered_lbms`, `registered_abms` shapes and `mod_origin` presence (modname falls back to the name prefix).
- Machine crafts (sbz_api.recipe) are included in the accessible rule when run after startup.
- `pipeworks_entities` is populated.
- itembrowser: new S() strings are not yet in sbz_devtools locale/.pot.
- itembrowser: items hidden from creative and not craft outputs or unlock-table items are excluded (same rule as the dump), so some reachable-by-other-means items may be missing.
