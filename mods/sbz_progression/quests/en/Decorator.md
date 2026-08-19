# Questline: Decorator
### ID: qid_ql_decorator

### Text

An island with just machines will look very boring! Use the knowledge from the Decorator Questline to spice up your island! These quests are not required for progression, but playing can get boring on an empty, barren, dark island. So don't just ignore this questline, okay? :P

### Meta

Requires:

## Compressed Core Dust
### ID: qid_compressed_core_dust

### Text

As you keep expanding your space station, you might wonder: "What am I going to do with all this Core Dust?". The answer to that question is to...  
  
Compress it! Compressed Core Dust can be used as a building material.

### Meta

Requires: qid_a_bigger_platform

## More Antimatter
### ID: qid_more_antimatter

### Text

You can also craft Antimatter Blobs. They give off extremely faint light and unlock some lighting nodes to light up your island.  
You can also make antimatter versions of some decorative blocks!  
  
Previously, they used to explode when next to regular matter, but with new updates they no longer do.

### Meta

Requires: qid_antimatter

## Anti-Annihilator
### ID: qid_anti_annihilator

### Text

Unfortunately, you again don't seem to be strong enough to destroy that node [antimatter nodes] once you place it, so let's craft something that can.

### Meta

Requires: qid_more_antimatter

## Screwdriver
### ID: qid_screwdriver

### Text

Screwdriver rotates nodes when you click on one with it.  
TIP: It acts NOTHING like the Minetest Game screwdriver!

### Meta

Requires: qid_antimatter, qid_introduction

## CNC Machines
### ID: qid_cnc_machines

### Text

Do you want shapes that aren't just full blocks, like stairs or slabs? Well get ready, because you're about to be spoiled for choice! With a CNC machine, you can cut certain block materials into ANY 2x2x2 shape!
  
Craft one, plop it down, power it, and put in a valid block type to have a selection of 21 unique shapes. 21 happens to be the necessary amount of shapes to form any 2x2x2 formation of sub-block cubes via facedir rotation (see Luanti documentation regarding facedir and param2 values).

*The node needs to be compatible with the CNC machine, it should have "This node can be cut using the CNC machine." as part of its mouse-over description text if it's cuttable.

### Meta

Requires: qid_emittrium_circuits

## Info: Sub-Block Shapes
### ID: qid_info_sub_block_shapes

### Text

A sub-block, or sometimes just called a "shape" refers to the kind of blocks you get as output from the CNC Machine. These are made up of "clumps", which is what we call single-octant portions of the 2x2x2 sub-block range.

Many shapes can be cut further into shapes with fewer clumps.You can also recombine them into full-blocks via the crafting grid, or even in-world! Seriously, try plopping some down.

In-world placement has robust rotation mechanics based on where you click on the side of a block when putting one down. This is intended as a way to avoid needing to use the screwdriver more than necessary.

When placing sub-blocks in-world, one on top of another, they will merge if possible, so long as you click an inner side.  So if you want to avoid that, just click on the outer portion (one of the sides that hits the full node border grid).

Note: Since sub-block shapes are implemented as actual nodes, you can't mix and match materials. So if you want to transition between materials, it has to be on the full node boundary, otherwise there will be a gap between materials.

PS: The luacontroller also supports sub-blocks! Kind of. It's mostly DIY right now, but there are some working examples in the luacontroller's build-in documentation. Just think, you can make animating in-world voxel displays if you try hard enough!

### Meta

Requires: qid_cnc_machines

## Factory Flooring
### ID: qid_factory_flooring

### Text

This is a node to use as floor for your factory, to give it those classic vibes.

### Meta

Requires: qid_a_bigger_platform

## Tiled Factory Flooring
### ID: qid_tiled_factory_flooring

### Text

A variation of Factory Flooring which adds even more tiling!

### Meta

Requires: qid_a_bigger_platform, qid_factory_flooring

## Factory Ventilator
### ID: qid_factory_ventilator

### Text

You might want a Ventilation system inside a factory, just saying.

### Meta

Requires: qid_factory_flooring, qid_crusher

## Reinforced Matter
### ID: qid_reinforced_matter

### Text

Normal matter isn't sturdy enough? Try this.

### Meta

Requires: qid_a_bigger_platform, qid_matter_plates

## Emitter Imitators
### ID: qid_emitter_imitators
### Text

Emitter Imitators are decorative nodes providing light.  
  
TIP: Emitter Imitators spawn a lot of particles when punched, try it!

### Meta

Requires: qid_a_bigger_platform, qid_more_antimatter

## Photon Lamps
### ID: qid_photon_lamps

### Text

Are Emitter Imitators too dim for you? Introducing: Photon Lamps!  
  
With this revolutionary technology you can light up your world the same way as with Emitter Imitators just brighter!  
  
To craft: A matter blob in the center, four matter plates in the corners and then just fill the rest of the spaces with regular Emitter Imitators.  
Boom! You're done! Now you've got yourself a Photon Lamp! No more sitting in darkness! Yay!

### Meta

Requires: qid_emitter_imitators, qid_matter_plates

## Phosphor
### ID: qid_phosphor

### Text

On the other hand, you can craft an Emittrium Circuit with an Emitter Imitator to make Phosphor, a very weak light source which however is turned on and off using power. This may be useful as an indicator of whether machines are working... or for discos.

### Meta

Requires: qid_emitter_imitators, qid_emittrium_circuits

## Signs
### ID: qid_signs

### Text

Do you want to write something that's visible in the world? You should consider crafting a sign.

### Meta

Requires: qid_antimatter

## Powered Lights
### ID: qid_powered_lights

### Text

Do you want to light up an area, cheaply? Powered lamps are the way to do it, if you find something cheaper its a bug.  
Or do you want to light up a huge area, the Super Powered Lamp is for you, it fills up a 13x13x13 cube with invisible lights for somewhat low power consumption!

### Meta

Requires: qid_switching_station, qid_more_antimatter, qid_emittrium_glass

## Coloring Tool
### ID: qid_coloring_tool

### Text

For coloring nodes.  
It requires 1 colorium per each node you are coloring.  
  
You extract colorium dust from colorium leaves, then you put it in the furnace.  
With that colorium, you make your tool.

### Meta

Requires: qid_colorium_trees

## Bricks
### ID: qid_bricks

### Text

More fancy traditional bricks to build with.

### Meta

Requires: qid_dirt

## Mystery Terrarium
### ID: qid_mystery_terrarium

### Text

I wonder what's in there...

### Meta

Requires: qid_growing_plants, qid_planet_ores

## Large Server Rack
### ID: qid_large_server_rack

### Text

A decor node that looks like a server rack, with rainbow LEDs.

### Meta

Requires: qid_engraver

## Ground Line
### ID: qid_ground_line

### Text

A line on the ground. Not fully 2D. Can be colored.

### Meta

Requires: qid_colorium_trees

## Power Ground Line
### ID: qid_power_ground_line

### Text

Line on the ground, just like Ground Line. Animated, conducts power like a cable.

### Meta

Requires: qid_colorium_trees, qid_power_cables

## Antiblocks
### ID: qid_antiblocks

### Text

Antiblock: Fully transparent node, which hides the faces of nodes behind them, allowing you to see through walls.
Airlike Antiblock: The same properties as the regular Antiblock, but you can walk through it.

### Meta

Requires: qid_colorium_trees, qid_antimatter
