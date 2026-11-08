# flow

An experimental layout manager and formspec API replacement for Luanti (formerly Minetest). Vaguely inspired by Flutter and GTK.

Luanti's built-in way of describing menus (inventories, chests, dialogs, ...) is called a *formspec*. A formspec is a long string made of elements such as buttons, text fields, and inventory slots, and you have to give every element its exact position and size by hand. Flow lets you describe a menu with Lua tables instead, positions and sizes everything for you, and generates the formspec itself, so you never have to write one.

## Guide and Reference Material

It's highly recommended that you use the [Flow Unofficial Documentation](https://abbyread.github.io/flow-docs/) in order to get up to speed with what Flow provides and how to make use of it. It expands, clarifies, and iterates upon what the [official documentation](https://luk3yx.gitlab.io/minetest-flow/) gives us, and it's a clean, responsive way to navigate through topics. There's also an option to download a printer-friendly pdf version of it, which leaves out screenshot images so as to not waste ink or toner.

## Features

### Layouting

- No manual positioning of elements.
- Automatic layouting using `HBox` and `VBox` containers
- Some elements have an automatic size.
- The size of elements can optionally expand to fit larger spaces
- Elements which get their size based on their label length automatically become larger/smaller to fit long translations[^1].

### Other features

- No form names. Form names are still used internally, however they are hidden from the API.
- No having to worry about state.
- Values of fields, scrollbars, checkboxes, etc are remembered when redrawing a form and are automatically applied.
- Has an [inspector mod](https://content.luanti.org/packages/luk3yx/flow_inspector/) to help with developing and debugging forms.
- Some common security issues with formspec input handling are mitigated.

## Limitations

- This mod doesn't support all of the features that regular formspecs do. See [Unsupported Features](docs/not-supported.md) for a list.
- [FS51](https://content.luanti.org/packages/luk3yx/fs51/) is required if you want to have full support for Luanti 5.3 and below.
- Make sure you're using the latest version of flow if you are on MT 5.10-dev or later, older versions used a hack which no longer works.

## Security

Flow ignores potentially malicious formspec input from clients, such as buttons or fields that haven't been shown to the client, out-of-bounds dropdown selections, and newlines in `Field` elements (where it's impossible to enter a newline without pasting it in).

## Official Sources

Official documentation is available at https://luk3yx.gitlab.io/minetest-flow/. Some code snippets there have a "run" button which will open them in a web-based playground, not all of these will work properly as the playground doesn't support all formspec elements.

The official Flow mod's ContentDB page: https://content.luanti.org/packages/luk3yx/flow/

The interactive browser-based demo of Flow API features: https://luk3yx.gitlab.io/minetest-flow-playground/

## Other Formspec Libraries/Utilities

These utilities likely aren't compatible with flow.

- [fs_layout](https://github.com/fluxionary/minetest-fs_layout/) is another mod library that does automatic formspec element positioning.
- [fslib](https://content.luanti.org/packages/LMD/fslib/) is a small mod library that lets you build formspec strings.
- [Just_Visiting's formspec editor](https://content.luanti.org/packages/Just_Visiting/formspec_editor) is a Luanti (sub)game that lets you edit formspecs and preview them as you go
- [kuto](https://github.com/TerraQuest-Studios/kuto/) is a formspec library that has some extra widgets/components and has a callback API. Some automatic sizing can be done for buttons.
  - It may be possible to use kuto's components with flow somehow as they both use formspec_ast internally.
  - kuto was the the source of the "on_event" function idea.
- [My web-based formspec editor](https://forum.luanti.org/viewtopic.php?f=14&t=24130) lets you add elements and drag+drop them, however it doesn't support all formspec features.

## Documentation

More detailed documentation is available at
<https://luk3yx.gitlab.io/minetest-flow/>. Some code snippets have a "run" button
which will open them in a web-based playground, not all of these will work
properly as the playground doesn't support all formspec elements.

## Original Flow Mod's Code Copyright

Copyright © 2022-2025 by luk3yx. LGPL 2.1 or later.

### LGPL 2.1 Disclaimer

This program is free software: you can redistribute it and/or modify it under the terms of the GNU Lesser General Public License as published by the Free Software Foundation, either version 2.1 of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU Lesser General Public License for more details.

You should have received a copy of the GNU Lesser General Public License along with this program. If not, see https://www.gnu.org/licenses/.

### License Copy

See `skyblock_zero/licenses` directory for full copies of all required licenses used in Skyblock Zero, including LGPL-2.1.

[^1]: This isn't perfect, the actual size of labels depends on the client's font, DPI, window size, and formspec-related scaling settings.
