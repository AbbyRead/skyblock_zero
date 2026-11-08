# Multiblocks

A framework for creating and managing multiblock structures. It provides a controller node that ties the entire structure together and handles validation, linking, and cleanup.

It should handle:

- **Movement:** Support moving multiblocks through Luacontroller, Jumpdrive, etc.
- **Validation:** Check the structure against a schematic to ensure all required nodes are correctly placed.
- **Wallsharing:** Allow compatible nodes to be shared between multiple multiblocks (a cool feature I heard about from GregTech).
- **Control:** Let the controller manage and access information about the multiblock, similar to a reactor info screen.
- **Visual representation:** Provide a visual build plan showing what the player needs to construct.
- **Performance:** Keep validation and linking efficient. 🚀 🚀
- **Schematic-based structures:** Define multiblocks through schematics, with support for node categories, custom matching rules, and node count limits.
- **Controller nodes:** Provide a central controller node to tie everything together, identify important components (such as item input, item output, and power ports), and manage the structure's lifecycle.

The goal is to make implementing complex multiblock machines straightforward and reusable, without every machine having to reinvent the underlying logic.
