# Style Guide + General Help in Coding for Skyblock Zero

## Summary of Purpose

This is both a style guide and an attempt at an intro (or at least a jumping off point) to coding in Luanti. We know you have options on projects to play around with and contribute toward, and we're glad you chose us! Now we'd like to try and proactively pay it back, if that makes any sense.

### Basic Formatting

A lot of the [Luanti Lua Code Style Guidelines](https://docs.luanti.org/for-engine-devs/lua-code-style-guidelines/) looks like crap. So we don't follow it.

- Spaces for indentation (4)
- No title header comments at the top of files
- A single blank line between function definitions
- Space separating inside of curly brace from adjacent non-brace stuff
- Space separating math operators from numbers and variables

### Tools Used and Their Configuration Files

- **Lua Language Server (LuaLS):**
  - `.luarc.json` - Configuration, including LuaCATS-style annotations and code warnings.
  - `lua_ls/luanti/library/*.d.lua` - Luanti Lua API definitions.
  - `lua_ls/sbz/*.d.lua` - Game-wide LuaLS definitions.
  - `<mod-name>/lua_ls/*.d.lua` - Mod-level LuaLS definitions.
- **cSpell:**
  - `cspell.json` - Spell-checking configuration.
- **StyLua:**
  - `stylua.toml` - Auto-formatting and batch-formatting configuration.

### Coding Luanti

Luanti is already a complex beast of a game system to try and learn the API for, and a lot of its calls and parameters are inconsistent and lack features you'd think should be there. Sometimes entities have features nodes don't, and vice versa. Sometimes names are inconsistent, even within the same topic (e.g., `verticalframe` and `vertical_frame` in the texture API). HUD elements, GUIs, texture modifiers, and tree generation have string specs instead of using Lua tables and functions to generate them, which makes debugging and working with them in editors a nightmare. It's moderately insane. So if you're willing to try after reading this, you're already doing something impressive.

### Lua Version

Luanti uses LuaJIT by default, but can use Lua 5.1. Anything introduced in Lua 5.2 and beyond is unlikely to be supported, so please don't assume use any of that. Bit operators _might_ be supported depending on the version of LuaJIT, but Luanti directly supports the bitop library for binary operations (so that's a safer bet). Any further info can be found on the [official documentation page](https://docs.luanti.org) or the [official Lua API page](https://api.luanti.org).

### Reference Material

- [Luanti API](https://api.luanti.org) - API reference.
- [Luanti Documentation](https://docs.luanti.org) - Official engine documentation.
- [Unofficial Luanti Modding Book](https://rubenwardy.com/minetest_modding_book/en/index.html) - Practical modding and game creation guidance.
- [Luanti Videos](https://www.youtube.com/@LuantiVideos) - [Luanti](https://youtube.com/playlist?list=PLPgcVM1hYvqC_r2uryweofgbP3xifdTqX&si=7iZwVb0UX4pCf-Xt)/[Minetest](https://youtube.com/playlist?list=PLPgcVM1hYvqCgBpQvdei05EJcS-z_JNgq&si=b0m57lEW7kAI5ywE) modding and game creation tutorials and practical examples.
- [LuaCATS Annotations](https://luals.github.io/wiki/annotations/) - LuaLS annotation reference.
- [Flow API Documentation (SBZ-Flavored)](https://abbyread.github.io/flow-docs/)

## Skyblock Zero Code Style

No matter where you're coming from, the aim of this codebase is to be easy to read and participate in maintaining and contributing toward. That's a lofty goal that we might not always reach, but it's also one that continually reminds us not to set the bar so high that it prevents easy entry.

Lua is simple to learn and easy to write, but it can be very hard to read if the people that wrote it weren't thoughtful, forward-thinking, or modest about it at the time. So let's not be like them. Let's try to be better. It's not a competition; it's a community. The rising tide lifts all ships and such.

That being said, don't take this as an, "If you don't meet these requirements, your PR won't get merged," kind of thing.  This is a bunch of best-case-scenario, heavily-opinionated, guidelines, which are probably even _controversial_ in some areas.  But it's what makes the most sense for the scope of this project being so large and for the skill level of the Luanti community in general being all over the place (but mostly entry level).

### Simple/Familiar > Clever/Elaborate (Usually)

- Prefer straightforward control flow and familiar Lua patterns.
- Choose names that explain a value's purpose and a function's responsibility.
- Avoid clever compression, unnecessary indirection, and abstractions that hide what the code is doing.
- Write code so that a reader can follow the normal execution path without jumping through many files.

### Use the Real API

- Use the Luanti API and standard Lua directly when their behavior is already clear.
- Do not add thin, nominal wrappers around recognizable API calls or ordinary Lua operations.
- Keep a helper when it adds meaningful behavior, enforces a useful invariant, provides validation, or gives a complex operation a clear name.
- Do not create an abstraction solely to make a call look project-specific.

### Keep Code Cohesive

- Organize code by topic and responsibility.
- Split files when they contain distinct responsibilities with clear boundaries.
- Avoid monolithic files, but do not fragment a genuinely cohesive or difficult-to-separate topic just to make files smaller.
- Keep shared utilities and registries centralized.
- Separate integration code from game logic where appropriate.

### Clear and Consistent Names

- Use descriptive, unabbreviated `snake_case` names for variables, functions, modules, and files.
- Abbreviate only when the meaning is universally obvious in the immediate context.
- Prefer `player_inventory` over `plr_inv`, and `recipe_category` over `rcat`.
- Use lowercase names by default, with two exceptions:
  1. `flow.widgets` members should have their first letter capitalized.
  2. File-wide constants (variables used like enums instead of relying on magic numbers) may use capitalization.
- Name functions after the action or result they represent. Avoid vague names such as `handle`, `process`, or `do_stuff` when a more precise name is available.
- Keep names consistent across a feature rather than inventing several terms for the same concept.

### Types and Constants (Where Helpful)

- Use accurate LuaCATS annotations for functions, parameters, return values, and shared data structures.
- Prefer precise types over `any`. Use `any` only when the type genuinely cannot be determined or represented more accurately.
- Keep LuaLS definitions accurate and consistent with the actual implementation.
- Replace unexplained numeric literals representing rules, limits, thresholds, or other meaningful values with named constants.
- Keep constants near the logic they govern, unless they are shared across multiple modules.
- Use file-wide constants when they improve clarity or represent values used like enums.

### Comments and Documentation

- Keep comments minimal and explain why something is done rather than simply repeating what the code does.
- Avoid comments that become outdated descriptions of implementation details.
- Put TODOs and longer explanations in Markdown documentation rather than leaving extensive commentary in source files.
- Keep source code and comments ASCII-only where practical (easier to grep and troubleshoot).
- Do not add license headers to source files; refer to `COPYRIGHT.md` for copyright information.
- Update relevant documentation when changing behavior, public interfaces, or shared definitions.

### Dependency Direction

Dependencies should flow in one direction:

1. **Entry points and adapters:** Callbacks, commands, and external interfaces.
2. **Feature and domain modules:** Game rules, concepts, and feature-specific logic.
3. **Shared foundations:** Registries, utilities, and common support.

- Higher-level code may depend on lower-level code, not the reverse.
- Game logic should not depend on presentation or interface code.
- Avoid circular dependencies and load-order back-references.
- Keep integration concerns at the boundaries rather than spreading them throughout the game logic.