# Style Guide + General Help in Coding for Skyblock Zero

COMPLETELY VOLUNTARY
YOU DO NOT HAVE TO READ OR FOLLOW THIS TO GET A PR THROUGH

## Summary of Purpose

This is both a style guide and an attempt at an intro (or at least a jumping off point) to coding in Luanti. We know you have options on projects to play around with and contribute toward, and we're glad you chose us! Now we'd like to try and proactively pay it back, if that makes any sense.

Aside from that, this can be seen as a goal-setting doc for maintainers to aim for.  As the disclaimer at the top hints toward, this is not supposed to be seen as a barrier to entry.  That would honestly be completely antithetical to this trying to be an easy project to join in on.

### Basic Formatting

A lot of the [Luanti Lua Code Style Guidelines](https://docs.luanti.org/for-engine-devs/lua-code-style-guidelines/) looks like crap. So we don't follow it.

- Spaces for indentation (4)
- No title header comments at the top of files
- A single blank line between function definitions (and wherever it looks good)
- Space separating inside of curly brace from adjacent non-brace stuff
- Space separating math operators from numbers and variables
- Never use the `minetest` namespace/alias. Use `core` instead.

For example:

```lua
local this_table = {
    name = "bingle",
    allowed = false
}

count = count + 1
```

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

Example of using bitop:

```lua
local masked_value = bit.band(value, mask)
```

### Reference Material

- [Programming in Lua](https://www.lua.org/pil/contents.html) - Learn Lua.
- [Lua 5.1 Reference Manual](https://www.lua.org/manual/5.1/) - Reference as needed.
- [Luanti Lua API](https://api.luanti.org) - Look up class definitions, functions, and specifications.
- [Luanti Documentation](https://docs.luanti.org) - Find engine-specific and general info.
- [Unofficial Luanti Modding Book](https://rubenwardy.com/minetest_modding_book/en/index.html) - Get practical modding and game creation guidance.
- [Luanti Videos](https://www.youtube.com/@LuantiVideos) - Watch [Luanti](https://youtube.com/playlist?list=PLPgcVM1hYvqC_r2uryweofgbP3xifdTqX&si=7iZwVb0UX4pCf-Xt)/[Minetest](https://youtube.com/playlist?list=PLPgcVM1hYvqCgBpQvdei05EJcS-z_JNgq&si=b0m57lEW7kAI5ywE) modding and game creation tutorials.
- [LuaCATS Annotations](https://luals.github.io/wiki/annotations/) - Learn or reference LuaLS annotation style.
- [Flow API Documentation (SBZ-Flavored)](https://abbyread.github.io/flow-docs/) - Learn an alternative to raw formspec.

## Skyblock Zero Code Style

No matter where you're coming from, the aim of this codebase is to be easy to read and participate in maintaining and contributing toward. That's a lofty goal that we might not always reach, but it's also one that continually reminds us not to set the bar so high that it prevents easy entry.

Lua is simple to learn and easy to write, but it can be very hard to read if the people that wrote it weren't thoughtful, forward-thinking, or modest about it at the time. So let's not be like them. Let's try to be better. It's not a competition; it's a community. The rising tide lifts all ships and such.

That being said, don't take this as an, "If you don't meet these requirements, your PR won't get merged," kind of thing.  This is a bunch of best-case-scenario, heavily-opinionated, guidelines, which are probably even _controversial_ in some areas.  But it's what makes the most sense for the scope of this project being so large and for the skill level of the Luanti community in general being all over the place (but mostly entry level).

### Simple/Familiar > Clever/Elaborate (Usually)

- Prefer straightforward control flow and familiar Lua patterns.
- Choose names that explain a value's purpose and a function's responsibility.
- Avoid overly-clever compression, excessive indirection, and abstractions that hide what could be simple and shown.
- Write code so that a reader can follow the normal execution path without jumping through many files.

### Use the Real API

The idea of making a function is to reduce code duplication, but taking that too far, too soon, just causes a rats nest of control flow indirection and nesting that gets really difficult to follow.  Keeping close to familiar touchpoints like the Luanti Lua API means less cross-referencing and less cognitive load overall.

- Use the Luanti API and standard Lua directly when their behavior is already clear.
- Do not add thin, nominal wrappers around recognizable API calls or ordinary Lua operations.
- Keep a helper when it adds meaningful behavior, enforces a useful invariant, provides validation, or gives a complex operation a clear name.
- Do not create an abstraction solely to make a call look project-specific.

Example of a Reasonably Helpful Helper:

```lua
local function get_player_if_named(player_name)
    if player_name == "" then return nil end
    core.log("verbose", "Looking for player name: " .. player_name)
    return core.get_player_by_name(player_name)
end
```

### Keep Code Cohesive

- Try to keep `init.lua` as a small, descriptive initializer of the other files in the mod.
- Organize code by topic and responsibility.
- Split files when they contain distinct responsibilities with clear boundaries.
- Avoid monolithic files, but do not fragment a genuinely cohesive or difficult-to-separate topic just to make files smaller. For example, you can keep node registration and node behavior together, but if an unrelated item or feature is clogging up the same file, making you scroll for days, consider making a new file to put that stuff in.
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

Capitalization Examples:

```lua
-- -- file-wide CONSTANTS --
-- (at the top of the file somewhere)
local MAX_RETRIES = 3

-- -- local variables --
-- (in a definition or call probably)
local retry_count = 0

-- -- global variables --
sbz_ui.theme = {}

-- (just a heads up that this is _specifically_ a Flow API convention)
flow.widgets.Spacer { }
gui.Label { label = "Hello" }
```

### Types and Constants (Where Helpful)

- Use accurate LuaCATS annotations for functions, parameters, return values, and shared data structures.
- Prefer precise types over `any`. Use `any` only when the type genuinely cannot be determined or represented more accurately.
- Keep LuaLS definitions accurate and consistent with the actual implementation.
- Instead of unexplained numeric literals representing rules, limits, thresholds, or other meaningful values, use named constants whenever you can.  It helps people follow along.
- Keep constants near the logic they govern, unless they are shared across multiple modules.
- Use file-wide constants when they improve clarity or represent values used like enums.

For example, name a meaningful limit instead of leaving it as an unexplained number:

```lua
local max_retries = 3

if retry_count >= max_retries then
    stop_retrying()
end
```

A small LuaCATS annotation example:

```lua
---@param value number
---@param limit number
---@return boolean
local function exceeds_limit(value, limit)
    return value > limit
end
```

### Comments and Documentation

- Keep comments minimal and explain why something is done rather than simply repeating what the code does.
- Avoid comments that become outdated descriptions of implementation details.
- Put TODOs and longer explanations in Markdown documentation rather than leaving extensive commentary in source files.
- Keep source code and comments ASCII-only where practical (easier to grep and troubleshoot).
- Do not add license headers to source files; refer to `COPYRIGHT.md` for copyright information.
- Update relevant documentation when changing behavior, public interfaces, or shared definitions.

A useful comment explains a reason that may not be obvious from the code:

```lua
-- The position may have been unloaded while this callback was queued.
local node = core.get_node_or_nil(pos)
```

### Dependency Direction

Dependencies should flow in one direction:

1. **Entry points and adapters:** Callbacks, commands, and external interfaces.
2. **Feature and domain modules:** Game rules, concepts, and feature-specific logic.
3. **Shared foundations:** Registries, utilities, and common support.

- Higher-level code may depend on lower-level code, not the reverse.
- Game logic should not depend on presentation or interface code.
- Avoid circular dependencies and load-order back-references.
- Keep integration concerns at the boundaries rather than spreading them throughout the game logic.

For example, dependencies can flow from an entry point into a feature module and then into shared utilities:

```text
callbacks.lua -> player_data.lua -> shared/registry.lua
```

`player_data.lua` should not depend back on `callbacks.lua`, and game logic should not need to load UI code just to apply a game rule.  Currently the UI code is a mess though, so don't use that as an example.  Maybe don't use a lot of the codebase as an example. 😅
