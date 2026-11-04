# hud_fs TODO

- Decide whether formspec version 1 should be rejected. `render()` in `init.lua` had a disabled check (removed as dead code) that returned the error "Formspec version 1 is not supported!" when `formspec_version` was below 2. Currently every formspec is treated as version 3, see [API.md](../API.md).
- Add a label newline test to `debug/tests.lua`. The old test code had a disabled, randomly added label containing a `\n` and a `\r` newline ("Second label (test)", "Newline test", "abc") to exercise the newline hack in `nodes.label`.
