# Migration project progress

- 1a: `/dump_registry [label]` added (mods/sbz_devtools/dump_registry.lua + spec). Pure serializer tested with busted; command itself needs in-engine test.

## Open items

- game.conf has no `version` key, so the default label is "dev"; pass labels explicitly (`/dump_registry 47`). Game version is stored in `meta.game_version` (sbz_api.version).
- Auto-dump on load is off by default; enable with setting `sbz_devtools_dump_on_load = true` (not yet in settingtypes.txt).
- The sbz_progression unlock tables are file-local; the dump reads their keys from the source text of sbz_progression/init.lua (heuristic).
- `.luarc.json` does not ignore `mods/sbz_devtools/spec/`; LuaLS may flag busted globals there.
- The new S() help string is not yet in sbz_devtools locale/.pot.
- The uploaded zip had no `.git` directory; commit tone was not checked against `git log`.

## Needs in-engine test

- `/dump_registry` writes `<world>/registry_<label>.json` with sane counts.
- `core.registered_aliases`, `registered_lbms`, `registered_abms` shapes and `mod_origin` presence (modname falls back to the name prefix).
- Machine crafts (sbz_api.recipe) are included in the accessible rule when run after startup.
- `pipeworks_entities` is populated.
