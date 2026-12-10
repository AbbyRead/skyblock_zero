# Migration project progress

- 1a: `/dump_registry [label]` added (mods/sbz_devtools/dump_registry.lua + spec). Pure serializer tested with busted; command itself needs in-engine test.
- 1b: `/node_grid [filter] [spacing]` and `/node_grid_clear` added (mods/sbz_devtools/node_grid.lua; dump_registry.lua now exports `accessible_nodes()`). Layout math checked with luajit; commands need in-engine test.
- 1c: `/item_browser` added (mods/sbz_devtools/item_browser.lua). Places `sbz_devtools:item_browser`; right-click opens a paged (500/page) item_image_button grid with search and mod filter. Filter/paging/front-position logic stub-tested with luajit; luacheck clean; UI needs in-engine test.
- 1d: `/entity_spawner` and `/entity_spawner_all [filter]` added (mods/sbz_devtools/entity_spawner.lua + dofile in init.lua). Tool `sbz_devtools:entity_spawner`. Exclusion table, cycling math and the guarded spawn were stub-tested with luajit; commands and tool need in-engine test.

## Open items

- game.conf has no `version` key, so the default label is "dev"; pass labels explicitly (`/dump_registry 47`). Game version is stored in `meta.game_version` (sbz_api.version).
- Auto-dump on load is off by default; enable with setting `sbz_devtools_dump_on_load = true` (not yet in settingtypes.txt).
- The sbz_progression unlock tables are file-local; the dump reads their keys from the source text of sbz_progression/init.lua (heuristic).
- `.luarc.json` does not ignore `mods/sbz_devtools/spec/`; LuaLS may flag busted globals there.
- The new S() help string is not yet in sbz_devtools locale/.pot.
- The uploaded zip had no `.git` directory; commit tone was not checked against `git log`.
- node_grid: nodes are placed with swap_node + pcall(on_construct), not set_node, because set_node runs on_construct unprotected (a Lua error would crash the server).
- node_grid: liquid sources are placed and will flow; flowing liquid spread is not tracked by /node_grid_clear.
- node_grid: new S() help strings are not yet in sbz_devtools locale/.pot.
- entity_spawner: sbz_pipeworks luaentity registry (`pipeworks.luaentity.registered_entities`, only `pipeworks:tubed_item`) not covered; those items only make sense inside a tube. Follow-up if wanted.
- entity_spawner: the exclusion table is static (stubs, needs-node, needs-staticdata, attached) and was built by reading the sources, not by running the game. Entities registered by other helpers are offered as valid; a failed spawn is logged to `<world>/entity_spawner_errors.log`. smartshop `single_upright_sprite`, `single_wielditem`, `quad_upright_sprite` are excluded by analogy with `single_sprite` (not each read in full).
- entity_spawner: `sbz_meteorites:meteorite` is offered as valid (full entity copy, not a stub); revisit when soft spot 2 is handled.
- entity_spawner: new S() strings are not yet in sbz_devtools locale/.pot.

## Needs in-engine test

- `/item_browser` places the node one step in front (refuses if not air); right-click opens the form, scrollbar thumb/range look right, tooltips show name + description, click gives one item and prints the name, search/mod dropdown/paging redraw correctly, node digs by hand and drops itself.
- First open builds the cache via `dump_registry.build()` (one-off hitch expected); the list is not refreshed until restart.

- `/node_grid` emerges the area, places in batches without stalling, writes `<world>/node_grid_errors.log` and `<world>/node_grid_positions.txt`; `/node_grid_clear` removes exactly those (also after a restart, and mid-run as cancel).
- on_construct/on_destruct errors are listed in chat; occupied (non-air) spots are skipped, not overwritten.

- `/dump_registry` writes `<world>/registry_<label>.json` with sane counts.
- `core.registered_aliases`, `registered_lbms`, `registered_abms` shapes and `mod_origin` presence (modname falls back to the name prefix).
- Machine crafts (sbz_api.recipe) are included in the accessible rule when run after startup.
- `pipeworks_entities` is populated.
- item_browser: new S() strings are not yet in sbz_devtools locale/.pot.
- item_browser: items hidden from creative and not craft outputs or unlock-table items are excluded (same rule as the dump), so some reachable-by-other-means items may be missing.

- `/entity_spawner`: tool appears with the first entity in its name; sneak/aux1 + left click cycles forward, + right click cycles back, name shows in item description, HUD (3 s) and chat; plain left click spawns at the pointed node's front face (or 3 nodes ahead when pointing at nothing) and prints the name.
- Guarded spawn: on_activate is temporarily wrapped (and restored) so a Lua error is reported instead of crashing. Check that a failing entity prints "Spawn failed" and that on_step errors (not catchable) are the only ones that can still crash.
- Sample staticdata for projectiles (bomb stick, warp/shock crystal, snowball), bombs (owner string), `stubes:item_visual`, `stubes:tube_placement_preview`: confirm they spawn and behave.
- Entities that remove themselves on activation are reported as "removed itself on activation"; confirm no valid entity is wrongly flagged (e.g. `sbz_asteroids:asteroid`, `travelnet:effect` self-destructs after about 15 steps by design).
- `/entity_spawner_all [filter]`: gives fixed (non-cycling) spawners when fewer than 40 match; otherwise tells you to use the cycling tool. Check the real valid count.
