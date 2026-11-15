# Point Search Tree

Notes on `futil.PointSearchTree` (`data_structures/point_search_tree.lua`). These were written by the upstream author (flux) in the first person and moved here from the source file's header comment.

A data structure which can efficiently retrieve values within specific rectangular regions of 3d space.

The closest relevant descriptions of this problem and solution are in the following:

- <https://en.wikipedia.org/wiki/Min/max_kd-tree>
- <https://medium.com/omarelgabrys-blog/geometric-applications-of-bsts-e58f0a5019f3>

Creation is O(n log n). Finding objects in a region is O(m + log n) if there's m objects in the region.

## Motivation

The hope here is that this will provide a faster alternative to `core.get_objects_in_area()`. That currently iterates over *all* active objects in the world, which can be slow when there's ten thousand or more of objects in the world, and you are only interested in a few of them. In particular, the your-land server usually has 5-8 thousand objects loaded at once, and can have hundreds of mobs calling `get_objects_in_area` every couple server steps. perftop definitively implicated this routine as being a major source of lag. The question, now, is what to do about it.

The current implementation doesn't allow for insertion, deletion, or changes in location. If your points move around, you're gonna have to rebuild the whole tree from scratch, which currently limits the usefulness.

An open reading item for this structure is in [TODO.md](TODO.md).

## Footnotes about the algorithms

Currently, we're hard-coding the usage of the [median of medians](https://en.wikipedia.org/wiki/Median_of_medians) algorithm as the pivot strategy, as this resulted in unexpectedly dramatic improvements over random selection in some informal performance tests i did.

## Footnotes about results

Currently, performance can range from taking 1/20th of the time of the engine call, to 100 times as long. This makes me realize that this is worth pursuing, but probably this will need to be ported to c++ to consistently provide a benefit. But, i'll absolutely need to figure out a self-balancing strategy before that'll be appropriate.
