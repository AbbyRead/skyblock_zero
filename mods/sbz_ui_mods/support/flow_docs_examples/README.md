# flow_docs_examples

In-game pager for the code examples in flow's docs, for taking screenshots.

## Install

Copy this folder into your game's `mods/` directory and enable it. It depends on `flow` and reads flow's `docs/` folder and `mkdocs.yml` at runtime, so regenerating the docs needs no changes here.

## Use

```
/flow-docs                 open at the last viewed example
/flow-docs 42              open example number 42
/flow-docs functional-elements/gui-button/example   open by id
/flow-docs table           open the first example whose id or heading matches
/flow-docs list            write "number id file:line" for all examples to
                           <world>/flow_docs_examples.txt
/flow-docs reload          re-read the docs from disk
```

Each example has an id built from its file and heading path (for example `functional-elements/gui-button/example`), with `-2`, `-3` added for repeats. It is shown in the caption, so it works well for screenshot file names.

Requires the `server` privilege. The `<` and `>` buttons and the caption sit outside the example window (they wrap around at the ends), so crop to the window to get a clean screenshot. The example's size and styling are unchanged.

## How examples are run

- Code blocks are executed as written. Blocks that call `flow.make_gui` run in a sandbox that captures the form (`show`, `update`, `register_*` calls are ignored). Blocks that are a single element expression are evaluated directly.
- Every Lua block is included. Blocks with no UI at all are run against stand-in objects and show their code plus the calls they made. The caption marks these `[code only]`. Every block in the docs currently has a UI.
- Like the docs playground template, element snippets can use `player` and `ctx`, and `...` in a list is filled with "Second value", "Value 3", "...".
- Placeholders are swapped so the result is visible: unknown textures become `air.png` (textures with a mod-name prefix, and the ones in `KNOWN_TEXTURES` in `loader.lua`, are kept), unknown `item_name`s become a registered item, and `model.obj` becomes a mesh from a registered mesh node if one exists.
- Examples that run real code are sandboxed: `core.after`, `core.show_formspec`, `core.close_formspec` and `core.register_*` do nothing. Calls to `core.get_player_by_name("current_player")` (also `"playground"` and `"singleplayer"`) in the docs use the viewing player instead, and the global `player` is available to form examples. `form:update(player)` and `form:update_where(func)` redraw the pager's form (`func` gets the viewing player and the example's `ctx`), and `form:show_hud(player, ctx)` uses `ctx` like `show` does. A `set_formspec_prepend` call is applied while the example is open and undone when you page away or close the viewer.
- The "Rendering to a Formspec" example shows its inner form under the outer formspec's label.
- The docs are written so that their examples look right as they are. The `ADJUST` table in `loader.lua` can still tweak the source of an example (the caption then shows `[size adjusted]`), but it is empty at the moment. A warning is logged if a tweak stops matching after the docs change.
- Invisible helper elements (`Style`, `Bgcolor`, `Listcolors`, `Tooltip`, ...) that are the whole example get a small demo element added so there is something to see. The caption shows `[+demo element]` for these. The docs' examples already include something for them to affect, so this only matters for new examples that forget to.
- An example that errors shows the error inside the window instead of crashing the server.

## Settings

`flow_docs_examples.docs_dir` overrides the docs folder (default: `flow/docs`).
