# Flow Inspector

A probably buggy[^1] inspector for flow GUIs to help with debugging layouting.

Depends on `flow`. Optionally uses `dbg` for the debug shell.

## Usage

- `/inspector`: Toggles the inspector for all flow forms opened with `form:show()` and `form:set_as_inventory_for()`. Requires the `server` privilege.

The inspector also offers hot reload and an optional debug shell, see [docs/usage.md](docs/usage.md).

## API

- `flow_inspector.enable(player)`: Enables the inspector.
- `flow_inspector.disable(player)`: Disables the inspector.
- `flow_inspector.inspect(player, form)`: Opens the inspector for `form`.

## Further reading

- [docs/](docs/): usage notes and leftover todos.
- [COPYRIGHT.md](COPYRIGHT.md): fork notice, licenses, and asset credits.

[^1]: I'm not really happy with how hacky this mod is but it works.
