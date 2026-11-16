# Release 47

### New Content / Added Features

* **Made screwdriver rotation much more intuitive** (@AbbyRead) in PR #155 - `33164a50`
* **Added support for modders to add custom music via sbz_api** (@AbbyRead) in PR #151 - `5491fa8d`
* **Added modding support for meteorites and the settings screen** (@f3mboy-phoenix) in PR #153 - `03608743`
* **Exposed instatube insert/can_insert on public API** (@f3mboy-phoenix) in PR #150 - `2fab7f6a`
* **Added reinforcement paste and crushed dwarf orb** (@f3mboy-phoenix) in PR #150 - `21f18db5`
* **Added reinforced emittrium glass node and recipe** (@f3mboy-phoenix) in PR #150 - `7d357323`
* **Added reinforced power cable and an airtight variant** (@f3mboy-phoenix) in PR #150 - `45e2f95b`
* **Added power and battery instatubes for combined item and power transport** (@f3mboy-phoenix) in PR #150 - `70760416`
* **Reworked sbz_stairs into its own thing: sbz_sub_blocks** (@AbbyRead) in PR #152 - `5e8d19e8`
* **Added layered snow mechanics** (@AbbyRead) - `29065673`
* **Added Abyss content** (@AbbyRead) in PR #157 - `61f711e6`
* **Made Abyssal Orb teleport out of abyss** (@JaneJuice) in PR #157 - `be1dfffc`
* **Made abyssal orb ore spawn in gravity well realm** (@JaneJuice) in PR #157 - `6b01db04`
* **Added abyssal orb ore node** (@JaneJuice) in PR #157 - `2e48b3aa`
* **Added mysterious orb recipe** (@JaneJuice) in PR #157 - `5897b28b`
* **Added super jetpack textures** (@JaneJuice) in PR #157 - `422cf059`
* **Added super jetpack** (@JaneJuice) in PR #157 - `0e9f58a8`
* **Made super jetpack parts appear in loot containers** (@JaneJuice) in PR #157 - `7cad6589`
* **Added jumpdrive remote controller** (@JaneJuice) in PR #160 - `4a57a154`

### Major Bug Fixes

* **Fixed memory controller** (@ilikecats) in PR #147 - `b74c1ff2`
* **Fixed a luacontroller crash from bad arg to wait()** (@frogTheSecond) - `121f2a01`
* **Fixed nil `max` variable use in battery tubes** (@JaneJuice) in PR #154 - `8d5c9178`
* **Added realm regen command and fixed dev_abyss_state crash** (@JaneJuice) in PR #157 - `5afb11af`
* **Fixed conf shadowing with local** (@JaneJuice) in PR #157 - `3f244ae1`
* **Fixed stale vm and stale cache jumpdrive issues** (@JaneJuice) in PR #160 - `2a3a428e`
* **Fixed smartshop crash when buying without payment** (@JaneJuice) in PR #159 - `dd09c03c`

### Fixes & Improvements

* **Fixed string wrapping (as much as possible given Luanti's gettext implementation)** (@AbbyRead) - `43da1071`
* **Fixed qb discrepancy noticed by Maxoo** (@AbbyRead) in PR #145 - `4a0a73ea`
* **Fixed qb discrepancy noticed by Forburnt** (@AbbyRead) in PR #145 - `aea97e71`
* **Reassigned room container ID** (@ilikecats) in PR #147 - `3a450d7e`
* **Updated questbook credits** (@chefzander) - `94cc8f04`
* **Added tomsterBG to the list of contributors in the credits** (@AbbyRead) - `5282ed54`
* **Made emittrium drop from emitters if puncher's inventory is full** (@AbbyRead) in PR #146 - `1bebe899`
* **Documented the Gamer Processing Unit** (@frogTheSecond) in PR #148 - `bfcbf1e7`
* **Fixed a bug and merged changes** (@frogTheSecond) - `dae26293`
* **Fixed background formspec element in theming** (@f3mboy-phoenix) in PR #153 - `384a8c56`
* **Disabled colorium powder meteorite** (@AbbyRead) - `89f401c9`
* **Optimized switching station performance with batteries** (@JaneJuice) in PR #154 - `af56cb94`
* **Created an sbz_tools modpack to house orphan tool item mods** (@AbbyRead) - `779c3fff`
* **Removed unneeded aliases from screwdriver** (@AbbyRead) in PR #155 - `e08ea594`
* **Modified colorium floor's look a bit** (@AbbyRead) - `dde68ea5`
* **Fixed color parsing garbage on poorly-wrapped string when placing protector blocks** (@AbbyRead) - `a2e0f441`
* **Made strange blob spread match sub-block shape** (@JaneJuice) - `025e2e2f`
* **Added failure notification to builder when it's used on protected zones** (@AbbyRead) - `c1f8b49e`
* **Updated pebble enhancer questbook entry** (@JaneJuice) in PR #156 - `24ef9665`
* **Made dying not briefly take out of abyss** (@JaneJuice) in PR #157 - `f0b2bdba`
* **Removed PD()** (@JaneJuice) in PR #157 - `f3082be0`
* **Added VoxelManip for realm walls and floors** (@JaneJuice) in PR #157 - `d1d0abf5`
* **Added Abyss dependency declarations** (@JaneJuice) in PR #157 - `eab60e73`
* **Applied Stylua pass** (@JaneJuice) in PR #157 - `92e5edb1`
* **Fixed sbz_stairs rename in abyss blocks** (@JaneJuice) in PR #157 - `d336a6c1`
* **Hid creative parts of abyss from encyclopedia** (@JaneJuice) in PR #157 - `e71c556a`
* **Fixed sbz_sub_blocks registration in abyss blocks** (@JaneJuice) in PR #157 - `31e58cca`
* **Made super jetpack respect no fly list** (@JaneJuice) in PR #157 - `d2be423d`
* **Fixed rebase issues with colorium floor** (@JaneJuice) in PR #157 - `036e6fc3`
* **Changed voxelmanip to get_or_load for networks** (@JaneJuice) - `f0e7d7c6`
* **Fixed clump placement and merge against south-facing block side** (@AbbyRead) in PR #162 - `06cc52bf`
* **Made storinators and drawers get items they are placed on** (@JaneJuice) in PR #161 - `84b0de78`
* **Made drawers not breakable by bare hand** (@JaneJuice) in PR #161 - `52b61bd5`
* **Fixed formatting error in smartshop code** (@JaneJuice) in PR #159 - `7849597b`
* **Converted extended_placement submodule to regular directory** (@AbbyRead) in PR #158 - `004e76b3`
* **Updated extended_placement license and fork info** (@AbbyRead) in PR #158 - `c349fd52`
* **Reformatted extended_placement** (@AbbyRead) in PR #158 - `733f24d0`
* **Updated the game's readme and split the copyright info into its own doc** (@AbbyRead) - `7ac1ddcd`
* **Gated trigger events to realm rooms only** (@AbbyRead) in PR #165 - `e5aa6945`
* **Improved AOE scan logic and performance in block_helpers.lua** (@AbbyRead) in PR #165 - `3ac12233`
* **Changed a per-tick vector allocation to a module-level constant** (@AbbyRead) in PR #165 - `6fb20da1`
* **Cleaned up block_helpers per-player state on disconnect** (@AbbyRead) in PR #165 - `e268f8bf`
* **Added explanatory comments to block_helpers.lua** (@AbbyRead) in PR #165 - `81256b92`
* **Fixed dead on_step_off code in block_helpers.lua** (@AbbyRead) in PR #165 - `38fb2ca9`
* **Added Instatube net filter per item and avoided table shuffle** (@JaneJuice) in PR #164 - `3a6b974e`
* **Improved Instatube profiling and debug tool** (@JaneJuice) in PR #164 - `5b6e8574`
* **Moved super jetpack main portion of the texture down a pixel** (@AbbyRead) in PR #166 - `42dab48c`
* **Removed a corner pixel from each side of the super jetpack harness and incorporated wings and mounts into it** (@AbbyRead) in PR #166 - `722a2d6b`
* **Reverted super jetpack thruster texture scaling and did slight contouring** (@AbbyRead) in PR #166 - `2aef7429`
* **Ran optipng over abyss mod texture files for better file size** (@AbbyRead) in PR #166 - `bb0553fc`
* **Fixed octant bitmask facedir chart html generator script** (@AbbyRead) - `51d97094`

# Release 46

### New Content / Added Features

- **Added Giga-Crusher to the game** (@JaneJuice) in PR #88 - `41141556`
- **Added colorium floor** (@lnee) - `a10eaa26`
- **Cut blocks into any 2x2x2 shape (CNC and stairs overhaul)** (@AbbyRead) in PR #125 - `52040852`
- **Made snowballs throwable** (@JaneJuice) in PR #86 - `cd560d65`
- **Made snowballs click switches** (@JaneJuice) - `f1e6ddbc`
- **Made drawers rotatable in any direction** (@The4codeblocks) in PR #77 - `86bfb637`
- **Added rotation support to meteorite maker** (@JaneJuice) in PR #89 - `e5db3cfd`
- **Made fluid capturer "wallmounted" to allow rotation** (@The4codeblocks) in PR #85 - `d6646620`
- **Use all of the extended palette colors now** (@AbbyRead) in PR #83 - `ae828359`
- **Fixed extended palette index for area container walls** (@AbbyRead) in PR #127 - `aaf614c9`
- **Reworked metatool API and improved copytool** (@AbbyRead) in PR #134 - `8fc102e8`
- **Enhanced pebble enhancers and radiation sources** (@Jane Juice) in PR #96 - `fe80590f`
- **Added colorium floor (also cuttable!)** (@lnee) - `a10eaa26`
- **Added some custom crosshairs for style and visibility** (@AbbyRead) in PR #128 - `95d9b03c`
- **Added 'Lonelyhood' by yd as bgm7** (@chefzander) in PR #137 `e91b02f997`

### Major Bug Fixes

- **Fixed fleet controller crash** (@JaneJuice) in PR #90 - `cc7fca15`
- **Fixed stale target_pos usage with wormholes bug** (@JaneJuice) in PR #87 - `dc16042d`
- **Fixed strange crash with trees** (@frogTheSecond) in PR #76 - `f890c011`
- **Added a check to make sure you can damage** (@AbbyRead) in PR #104 - `c7b0f6ba`
- **Fixed quest unlocks by updating stragglers to qid slugs** (@AbbyRead) in PR #97 - `bd16af15`
- **Ensured all axes are present in sbz_luacs.is_vector** (@Camelia Lavender) in PR #123 - `b7bcecd5`
- **Fixed autocrafter dupe** (@Jane Juice) in PR #101 - `ab416730`

### Fixes & Improvements

- **Improved meteorite collision** (@The4codeblocks) in PR #91 - `f4ebe1e7`
- **Improved screen inverter potion texture** (@AbbyRead) in PR #115 - `5382aec3`
- **Improved fluid cell textures** (@AbbyRead) in PR #115 - `fd3862c3`
- **Improved firework texture** (@AbbyRead) in PR #115 - `3f68d7c5`
- **Added inventory textures for the antiblocks** (@AbbyRead) in PR #115 - `5cba1c25`
- **Repaired simple charged field decay abm** (@AbbyRead) in PR #131 - `ce18bbd9`
- **Made shock crystal shock & play sound when thrown** (@Jane Juice) in PR #103 - `ca79e17f`
- **Allowed painting of dwarf planet stone directly** (@AbbyRead) in PR #129 - `cd2de5aa`
- **Added creative-only item hiding to encyclopedia** (@AbbyRead) in PR #126 - `1ce2eb5b`
- **Fixed stray white pixel in the nand gate texture** (@AbbyRead) in PR #73 - `e588a542`

### Miscellaneous Maintenance

- **Made excessive log messages opt-in** (@AbbyRead) in PR #105 - `8bedd839`
- **Replaced mention of Github with Codeberg** (@Coma Berenices) - `dc0c5a9e`
- **Misc. fixup ("almost forgot the most important part")** (@The4codeblocks) - `fbfcee66`
- **Reverted commit `94ad6b84`** (@The4codeblocks) - `277a1ac5`
- **Updated mods/sbz_power/ui.lua** (@The4codeblocks) - `26ba2e3f`
- **Renamed the extended stairs mod to sbz_stairs** (@AbbyRead) - `5ae2624c`
- **Renamed all the functional instances of stairs to sbz_stairs** (@AbbyRead) - `06e73b2c`
- **Improved translation support** (@AbbyRead) in PR #100 - `1f5072f5`
- **Fixed unnecessary logs caused by slua changes** (@AbbyRead) in PR #105 - `17fe18fd`
- **Refactor a bunch more recipes** (@AbbyRead) in PR #124 - `303b8a1f2f`

# Release 45

### New Content

- **Added secret runes for the player to discover** (@ChefZander)
- **Added Fission Bombs** (@JaneJuice) in #5
- **Massive redesign and improvement of luacontrollers** (@frogTheSecond) in [#6, #63]
- **Added ability to view non-secret quests in creative mode/priv** (@ComaBerenices, @F3mboyPhoenix) in #7
- **Added quest validation** (@ComaBerenices, @F3mboyPhoenix) in #7
- **Added back-crafting recipes for CNC'd nodes** (@AbbyRead) in #16
- **Added a recipe lookup slot (and moved the trash slot)** (@AbbyRead) in #19
- **Added an option to sort encyclopedia pane alphabetically** (@AbbyRead) in #36
- **Added check for emittrium input into emittrium reactor** (@lazy-orb-weaver) in #37
- **Improved area containers** (@lnee) in #52
- **Implemented batch processing of starlight catchers** (@JaneJuice) in #53
- **Improved wormhole functionality** (@JaneJuice) in #57

### Fixes & Improvements

- **Fixed unlock condition of "Bricks" quest** (@ComaBerenices) in #3
- **Fixed Refined Firmament recipe** (@ComaBerenices) in #4
- **Changed explosion destruction calculation style** (@JaneJuice) in #5
- **Fixed a potential bug with charged fields** (@frogTheSecond) in #6
- **Fixed or improved various sound effect implementations** (@lazy-orb-weaver, @AbbyRead) in [#17, #30]
- **Implemented semi-dynamic placement of damage/breath/stamina bars** (@AbbyRead) in #20
- **Fixed jetpack icon misrepresenting state on re-join** (@lazy-orb-weaver) in #31
- **Fixed BGM volume slider initialization** (@AbbyRead) in #32
- **Added shift-click transfer to/from antimatter generator** (@AbbyRead, @watilin, @frogTheSecond) in #33
- **Fixed core texture rendering (in-game background screenshot as well)** (@AbbyRead) in #34
- **Fixed pipeworks insert logic for autocrafters** (@lazy-orb-weaver) in #38
- **Fixed crash on flatpak Luanti from antimatter generator sound effect loop** (@lazy-orb-weaver, @AbbyRead) in #39
- **Changed particle spawn from jetpack to greatly reduce screen spam potential** (@lazy-orb-weaver) in #41
- **Fixed skybox cutouts by disabling buggy cave detection logic** (@AbbyRead) in #46
- **Fixed autocrafter cache duplication** (@lazy-orb-weaver) in #48
- **Fixed nodebreaker crash from unknown item or inverting potion** (@JaneJuice) in #64

### Localization

- **Added questbook localization support** (@AbbyRead) in #10
- **Added incomplete and mostly-unverified Japanese localization for testing purposes** (@AbbyRead) in #10
- **Increased localization/translation support (mostly just backend right now)** (@AbbyRead) in [#10, #35]
- **Fixed blast furnace localization string** (@lazy-orb-weaver) in #45

### Code Quality & Documentation

- **Removed unhelpful log warnings** (@AbbyRead) in #11
- **General code refactoring and reformatting (stylua, minetest → core, etc.)** (@ComaBerenices, @frogTheSecond, @AbbyRead) in #15
- **Fixed some documentation typos** (@AbbyRead) in #20

# Release 42

- Added a setting that toggles the welcome message
- Separated submodule contributions from sbz contributions in credits, so that people that have nothing to do with sbz don't get confused
- Added wormholes
- Fix crash with questbooks in node breakers
- Stubes (still hidden):
    - Moved to codeberg
    - Added the ability to put items and take away items by a player
    - (Hopefully) fixed a crash

# Release 40

- Development resumed again!
    - We are still looking for contributors, if you enjoy SBZ and want to contribute, please do so!
- **Fixed various bugs** - main point of the release
- Added new background music
- Reworked autocrafters (They now require a crafting processor, old autocrafters will remain functioning with 1 craft/s speed)
- Made robotic arms and annihilators stackable, and removed wear from them
- Made manual crafters slightly cheaper
- Re-worded some quests to be more readable
- Made emitter reactor core cost less
- Documented instatube performance, make sure to check the questbook page.
- Room containers
- License fixups
- And probably MUCH MUCH more but it just wasn't documented in here

# Release 38

### The main stuff

- Large Liquid Storage - another multiblock, you won't guess what it does
- Fixed meteorite attractor entities sometimes just multiplying
- Added a gruvbox theme
- Optimized pattern storinators
- **Removed epidermis** due to it being buggy
- Added manual crafters, you can learn more in questbook
- Added hotbar switching, see questbook's `General Info` quest
- Stamina and HP will get automatically hidden when full.
- Made meteorite nodes expire after 3 hours (from 1 hour)
- Made meteorite nodes drop a lot more stuff
- Made CNC machines support automation, *you can now automate stairs :D*
- Split up the completionist questline, made a `Secrets` questline
- Made screen inverter potions work in certain colorium planets
- Made the high power electric furnace consume 30 power
- When you break a container with items, the items will now try to go to your inventory before dropping on the ground
- Added a way to craft matter platforms back into matter blobs
    - Extended the matter platform selection box
- Fixed bugs where colorable items that were dug, did not stack with the ones that were freshly crafted
- Added a zoom fov setting

#### More player settings (See inventory -> settings icon)

- Finally made hotbar size be customizable
- HP gets automatically hidden when full by default, disable it in player settings

### Internal Improvements

- Instead of using a hacky crafting system dependant on unified inventory, sbz now has it's own way of doing crushing/centrifuging/whatever with machines
- In the various lag statues, switched away from using `core.get_us_time`, and instead using `os.clock`, i don't know if this is actually better

# Release 37 - sorry for the long wait :) - the "Oh UI looks decent now... and what's that? it's not a buggy mess anymore?"

- Fixed instatubes sometimes not working
- Added bricks and wooden planks
- Fixed one pixel of pebble being transparent (Yes, you weren't crazy!)
- Fixed a lot of bugs with instatubes and specifically instatube teleport tubes
- Added starlight catchers
- Optimized habitat regulators
- Fixed cycling instatubes not behaving correctly
- Added an instatube debug tool
- Fixed a bug where luacontroller linkers weren't respecting protections (yikes)
- Optimized drawer controllers
- Fixed node preservers not preserving the contents of "wielders" (punchers, node breakers, deployers)
- Fixed instatubes not playing nice with item sorters
- Added paper and books
- optimized instant tubes like a lot
- Made wielder priority be smaller
- Added a rare `secret :>` colorium planet variation
- Added sensors and logic gates and machine controller and switches and yeah a lot of stuff
- Added THEMING, ui doesn't look bad now
- Fixed instatubes quest always being unlocked
- Fixed bulk placer tool quest always being unlocked
- Made drawers undiggable when filled with anything
- Changed questbooks

# Release 36 - "Oh no... there is stuff to fix actually, oops" Update

- Fixed a bug with instatubes that made them behave really strangely, when a server restarted
- Added the height limit for emitters back
- Added a command that removes all pipeworks tube entities
- Fixed bugs about meteorite spawning (they could previously only spawn near spawn)
- Buffed the spawn rate on multiplayer (For each person, a meteorite will spawn)
- Fixed instatubes not "internally connecting" when machines are placed near them
- Fixed wielders (punchers/node breakers/deployers) making a big amount of entities in certain situations
- Fixed instatube quest being always visible
- Made luacontroller "ram" limit to be 400kb (from 1mb)
- Re-wrote the "Introduction" luacontroller help page
- Fixed blast furnace not breaking properly when digging a blast furnace controller
- Made instatubes colorable and fixed a bug where instatubes that were dug weren't stackable with freshly crafted ones
- Made antimatter platforms explody
- Fixed one way instatube textures being in the wrong direction

# Release 35 - "Optimization update"

- made pipes and tubes smaller (1/4th of a node => 3/16th of a node)
- fixed some bugs
- made fluid pipe look better
- added instatubes
- Added blast furnace
- Made switching station lag not show fractions of milliseconds
- Optimized switching stations
- Optimized super powered lamps
- Optimized reactors
- Optimized fluid transport
- Added teleport batteries (thanks to lnee)
- Made drawers support filter injectors
- Made drawers color-able
- Made copytool copy filter injector "exact match mode"

# Release 34

- Added a recipe to memory controller
- Added an info page "Overflow Handling"
- Added an "Items destroyed: " infotext to item voids
- Improved some quests by adding images
- Made burners store CO₂
- Fixed rare bugs with filter injectors

# Release 33

- Fixed a bug where filter injectors didn't work with one way tubes
- Added one direction tube
    - A tube that accepts items from all directions, but sends them to only one direction
- Fixed meteorite sounds being heard by everyone
- ***BREAKING*** (for multiplayer, for logic nerds): made formspec screens "public"
    - If you have a formspec screen that you don't want the public accessing, please check the `clicker` field
- Fixed logic components not sending info to luacontroller after jump
- Fixed bug where filter injector sometimes sent too many items, causing them to sometimes be thrown out
- Made robotic arms be able to repair broken tubes
- Made creative batteries and generators diggable
- Added things to small protector's documentation
- Fix simple alloy furnace sounds being heard by everyone, regardless of their distance to the audio source
- Made jumpdrive only be able to get power from batteries that are in its range.
- Fixed reactors only saying that their fuel rods are used 0%
- Added node preserver
- Removed the teleport request mod, **servers will have to add it back**
- Fix strange blob crashing the server, when consuming a node with inventory
- Fixed partially/completely full storinators's drops
- Added bulk replacer tool
- Increased the range of planet light control
- Added copytool
- Improved autocrafter UI a little bit
- Fixed jumpdrive travelnet compatibility
- Fixed compatibility with nodes that used on_movenode (so including travelnet)
- Make Meteoric matter decay
- Make tree mutations way more potent (lowered to 10 mutations, but without the "60% chance of preventing a mutation" check, and made mutations much more likely)
- Added pitch variations to some sound effects
- Made luacontroller's `pos` global change in the main environment if the luacontroller has been jumped
- After an "sbz moment", it was decided that strange blobs should be able to explode
- Changed planet mapgen a bit, made bluestone/redstone more common
- Changed how trees get generated, decreased the maximum tree size
- Changed the linker tool so the waypoints have a maximum view range of 100
- Fixed a lot of lighting bugs when the smooth lighting setting is disabled
- **Re-worked organics a bit**
- Added /playtime and /afk
- Added colorium glass
- Nerfed how much CO₂ colorium tree trunks and colorium tree leaves make when burning
- Made node breakers, deployers, punchers, turrets give power to items that require it
- Fixed pat.* library
- Fixed bug with meteorite sounds being able to be heard by anyone
- Corrected Antimatter Blob quest's misinformation
- Added memory controller
- Made hologram projectors be able to animate models
- Fixed the default editor's disk menu  being weird sometimes

# Release 32

- Fix the bug with filter injectors crashing the game when directly outputting to accelerator tubes
- Fix background music being at 0% volume by default

# Release 31

- Make the data disk description more accurate - they can only hold 20 kilobytes, not 1 megabyte
- Re-worked how meteorite attractors/repulsors attract players when holding neutronium - You now no longer can move yourself, and experience zero gravity
    - This allows for making orbits if you are skilled
- Added the turret
- For luacontrollers (_G refers to the global environment)
    - Added _G.chat_debug(msg) to both environments, check your nearest knowledge station
    - Removed _G.origin from the main environment
    - Added _G.pos to editor environment
    - Added _G.full_traceback to the editor environment
    - Fixed matrix screens being wildly inaccurate
    - Added some examples to the knowledge station
- Cleared up "Growing Plants" quest
- Fixed some nodes being considered as solid to the habitat
- Breaking: enabled cyclic mode for pipeworks
    - Items will now no longer prefer to go one direction if you have something like a tube with branches, or an item sorter, instead they will cycle thru all the directions, make sure you check your factories
- Enabled backface culling by default on the tubes, tubes will now look much cleaner at the cost of some visual bugs
    - Added a setting to toggle tube backface culling
- Storinators can now be colored with the coloring tool
- Neutronium storinators can now sort by name (if they are placed after the update, existing neutronium storinators will not have this capability)
- Added CO₂ compactor (stores CO₂ like a "CO₂ battery" would)
- Fixed autocrafter behavior with pipeworks (now overflow handling with item voids is made easy)
- Made item sorter and item void textures better
- Added "Organics Automation" page to questbook
- Fixed ladders for the 2nd time - now they are only vertical
- Added warpshrooms quest
- Better documented the reactor quest
- Re-worked how jumpdrives interact with protections
- Changed the behavior of filter injectors so that they don't try to push stuff out when the inventory they are trying to push stuff to is clearly full
- Re-worked and fixed bugs with logic item transport

# Release 30

- Fixed crash bugs with jumpdrive and moving nodes with luacontrollers
- Added lead shielding

# Release 29

- Notice: Releases may be really small like this one, or HUGE like release 28
- Started doing changelogs again
- Added more "info sections" to the questbook, told people that you can hold right click to the core in the questbook
- Fixed a bug where colorium storinators needed stemfruit... instead of colorium xD
- Made bronze slightly darker
- Added Teleport Tube, and the proper quests for it
- Changed some stuff about how jumpdrive moves nodes that need special compatibility
    - If this creates any bugs, please report them!
- Fix bug with the "Radiation shielding" text
- Fireworks have been improved
- Client lag with molten liquids should be reduced
- Fixed a bug with ladders, where they refused to go in certain directions
- Compressed images, lossy compressed the background to 200kb

# Release 10

- Completely recode energy system to use "Cosmic Joules" instead of "Global Power"
- Pipe-based energy system
- Removed quest "Global Power"
- Added questline "Emittrium"
- New quests: "Obtain Emittrium", "Emittrium Circuits", "Power Pipes", "Batteries", "Reinforced Matter" and "Angel's Wing"
- new secret quests
- several ui fixes and a craft guide system
- added Starlight Collectors
- Stopped doing changelogs

# Release 9

- New questline "Decorator"
- Moved "Emitter Imitators" to the Decorator questline
- New quest: "Photon Lamps" in Decorator Questline
- Added Photon Lamps
- Fixed a bug reported by @theidealist (ty)
- Secret quests now show up in the questbook as ???

# Release 8

- Questbook now has questlines
- Primitive Questbook API documentation added (see docs folder)
- Questbook has new types of quests
- Quests may now require other quests to be completed to be viewable
- Added secret quest "Emptiness"
- Improved indicators on quests

# Release 7

- fix the questbook reminders
- player is now invisible, replaced by a white particle trail
- removed players hand
- Add 3 new quests "Global Power", "Pretty Pebbles" and "Concrete Plan"
- Rightclicking the core will now also give materials
- Bumped 'Advanced Extractor' chance to extract 'Core Dust' from 1/50 to 1/25
- Add Dirt, Soil and Stone Nodes
- Add 'Raw Emittrium' and 'Pebble' Items

# Release 6

- 'Emitter Imitator' now gives off twice as much light
- Introduced the Quest Book instead of the Guide (which has been removed)
- Ported 7 Quests over from the old quest system
- Added 6 new quests covering most of the current gameplay
- Particles when completing a quest
- use /qb to get the questbook on old worlds
- Custom hotbar textures

# Release 5

- Fixed an issue with infinite negative energy reported by @fgaz

# Release 4

- Fixed sneaking being insanely fast for no reason
- Fixed bugs with Generator where it would give infinite energy / take infinite energy
- Added conversion chamber craftitem
- Added Organic Converter (not usable so far)

# Release 3

- Fixed power not getting removed when removing a running generator
- Added space-like physics
- Added a sound when placing a machine
- Added a sound when opening a machine's formspec
- Added a sound when Simple Charged Field or Charged Field Residue decays
- Added Storinators
- Added Simple Circuit and Retaining Circuit
- Added Matter Plate

# Release 2

- Added Advanced Matter Extractor
- Made Emitters display a message when clicked
- Added "Advanced Extractors" Optional Quest / Achievement
- Fixed Infinite Energy, see: <https://content.minetest.net/threads/8584/>
- Added Simple Charge Generator
- Added Emitter Immitator

# Release 1

- First release
