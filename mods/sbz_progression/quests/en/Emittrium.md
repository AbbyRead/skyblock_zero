# Questline: Emittrium
### ID: qid_ql_emittrium

### Text

Emittrium is a very important material when working with Cosmic Joules. This questline will teach you all about it.

### Meta

Requires:

## Obtain Emittrium
### ID: qid_obtain_emittrium

### Text

Do you see those blue nodes in the distance? They're called Emitters. To obtain Emittrium from them, you will have to build a bridge over to one.  
I would recommend to choose the closest one to you, but any Emitter works. Next, you'll need a Matter Annihilator. You can't destroy the Emitters, but you can chip away at them.  
  
Punch your Emitter of choice until it yields some 'Raw Emittrium'. We'll refine the Emittrium later, but for now we just need it in its raw state.  
  
Emitters have a 1/10 chance of producing Raw Emittrium, and a 9/10 chance of producing the same materials that the core does.

### Meta

Requires: qid_annihilator

## Power Cables
### ID: qid_power_cables

### Text

To transfer power from generators to machines, you'll need Power Cables. You can get a power cable with a shapeless craft using one Raw Emittrium and one Matter Plate.  
The cables will connect up and supply your machines with power, looking at your machine will show 'Running' if the machine is running.  
Also, if you put a machine next to another machine, it will conduct power to that machine, so you only need power cables in some cases.  
For example, if you have one area for plants, one area for manufacturing, cables are the nicest option to bridge the areas.

### Meta

Requires: qid_matter_plates, qid_obtain_emittrium

## Reinforced Cables
### ID: qid_reinf_cables

### Text

Tired of your cables breaking from getting hit by meteorites? Well you can make reinforced cables and airtight cables, but that requires Reinforcement Paste.
Reinforcement Paste is made with Crushed Dwarf Orbs and Strange Dust, and can be used to create Reinforced Emittrium Glass as well. Reinforcement paste can also be applied manually in world as well.

### Meta

Requires: qid_power_cables

## Starlight Collectors
### ID: qid_starlight_collectors

### Text

Starlight Collectors turn the light of stars into power for you to use. But the stars are very faint, so you'll need a lot of these if you want to power a whole factory!

### Meta

Requires: qid_obtain_emittrium

## Starlight Catchers
### ID: qid_starlight_catchers

### Text

Starlight Catchers are similar starlight collectors but more compact, generating 1 Cj/s.  
But unlike starlight collectors, they need **Photon-Energy converters**, to convert their energy into usable power.  
They won't do anything if you connect them directly to a Switching Station, as they provide power though the photon-energy converter.

### Meta

Requires: qid_starlight_collectors

## Emittrium Circuits
### ID: qid_emittrium_circuits

### Text

For some recipes related to storing or transferring power, you'll need Emittrium Circuits.

### Meta

Requires: qid_matter_plates, qid_obtain_emittrium, qid_retaining_circuits

## Batteries
### ID: qid_batteries

### Text

Sometimes, you'll need to temporarily buffer some energy. That's what the Battery is for. It stores up to 5 kCj of energy. You can craft it by surrounding a Emittrium Circuit with matter blobs.

TIP: Without batteries, all power that isn't being used for machines is wasted, with batteries you can store some of it.

### Meta

Requires: qid_emittrium_circuits

## Connectors
### ID: qid_connectors

### Text

If you want to turn machines on and off, you can use Connectors. They join two networks together, and you can click on them to turn them on and off.  
IMPORTANT: Make sure that only one of the two or more joined networks has a Switching Station, or they will blow up until reaching one.

### Meta

Requires: qid_emittrium_circuits, qid_reinforced_matter

## Angel's Wing
### ID: qid_angels_wing

### Text

The Angel's Wing can make you fly. Right-Click to use, it has 100 uses. To craft, surround an Emittrium Circuit with Stone. This recipe is temporary.

### Meta

Requires: qid_emittrium_circuits, qid_concrete_plan

## Movable Emitters
### ID: qid_movable_emitters

### Text

If you are tired of not being able to have emitters wherever you want, get a Movable Emitter. Your factory could use another Emitter, no?  
In the core of the ice planets there is a solution but be aware, you must be strong.  
  
Movable emitters can be duplicated with 8 phlogiston.

### Meta

Requires: qid_planet_teleporter

## Compressed Charge Generator
### ID: qid_compressed_charge_generator

### Text

A handful of Simple Charge Generators will not keep up with the bigger machines, and Antimatter Generators are still a long way off.

The Compressed Charge Generator fills that gap. It burns **Compressed Core Dust**, one every 20 seconds, and gives you `150 Cj`. That is five Simple Charge Generators in one block, and you get slightly more out of your dust than by burning it loose.

It accepts tubes, so feed it from a compressor and forget about it.

### Meta

Requires: qid_generators, qid_compressed_core_dust, qid_emittrium_circuits
