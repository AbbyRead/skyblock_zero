# Flow Unofficial Documentation

Flow is a layout manager for Luanti menus. Describe a form with plain Lua tables, and flow positions, sizes, and shows it for you, so you never write a formspec by hand.

## Important Caveat

This guide assumes you are using a version of Flow embedded into Skyblock Zero or maintained by AbbyRead. Certain things like the inclusion of hud_fs and the renaming from `minetest-flow` to just `flow` will differ.

## Included in Skyblock Zero

Skyblock Zero includes the following mods inside of a nested modpack (sbz_ui_mods/support/):

| Mod Name | Purpose / Notes |
| --- | --- |
| `formspec_ast` | Flow's main dependency, which on its own is useful if you want to process formspec into meaningful tables of types and values (and back) |
| `hud_fs` | Flow's optional dependency, allowing it to render elements to the heads-up display instead of an interactable window. |
| `flow` | The actual Flow mod. Include this as the depends for any mod you want to display Flow forms from. |
| `flow_inspector` | A toggleable in-game debug display to query the different parts of a Flow window. |
| `flow_extras` | An unofficial add-on that includes an enhanced List element, plus tools for navigating forms and managing context. |

## Tools Not Included

- [Flow Playground / Tutorial](https://luk3yx.gitlab.io/minetest-flow-playground/): try flow in the browser.
- [Snippets](https://content.luanti.org/packages/luk3yx/snippets/): small reusable pieces of code.
