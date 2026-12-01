# sbz_asteroids: Architecture

This document explains how the mod is put together and why. For function,
entity, node and config reference see [API.md](API.md).

## 1. Overview

`sbz_asteroids` adds asteroids to Skyblock: Zero. An asteroid is a slow,
non-physical cube entity that flies in a straight line, gets bent by
gravitational fields, and explodes on contact with terrain or a player. The
explosion destroys nearby nodes and leaves a small cluster of resource nodes
("meteoric" nodes) around an optional core node. Players can also build
machines to manufacture asteroids, detect them and steer them.

Feature groups:

| Group             | Purpose                                                    |
|-------------------|------------------------------------------------------------|
| Asteroid entity   | Flight, collision, explosion trigger, waypoint, sound      |
| Asteroid types    | Registry that maps a type name to the materials it leaves  |
| Spawning          | Natural spawning plus the `/spawn_asteroid` admin command  |
| Explosion         | Node destruction, rock formation, knockback, particles     |
| Gravity fields    | Gravitational Attractor/Repulsor nodes, neutronium items   |
| Asteroid Radar    | Detection machine, alarm, waypoints, predicted trajectory  |
| Asteroid Maker    | Machine that turns bulk items into a new asteroid          |
| Meteoric nodes    | Resource nodes left behind, with timed decay               |
| Waypoint HUD      | Generic world-position HUD markers (`sbz_api.*_waypoint`)  |

## 2. Dependencies

Declared in `mod.conf`:

```
depends = sbz_base, sbz_resources, sbz_power, sbz_chem, fakelib, playereffects
optional_depends = sbz_runes
```

Protection works through `core.is_protected`, so `areas` (or any other
protection mod) is not a hard dependency.

Also used at runtime without being listed in `depends`:

| Symbol / item                     | Used for                                         |
|-----------------------------------|--------------------------------------------------|
| `sbz_api.explode`                 | Node destruction (explosion.lua)                 |
| `is_air`                          | Air test when forming rock (explosion.lua)       |
| `sbz_api.register_machine`        | Radar (visualiser.lua)                           |
| `sbz_api.register_stateful_machine` | Maker, creates `_off` and `_on` node variants  |
| `sbz_api.crusher_drops`           | Drop table of Meteoric Metal (nodes.lua)         |
| `sbz_api.get_or_load_node`        | Force-load a node in the attractor LBM           |
| `sbz_api.server_optimizations`    | Shorter radar trajectory (visualiser.lua)        |
| `sbz_audio.*`                     | Node sound sets                                  |
| `player_monoids`, `playereffects` | The "attracted" player effect                    |
| `unlock_achievement`              | Secret achievement `qid_secret_attracted`        |
| `mesecon`, `pipeworks`            | Piston handling, maker tube support              |
| `fakelib`                         | Fake player used to drop items in the maker      |
| `sbz_runes:meteoric_rune`         | Rare drop (item name only, optional dependency)  |

## 3. Files and load order

`init.lua` defines the global table `sbz_asteroids = {}`, registers legacy
aliases (section 10), then loads the files below with `dofile`. Order matters
because later files read fields that earlier files add to the global table at
load time.

| # | File                | Responsibility                                          | Adds to global                                                        |
|---|---------------------|---------------------------------------------------------|-----------------------------------------------------------------------|
| 1 | `config.lua`        | Every tunable number, one table                         | `config`                                                              |
| 2 | `asteroid_types.lua`| Type registry and random type choice                    | `asteroid_types`, `register_type`                                     |
| 3 | `explosion.lua`     | Impact effects                                          | `explode`                                                             |
| 4 | `entity.lua`        | `sbz_asteroids:asteroid` entity                         | -                                                                     |
| 5 | `player_collision.lua` | Globalstep that explodes asteroids touching players  | -                                                                     |
| 6 | `commands.lua`      | `spawn_asteroid` privilege and chat command             | -                                                                     |
| 7 | `objects.lua`       | Identify asteroid entities (incl. legacy)               | `get_asteroid`                                                        |
| 8 | `spawning.lua`      | Natural spawn timer                                     | `spawn`, `find_spawn_pos`                                             |
| 9 | `nodes.lua`         | Meteoric nodes, neutronium, decay ABM                   | -                                                                     |
|10 | `waypoints.lua`     | Waypoint registry and HUD sync                          | `sbz_api.*waypoint*`                                                  |
|11 | `attractor.lua`     | Gravity field nodes/entity, `attracted` effect          | `get_attraction`, `attract`                                           |
|12 | `visualiser.lua`    | Asteroid Radar machine                                  | -                                                                     |
|13 | `asteroid_maker.lua`| Asteroid Maker machine                                  | -                                                                     |

Load-order notes:

- `commands.lua` (6) captures `sbz_asteroids.asteroid_types` and calls
  `sbz_asteroids.spawn` only at runtime, so `spawning.lua` (8) can load later.
- `entity.lua` (4) uses `sbz_api.set_waypoint` and friends only inside
  callbacks, so `waypoints.lua` (10) can load later.
- `entity.lua` captures `sbz_asteroids.explode` at load time, so
  `explosion.lua` must stay before it.
- `attractor.lua` uses `sbz_asteroids.get_asteroid` (from `objects.lua`) at
  runtime.

The `lua_ls/` folder holds `---@meta` definition files for the Lua language
server (LuaLS). They are not loaded by the game.

## 4. Data flow: life of an asteroid

```
 spawning.lua                      commands.lua            asteroid_maker.lua
 (timer, every 120 s,              (/spawn_asteroid)       (full item counts)
  25% chance)                           |                        |
      |                                 |                        |
      |  core.add_entity(pos, "sbz_asteroids:asteroid" [, staticdata=type])
      +----------------+----------------+------------------------+
                       v
          entity.lua  on_activate
            - no staticdata: pick type, aim at a nearby player
              (no player within 200 nodes: despawn)
            - staticdata = type: keep type, keep velocity (maker: zero)
            - unloaded > 600 s: despawn
                       |
                       v
          entity.lua  on_step (every server step)
            - check 3x3x3 nodes around, then raycast along velocity
            - liquids slow it down, solid nodes trigger explode()
            - trail particles, waypoint expiry
                       ^
                       | velocity changes (add_velocity)
          attractor.lua  attract()  <- Attractor/Repulsor entities
                       |
          player_collision.lua  globalstep: player within 1 node -> explode()
                       |
                       v
          entity:explode()  -> explosion.lua  asteroid_explode(pos, type)
            1. sbz_api.explode (break nodes, skipped for protected areas)
            2. place core node + random rock nodes (only if unprotected)
            3. knock players back
            4. particles (reduced if protected)
                       |
                       v
          nodes.lua  meteoric nodes: mined for drops, or removed by the
                     decay ABM after 3 hours
```

Parallel to the flight, the **Asteroid Radar** scans for asteroids every machine
tick and drives the waypoint HUD and the trajectory preview (section 6.6).

## 5. Key design decisions

**Non-physical entity.** Asteroids use `physical = false` so they can enter
unloaded chunks without the engine stopping them. Collision is done in Lua
(`check_node`) instead of by the engine.

**Two-stage collision test.** Each step the entity first checks a cube of
nodes around its center (`flight.node_check_radius`, default 1) and then
raycasts the distance it will travel this step. The raycast stops fast
asteroids from tunneling through thin walls. The explosion position for a
raycast hit is the node in front of the surface (`pointed.above`), so the
blast happens outside the node that was hit.

**Player collision is centralized.** One globalstep walks the connected
players and looks at objects near each player. This is cheaper than every
asteroid searching for players.

**Rare types live outside the safe zone.** `asteroid_types.random(pos)` rolls
the rare type only when `pos` is outside the protected cube (default
-100..100 on each axis), so the starting area never receives the rare type.

**Protection awareness.** The explosion passes the fake player name
`.asteroid` to `sbz_api.explode` and `core.is_protected`. Protected areas keep
their nodes, get no rock formed in them, and get fewer particles
(`explosion.protected_effect_divisor`).

**Entities are disposable, nodes are the source of truth.** Gravity field
entities exist only to run per-step logic. They delete themselves if their
node is gone, and three mechanisms recreate them (section 6.4). The Emerging
Asteroid in the maker has `static_save = false` and is recreated on demand.

**All tunables in one table.** Behavior changes should go through
`sbz_asteroids.config` rather than constants in code. The commands module is
the exception and keeps its own local constants (section 6.7).

## 6. Subsystems

### 6.1 Configuration (`config.lua`)

One nested table, `sbz_asteroids.config`, one sub-table per subsystem
(`spawn`, `entity`, `explosion`, `flight`, `waypoint`, `natural_spawn`,
`attractor`, `radar`, `maker`, `decay`, ...). Other files read from it, often
copying a sub-table into a local at load time. Because `entity.lua` copies
`config.entity` values into `initial_properties` at load time, changing
those after load has no effect; most other values are read at call time.
`lua_ls/config.d.lua` mirrors the structure with types.

### 6.2 Type registry (`asteroid_types.lua`)

A type is a table of node names plus an optional `core`:

```lua
matter_blob = {
    "sbz_asteroids:meteoric_matter", -- [1] outer material
    "sbz_asteroids:meteoric_metal",  -- [2] inner material
    core = "sbz_asteroids:antineutronium", -- optional impact-point node
}
```

All numeric entries are candidates for the random nodes placed around the
impact. `core` overrides `explosion.default_core_node` (neutronium). The
type name doubles as a texture key (section 8).

Built-in types:

| Type              | Materials                          | Core            | Natural spawn        |
|-------------------|------------------------------------|-----------------|----------------------|
| `matter_blob`     | Meteoric Matter, Meteoric Metal    | neutronium      | common               |
| `emitter`         | Meteoric Emittrium, Meteoric Metal | neutronium      | common               |
| `antimatter_blob` | Meteoric Antimatter (x2)           | antineutronium  | common               |
| `strange_blob`    | Strange Blob (x2)                  | neutronium      | rare (1 in 20, outside protected area) |

Selection order is kept in a private list. `register` appends a new name to
it, so every registered type except the rare one joins the natural spawn pool
with equal weight. Re-registering a name replaces its definition and keeps one
list entry.

### 6.3 Entity (`entity.lua`)

`sbz_asteroids:asteroid` is a cube entity with the asteroid texture
(`<type>.png^asteroid.png` on all six faces). Behavior by callback:

- `on_activate(staticdata, dtime)`
  - Removes itself if it was unloaded longer than `spawn.max_unloaded_time`.
  - Re-randomizes rotation every activation.
  - Empty `staticdata`: new asteroid. Picks a type, finds a player within
    `targeting.player_search_radius`, sets velocity of `spawn.initial_speed`
    toward that player plus a random offset of +/-48 per axis. No player in
    range: the entity removes itself.
  - Non-empty `staticdata`: the string is the type name. Velocity is whatever
    the engine restored. A fresh asteroid created with a type string (maker,
    typed command) gets **no velocity from this path**.
  - Sets `immortal` armor, starts a looping engine sound.
- `get_staticdata` returns the type string, so the whole persisted state of
  an asteroid is its type plus the engine-saved position and velocity.
- `on_step`: collision, trail particles, waypoint timeout (section 4).
- `explode(pos?)`: runs the explosion rounded to node coordinates, plays the
  explosion sound, removes the entity.
- `check_node(pos, explosionpos)`: classifies one node. Returns
  true after exploding. Rules, in order:
  1. `ignore` and `air` never collide.
  2. Nodes in group `asteroid_clip` always collide.
  3. Unregistered nodes collide, like unknown nodes in the engine.
  4. Otherwise liquids (and nodes with `liquid_move_physics`) slow the
     asteroid by `(move_resistance or liquid_viscosity) *
     flight.liquid_resistance_factor` and do not collide.
  5. `air_equivalent` nodes, and nodes that are neither `walkable` nor
     `climbable`, never collide.
  6. Nodes in group `asteroid_noclip` never collide.
  7. Everything else collides.
- `decelerate(dvel)`: subtract speed along the current velocity; stops at 0.
- `show_waypoint()`: create a waypoint if missing and reset `time_since`.
  `on_step` removes the waypoint once `time_since >= waypoint.remove_after`,
  so the radar must keep calling `show_waypoint` to keep it alive.

The same definition is registered a second time as
`sbz_meteorites:meteorite` so old saves do not log errors (section 10).

### 6.4 Gravity fields (`attractor.lua`)

Components:

- **Nodes** `gravitational_attractor` (sign +1) and `gravitational_repulsor`
  (sign -1). Both are glasslike, carry the `attraction` group (+512 / -512)
  and call `core.add_entity` in `on_construct`.
- **Entity** `gravitational_attractor_entity`: small spinning cube. Every step
  it verifies that its node is still an attractor/repulsor, then calls
  `attract(pos, dtime, sign, show_particles)`. `no_move` armor stops
  explosion knockback from pushing it away.
- **Field law.** `get_attraction(from, to)` returns the unit vector from
  `from` to `to` scaled by `1 / distance^2`. `attract` multiplies it by the
  object's magnitude, the node's sign and `dtime` and calls `add_velocity`.
  Objects further than `attractor.radius` (200) are ignored.
- **Who is affected** (`get_magnitude`):
  - Asteroids: `attractor.default_magnitude` (256).
  - Players: only if not under the `immune` effect and the wielded item has
    an `attraction` group. Magnitude is `attraction * stack count`, so
    wielding a stack of neutronium pulls hard and antineutronium pushes.
    Being affected also applies the `attracted` player effect for
    `attractor.effect_duration` seconds, which zeroes the player's gravity
    and speed monoids so the pull is not fought by normal movement.
- **Entity recovery.** Three paths recreate a missing entity:
  `on_construct` (placement), `mesecon.register_on_mvps_move` (pistons), and
  the LBM `restore_attractors_repulsors` (`run_at_every_load = true`, drops
  duplicates and re-adds exactly one).

Neutronium and Antineutronium carry `attraction = +/-256` only so they act
as the wieldable "field item". They do not attract anything when placed.

### 6.5 Explosion (`explosion.lua`)

`asteroid_explode(pos, type)` runs four phases:

1. **Break.** `sbz_api.explode(pos, radius, strength, blast_option,
   ".asteroid")`.
2. **Form.** If the position is unprotected: place the core node at `pos`
   when `pos` is air or liquid, then try `replacement_attempts` (16) random
   positions within +/-1 node and put a random material node into each air or
   liquid cell. Liquids are replaceable because asteroids fly through water.
3. **Knockback.** Players within `knockback_radius` get
   `add_velocity((unit_dir + (0, upward_bias, 0)) * strength * (radius -
   distance))`, which fades linearly to zero at the radius.
4. **Particles.** One particle spawner plus a ring of individual burst
   particles, textured `asteroid_trail_<type>.png`.

### 6.6 Radar (`visualiser.lua`)

Registered with `sbz_api.register_machine` as
`sbz_asteroids:asteroid_radar` (mesh model, no pipeworks). Each machine
action:

1. `scan(pos)`: collect everything within `radar.scan_radius` (150) into
   `{ players, asteroids, attractors, repulsors }`.
2. No asteroids: return `radar.idle_power`.
3. Asteroids present: show an antenna particle, play the alarm, call
   `show_waypoint()` on each asteroid (skipped for legacy entities) and draw
   a predicted path, then return `radar.alert_power`.

The prediction `show_trajectory` is a forward Euler simulation. Each step
advances `trail_step_time` (0.2 s), applies every scanned attractor and
repulsor with `field_strength * get_attraction(...)`, and emits a particle to
each scanned player. It stops at the first `walkable` node. `field_strength`
(51.2) equals `trail_step_time * attractor.default_magnitude`, so keep them in
sync when tuning. When `sbz_api.server_optimizations` is set, only
`trail_steps_optimised` (3) steps are simulated instead of `trail_steps`
(500).

The simulation is an approximation: it ignores liquid drag, ignores
`asteroid_clip`/`asteroid_noclip`, and only sees fields inside the scan radius.

### 6.7 Spawning and the command

**Natural spawning** (`spawning.lua`). A globalstep accumulates time; once
`natural_spawn.interval` (120 s) passes it resets and rolls
`natural_spawn.chance` (25%). The accumulated time is kept in mod storage
(`time_since_last_spawn`) and is saved on every roll and at shutdown, so
restarts do not reset the cadence. A successful roll picks one random player
and searches for an air node in a spherical shell
(`min_distance`..`max_distance`, 80..100) above `min_y` (-300) with up to
`attempts` (256) samples. Distances are drawn with a cube-root transform so
density is uniform through the shell volume. The new entity then chooses
its own target (any player within 200 nodes), not necessarily the player
used to place it.

**`/spawn_asteroid`** (`commands.lua`, privilege `spawn_asteroid`). Grammar
`[type] [here|hit|x y z] [n]`, parsed into a `SpawnRequest`
(`type`, `mode`, `pos`, `count`). Modes:

| Mode      | Typed                                                   | Untyped            |
|-----------|---------------------------------------------------------|--------------------|
| default   | 40 up, +/-24 sideways, aimed 6-14 nodes from the player | natural algorithm  |
| `here`    | random point 12-24 nodes away, aimed at the player      | same as typed      |
| `hit`     | like default but aimed directly at the player           | same as typed      |
| `x y z`   | spawn at coordinates, aimed at the caller               | spawn there, entity picks target |

The first asteroid spawns synchronously so failures and position can be
reported. The remaining `n - 1` run as a barrage with `core.after`: 0.2 s
apart, two consecutive failures sleep 5 s, and six sleeps in a row without a
success abandon the barrage and tell the player how many were not spawned.
The command keeps its own local constants (`MAX_COUNT = 1000`, distances,
delays) instead of using `config`.

### 6.8 Asteroid Maker (`asteroid_maker.lua`)

A powered, wallmounted, stateful machine (`asteroid_maker_off` /
`asteroid_maker_on`). It faces away from the wall it is mounted on; the
asteroid forms 4 nodes in front of it.

State per machine (node meta):

| Key        | Content                                                                 |
|------------|-------------------------------------------------------------------------|
| `type`     | Chosen asteroid type, empty while idle                                  |
| `counts`   | Serialized `table<item, {current, max}>`, progress per ingredient       |
| `formspec` | Regenerated from `type` and `counts`                                    |
| `infotext` | Status text                                                             |
| inventory `main` | 32 slots, used for both input and output (pipeworks capable)      |

Workflow:

1. Player picks Matter, Antimatter or Emitter in the formspec. The local
   `recipes` table gives the ingredients and amounts, which initialize
   `counts`.
2. Every action tick: validate state, check `has_space` (a 5-cell cross of
   buildable nodes at distance 2, 3 and 4 in front), check power, create or
   find the Emerging Asteroid entity, resize it to
   `max(min_size, progress * max_size)`, then move up to
   `items_per_second` (30) of each ingredient from the inventory into
   `counts`.
3. When the size reaches `max_size`, the preview is removed, a real asteroid
   is created with the type as staticdata and `counts` reset. The maker then
   sets its velocity to the facing direction times `maker.launch_speed`, since
   the staticdata path assigns none.
4. Power use is `maker.power` (800) while taking items or finishing, and
   `power_holding` (80) while waiting for items.
5. Discard drops all stored items in front of the machine and removes the
   preview. Destroying the machine drops them in place.

The Emerging Asteroid (`sbz_asteroids:emerging_asteroid`) belongs to a maker
by `origin`, is found by position hash, is not saved with the map, can be
punched to remove it, and is recreated on the next tick.

`strange_blob` has no maker recipe, and types added by `register_type` are
not craftable here because `recipes` is local to the file.

### 6.9 Nodes and decay (`nodes.lua`)

- Meteoric Matter, Antimatter, Emittrium and Metal: light-emitting, `cracky`
  3. Drops are built from independent 50% rolls (`rarity = 2`), up to 36 or 32
  items. Metal drops use `sbz_api.crusher_drops` with a count of 16 each.
  Mining Meteoric Matter has a 1 in 100000 chance to grant a Meteoric Rune
  and announce it to all players.
- Neutronium and Antineutronium: `gravity`/`antigravity` = 300 plus the
  `attraction` field-item group. Craftable into each other by surrounding the
  opposite one with 8 compressed core dust.
- **Decay.** An ABM (`decay.interval` 60 s, `decay.chance` 6) stamps
  `placed_at` in node meta on the first visit, and removes the node once
  `os.time() - placed_at >= decay.lifetime` (3 hours). The clock is real time
  and starts when the ABM first visits the node. It keeps counting while the
  area is unloaded, but removal only happens when the ABM next runs there.
  Neutronium never decays.

### 6.10 Waypoints (`waypoints.lua`)

A small registry (`id -> { pos, def }`) with a globalstep that rebuilds each
connected player's waypoint HUD from scratch every step: remove the old HUD
ids, add new ones for every waypoint inside `[def.dist, def.max_dist]`. HUD
ids per player are kept in memory and cleared on leave. Waypoints are global
and non-persistent: the owner (the asteroid entity) removes them in
`on_deactivate`. The file is adapted from the sub_nav mod of Subnodeica,
reworked to reduce lag.

## 7. State and persistence

| State                         | Where                          | Lifetime                         |
|-------------------------------|--------------------------------|----------------------------------|
| Asteroid type                 | entity staticdata (string)     | Saved with the object            |
| Asteroid position, velocity   | engine                         | Saved with the object            |
| Waypoint id, sound, timers    | entity fields                  | Runtime only                     |
| Natural spawn timer           | mod storage                    | Persistent                       |
| Maker type and progress       | node meta                      | Persistent                       |
| Maker preview entity          | entity, `static_save = false`  | Recreated every action           |
| Gravity field entity          | entity                         | Recreated by LBM and constructors|
| Waypoint registry, HUD ids    | Lua tables                     | Runtime only                     |
| Decay timestamp               | node meta `placed_at`          | Persistent                       |

## 8. Assets and naming conventions

Texture names are derived from the type name, so a new type needs matching
textures:

| Texture                         | Used by                                         |
|---------------------------------|-------------------------------------------------|
| `<type>.png`                    | Entity faces: `<type>.png^asteroid.png`         |
| `asteroid_trail_<type>.png`     | Flight trail and explosion particles (4x4 animated sheet) |

The mod supplies `asteroid_trail_matter_blob`, `_antimatter_blob`,
`_strange_blob` and `asteroid_trail_emitter`. The `<type>.png` base textures
(`matter_blob.png`, `emitter.png`, ...) come from other mods, for example
`sbz_resources`.

Sounds are `alarm`, `rocket-loop-99748` and `distant-explosion-47562`. See
`COPYRIGHT.md` for licenses. Translations use the `sbz_asteroids` textdomain
(`locale/sbz_asteroids.pot`).

## 9. Performance notes

- Per-asteroid work per step: up to 27 `core.get_node` calls, one raycast and
  one single-particle spawner. The trail spawner is the heaviest part.
- Player collision is one object-radius query per player per step.
- Every attractor entity runs `get_objects_inside_radius` with a 200 node
  radius every step. Many fields near each other multiply this.
- The waypoint HUD is rebuilt every step for every player even when nothing
  changed.
- The radar can simulate 500 steps per asteroid per tick, each looping over
  all scanned fields. `sbz_api.server_optimizations` cuts this to 3.

## 10. Backward compatibility

The mod was renamed from `sbz_meteorites`; the compatibility layer is:

- `core.register_alias` calls at the top of `init.lua`.
- The entity is registered under `:sbz_meteorites:meteorite` as well.
- `sbz_meteorites:gravitational_attractor_entity` and
  `sbz_meteorites:emerging_meteorite` are registered as stubs that replace or
  remove themselves on activation.
- `sbz_asteroids.get_asteroid` also accepts entities named
  `sbz_meteorites:meteorite` or tagged `typename == "asteroid"`.
- Deprecated `sbz_api` functions that forward to the new `sbz_asteroids`
  functions (list in [API.md](API.md#deprecated-aliases)).
- The radar skips `show_waypoint` for legacy entities that lack it.

## 11. Extending the mod

**Add an asteroid type.**

```lua
sbz_asteroids.register_type("my_type", {
    "mymod:rock_a",
    "mymod:rock_b",
    core = "mymod:heavy_core", -- optional
})
```

Then provide `my_type.png` and `asteroid_trail_my_type.png` textures. The type
joins the natural spawn pool and works with `/spawn_asteroid my_type`.
Making it craftable in the maker requires adding a recipe to the local
`recipes` and `type_buttons` tables in `asteroid_maker.lua`.

**Make a node block or ignore asteroids.** Put the node in group
`asteroid_clip` (always collides) or `asteroid_noclip` (never collides).

**Make an item act as a gravity field item.** Give it an `attraction` group.
Positive values are pulled toward attractors, negative values are pushed.

**Interact with asteroids from another mod.** Use
`sbz_asteroids.get_asteroid(obj)` to test an object, and call its methods
(`explode`, `show_waypoint`, `decelerate`). Use `sbz_asteroids.attract` or
`get_attraction` to build new field sources.

## 12. Known issues and gotchas

Open items, numbered as originally observed. Fixed items are listed at the end.

4. **Translation template is stale.** `locale/sbz_asteroids.pot` still
   references `init.lua` line numbers, a `SBZ_METEORITES` header and old
   command strings. Strings such as "Idle", "Working" and the command
   messages are missing, and the maker formspec labels (Matter, Antimatter,
   Emitter, Discard) are plain literals.

Fixed:

1. Legacy node aliases now point at the real `asteroid_*` names. The alias
   calls for the entity, the emerging preview and the LBM were removed because
   `core.register_alias` only works for items and nodes. Old
   `sbz_meteorites:gravitational_attractor_entity` objects are not aliased;
   the attractor LBM recreates the entities from their nodes.
2. `check_node` no longer errors on unregistered nodes (they collide).
3. `lua_ls/attractor.d.lua` now lists `show_particles` on `attract`.
5. The radar's `info_extra` now reads `config.radar` for its power numbers.
6. `areas` was dropped from `depends` and `sbz_runes` added as an
   `optional_depends`.
7. Registering a type name twice no longer doubles its spawn weight.
8. Malformed coordinates in `/spawn_asteroid` now report "Expected three
   coordinates".
9. Maker asteroids now launch along the maker's facing at
   `maker.launch_speed` (default 1.5) instead of sitting still. Set it to 0
   for the old stationary behavior.
10. `check_node` no longer takes the unused `decelmul` argument. Its
    signature is now `check_node(pos, explosionpos)`.
