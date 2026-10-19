# Development

## Layout for tests

`spec/flow_extras_spec.lua` is run from the mod directory and loads its dependencies from sibling directories: `../flow` and `../formspec_ast`.

## run-tests.sh

1. Runs the busted specs with coverage, then prints a luacov report for `init`, `tools`, and `widgets` (HTML report in `luacov_html/`, configured by `.luacov`).
2. Runs `luacheck` over the whole mod (configured by `.luacheckrc`).

Requires `busted`, `luacov`, and `luacheck`. The script mirrors the upstream GitHub workflows, which are not part of this copy.

## update-tags.sh

Moves the floating release tags (`MAJOR`, `MAJOR.MINOR`, `MAJOR.MINOR.PATCH`) to a commit:

```sh
./update-tags.sh 1 2 3        # tag HEAD
./update-tags.sh 1 2 3 <rev>  # tag <rev>
```

## Demo

`demo/init.lua` registers the `/flow-extras-example` chat command (needs the `server` privilege, singleplayer only). `init.lua` does not load it; run it with `dofile` when needed.
