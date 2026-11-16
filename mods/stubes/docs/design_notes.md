# Design notes

## Project status

The original tagline was "An attempt to be Luanti's best item transport." It was later struck out, with this note: after 2 months, perfectionism is how you kill a project. Some non-trivial visual bugs whose solutions sound more like leetcode problems are okay.

The upstream author encourages forking (or contributing to) the project to make a more generic version that is not limited to ItemStacks, and to make it better.

Major breaking changes are currently welcome. If you think there is no need for those, make an issue.

## Textures

The tubes use 32x32 textures, because upstream could not fit a recognizable arrow into a 32x32 texture without making the node bigger. The textures are in the style of Skyblock Zero. PRs for textures for other games are welcome.

This copy of the mod ships no texture files, although the default tubes refer to `stube_basic_tube.png`, `stube_fast_tube.png` and `stube_very_fast_tube.png`.

## Inspiration

This mod was inspired by the [Pipeworks Luanti mod](http://github.com/mt-mods/pipeworks) and by the [Mindustry game](https://github.com/Anuken/Mindustry).

## Terminology

In-game, STubes should refer to themselves as just item tubes, but in code and comparisons they should be referred to as stubes to distinguish them from other implementations of item tubes.

## Performance

* Tubed item visuals which are not near the player are not shown, so costly `move_to` calls are avoided.
* It should be able to handle 10 000 item stacks easily.
* "should be more than pipeworks I hope"
