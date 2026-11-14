# Saving tubed items

Design notes for `save_load_items.lua`, kept from the original code comments.

## Why a file in the world

A mod may need to save a lot of items (potentially up to 10 000 stacks, roughly 70 kB of data). Pipeworks solves this by making a file in the world named `luaentities` that uses `core.serialize`, which looks inefficient. It also only writes entities on shutdown, which would probably cause a dupe bug if Luanti segfaulted (but then there are likely bigger issues).

The saving does not need to be "the best way" or "perfect".

## What is saved

1. `stube.all_stubes`, with every tube state's `updated_at` set to 0 (`stube.current_update_time` could easily overflow into unsafe floats).
2. `stube.routing_states`.

Tube states also need to be verified on load: is there a tube of that type at that position?

## Format

The data is written with `core.serialize` and read with `core.deserialize`; writing a custom serializer was not worth it. When string buffers become available they should be used (if the project is still maintained, which upstream realistically expected it not to be).

## Limits

Due to the limits of LuaJIT, supporting more than 32 767 (2**16/2-1) item stacks cannot be guaranteed. If there are more than that and the data cannot be read, it is discarded.
