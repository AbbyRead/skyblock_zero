# Upstream Relationship

sbz_ui is a combination of mods that used to be separate: unified_inventory, unified_inventory_plus, sbz_player_settings, and what was sbz_ui before (mostly just theme data and prepends).

## What's Gone

Much of the code expecting `default` / Minetest Game but not relevant to Skyblock Zero has been remove. It's just not something we care about or can even make use of necessarily. If we left in code that isn't relevant to SBZ, that would make things harder on people trying to read through and understand all the code. It's defeating to find out things just literally don't make sense.

## What Included

The majority of the inventory screen feature set comes from unified_inventory. We could have left it at that, but everything was combined into one mod (`sbz_ui`) to make UI code easier to update, change, and maintain. Following through points of logic inside one mod is hard enough already.

## Flow-Based Backend

We've updated all the inventory UI code to use the Flow API instead of raw formspec. The Luanti community seems to agree that formspecs aren't the most ideal possible implementation of a UI framework one could hope for. Flow gets us closer to that ideal framework.

Now that we've updated our UI to use Flow, however, it becomes parsing out useful improvements for upstream contributions has to be done manually. `unified_inventory` very much still uses raw formspecs and long strings with what the programming community enjoys calling "magic numbers". So that's especially incompatible now, even though most of the inventory design and feature set is based on it.

## Further Info

Fork points and upstream URLs are in [COPYRIGHT.md](../COPYRIGHT.md). The forks are not kept in sync with upstream.
