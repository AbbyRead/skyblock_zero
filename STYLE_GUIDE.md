# 1. Style Guide + General Help in Coding for Skyblock Zero

## 1.1. Summary of Purpose

This is both a style guide and an attempt at an intro (or at least a jumping off point) to coding in Luanti. We know you have options on projects to play around with and contribute toward, and we're glad you chose us! Now we'd like to try and proactively pay it back, if that makes any sense.

## 1.2. Know the Context

It's easy to make assumptions and make easy mistakes based on those easy assumptions. So let's make easy fixes for those easy mistakes with some easy context and links to _a lot less easy_ (but extensive) reference material.

### 1.2.1. Basic Formatting

A lot of the [Luanti Lua Code Style Guidelines](https://docs.luanti.org/for-engine-devs/lua-code-style-guidelines/) looks like crap. So we don't follow it.

- Spaces for indentation (4)
- No title header comments at the top of files
- A single blank line between function definitions
- Space separating inside of curly brace from adjacent non-brace stuff
- Space separating math operators from numbers and variables

### 1.2.2. Tools Used and Their Configuration Files

- Lua Language Server:
  - .luarc.json (LuaCATS style annotations for code warnings)
- cSpell:
  - cspell.json (for spell-checking)
- Stylua:
  - stylua.toml (for auto-formatting / batch formatting)

### 1.2.3. Coding Luanti

Luanti is already a complex beast of a game system to try and learn the API for, and a lot of its calls and parameters are inconsistent and lack features you'd think should be there. Sometimes entities have features nodes don't, and vice versa. Sometimes names are inconsistent, even within the same topic (e.g., verticalframe and vertical_frame in the texture API). HUD elements, GUIs, texture modifiers, and tree generation have string specs instead of using Lua tables and functions to generate them, which makes debugging and working with them in editors a nightmare. It's moderately insane. So if you're willing to try after reading this, you're already doing something impressive.

### 1.2.4. Lua Version

Luanti uses LuaJIT by default, but can use Lua 5.1. Anything introduced in Lua 5.2 and beyond is unlikely to be supported, so please don't assume use any of that. Bit operators _might_ be supported depending on the version of LuaJIT, but Luanti directly supports the bitop library for binary operations (so that's a safer bet). Any further info can be found on the [official documentation page](https://docs.luanti.org) or the [official Lua API page](https://api.luanti.org).

### 1.2.5. Luanti Game Creation/Modding Resources

Those are heavy on the reference and light on the in-use context though, so as the docs site suggests have a look at the [unofficial modding book](https://rubenwardy.com/minetest_modding_book/en/index.html). [Luanti Videos](https://www.youtube.com/@LuantiVideos) on YouTube also has some good instructionals for starting out with [Luanti](https://youtube.com/playlist?list=PLPgcVM1hYvqC_r2uryweofgbP3xifdTqX&si=7iZwVb0UX4pCf-Xt)/[Minetest](https://youtube.com/playlist?list=PLPgcVM1hYvqCgBpQvdei05EJcS-z_JNgq&si=b0m57lEW7kAI5ywE) modding and game creation.

## 1.3. Skyblock Zero Code Style

No matter where you're coming from, the aim of this codebase is to be easy to read and participate in maintaining and contributing to. That's a lofty goal that we might not always reach, but it's also one that continually reminds us not to set the bar so high that it prevents easy entry. Lua is simple to learn and easy to write, but it can be very hard to read if the people that wrote it were't thoughtful, forward-thinking, or modest about it at the time. So let's not be like them. Let's try to be better. It's not a competition; it's a community. The rising tide lifts all ships and such.

### 1.3.1. Simple/Familiar > Clever/Elaborate (Usually)

- Prefer straightforward control flow and familiar Lua patterns.
- Choose names that explain the value's purpose and a function's responsibility.
- Avoid clever compression, unnecessary indirection, and abstractions that hide what the code is doing.
- Write code so that a reader can follow the normal execution path without jumping through many files.

### 1.3.2. Use the Real API

- Use the Luanti API and standard Lua directly when their behavior is already clear.
- Do not add thin, nominal wrappers around recognizable API calls or ordinary Lua operations.
- Keep a helper when it adds meaningful behavior, enforces a useful invariant, or gives a complex operation a clear name.
- Do not create an abstraction solely to make a call look project-specific.

### 1.3.3. Keep Code Cohesive

- Organize code by topic and responsibility.
- Split files when they contain distinct responsibilities with clear boundaries.
- Avoid monolithic files, but do not fragment a genuinely cohesive or difficult-to-separate topic just to make files smaller.

### 1.3.4. Clear and Consistent Names

- Use descriptive, unabbreviated `snake_case` names for variables, functions, modules, and files.
- Abbreviate only when the meaning is universally obvious in the immediate context.
- Prefer `player_inventory` over `plr_inv`, and `recipe_category` over `rcat`.
- Use lowercase names by default, with two exceptions:
  1. `flow.widgets` members should have their first letter capitalized.
  2. File-wide constants (variables used like enums instead of relying on magic numbers) may use capitalization.
- Name functions after the action or result they represent. Avoid vague names such as `handle`, `process`, or `do_stuff` when a more precise name is available.
- Keep names consistent across a feature rather than inventing several terms for the same concept.