# sbz_asteroids: API Reference

Reference for everything other mods, admins and players can touch. For how
the pieces fit together see [ARCHITECTURE.md](ARCHITECTURE.md). Type
annotations for LuaLS live in `lua_ls/*.d.lua`.

Contents:

1. [Global tables](#global-tables)
2. [Asteroid types](#asteroid-types)
3. [Spawning](#spawning)
4. [Explosion](#explosion)
5. [Gravity fields](#gravity-fields)
6. [Identifying asteroids](#identifying-asteroids)
7. [Asteroid entity](#asteroid-entity)
8. [Waypoints](#waypoints)
9. [Registered content](#registered-content)
10. [Groups](#groups)
11. [Chat command and privilege](#chat-command-and-privilege)
12. [Configuration](#configuration)
13. [Deprecated aliases](#deprecated-aliases)

## Global tables

| Table              | Purpose                                                      |
|--------------------|--------------------------------------------------------------|
| `sbz_asteroids`    | Public API of this mod                                       |
| `sbz_asteroids.config` | All tunables (section 12)                                |
| `sbz_api`          | Shared SBZ table. This mod adds the waypoint functions and keeps deprecated aliases there |

The API is available once `sbz_asteroids` has loaded. Add it to `depends` in
your `mod.conf`.

## Asteroid types

### Type definition

```lua
---@class sbz_asteroids.TypeDef
---@field [integer] string  -- node names
---@field core? string      -- node placed at the impact point
```

- `[1]` is the outer material and is required. `[2]` is the inner material.
  Every numeric entry is a candidate for the random nodes placed around an
  impact (the explosion picks uniformly, so repeating a name raises its
  weight).
- `core` defaults to `config.explosion.default_core_node`
  (`sbz_asteroids:neutronium`).

Texture requirements per type name `T`: `T.png` and
`asteroid_trail_T.png`.

### `sbz_asteroids.register_type(name, definition)`

Alias of `sbz_asteroids.asteroid_types.register`. Registers a type and adds it
to the natural spawn pool (unless it is the configured rare type).
Raises an assertion error if `name` is missing, `definition` is not a table
or `definition[1]` is missing. Registering the same name twice replaces the
definition and keeps a single entry in the random selection list.

```lua
sbz_asteroids.register_type("ice", {
    "mymod:ice_rock",
    "mymod:ice_rock",
    "mymod:frozen_core",
    core = "mymod:cold_core",
})
```

### `sbz_asteroids.asteroid_types`

| Function                  | Returns                | Description                                  |
|---------------------------|------------------------|----------------------------------------------|
| `get(name)`               | `TypeDef?`             | Definition or nil                            |
| `exists(name)`            | `boolean`              | Whether the type is registered               |
| `register(name, def)`     | -                      | See `register_type`                          |
| `random(pos)`             | `string` type name     | Random type for a spawn at `pos`             |

`random(pos)` returns the rare type (`config.spawn.rare_type`, default
`strange_blob`) with chance `1 / rare_chance_denominator` when `pos` is
outside the protected cube
(`config.spawn.protected_area_min` .. `protected_area_max`). Otherwise it
returns a uniformly chosen non-rare type.

### Built-in types

| Name              | Outer / inner                                   | Core                             |
|-------------------|-------------------------------------------------|----------------------------------|
| `matter_blob`     | `meteoric_matter` / `meteoric_metal`            | default (neutronium)             |
| `emitter`         | `meteoric_emittrium` / `meteoric_metal`         | default (neutronium)             |
| `antimatter_blob` | `meteoric_antimatter` (twice)                   | `sbz_asteroids:antineutronium`   |
| `strange_blob`    | `sbz_resources:strange_blob` (twice)            | default (neutronium)             |

## Spawning

### `sbz_asteroids.spawn(pos?) -> ObjectRef?`

Spawn one `sbz_asteroids:asteroid`.

- `pos` unset: pick a random connected player and search for a spawn point
  (below).
- `pos` set: spawn exactly there.

Returns the object, or nil if there is no player or no spawn point was found.
The new entity picks its own type with `asteroid_types.random` and aims at a
player within `config.targeting.player_search_radius`. If no player is that
close, it removes itself right away, so the returned object can become invalid
immediately.

### `sbz_asteroids.find_spawn_pos(center, min_distance, max_distance) -> vector?`

Find an `air` node in the spherical shell between the two distances around
`center`, uniformly distributed through the shell volume. Tries up to
`config.natural_spawn.attempts` samples and rejects positions at or below
`config.natural_spawn.min_y`. Returns nil when all samples failed.

### Spawning a specific type

Pass the type as staticdata. The entity keeps the type and does not assign any
velocity, so set one yourself:

```lua
local obj = core.add_entity(pos, "sbz_asteroids:asteroid", "matter_blob")
if obj then
    obj:set_velocity(vector.normalize(target - pos) * sbz_asteroids.config.spawn.initial_speed)
end
```

Passing an unregistered type name is not validated and will break the first
explosion, so check with `asteroid_types.exists` first.

## Explosion

### `sbz_asteroids.explode(pos, asteroid_type)`

Run the impact effects without a live asteroid. `pos` should be a rounded
vector; the entity method rounds it for you.

1. Destroys nodes via `sbz_api.explode(pos, radius, strength, blast_option,
   ".asteroid")`.
2. Unless `core.is_protected(pos, ".asteroid")`: places the core node at `pos`
   (if air or liquid) and up to `explosion.replacement_attempts` random type
   nodes within +/-1 node.
3. Knocks back players within `explosion.knockback_radius`.
4. Spawns particles; counts are divided by
   `explosion.protected_effect_divisor` in protected areas.

It does not play the explosion sound and does not remove an entity. Use
`asteroid:explode()` for the full behavior.

## Gravity fields

### `sbz_asteroids.get_attraction(from, to) -> vector`

Inverse-square pull: `normalize(to - from) / |to - from|^2`. Returns the zero
vector when both points coincide. Unit magnitude, so scale it yourself.

### `sbz_asteroids.attract(pos, dtime, sign, show_particles?)`

Apply a field centered on `pos` for one step. For every object within
`config.attractor.radius`:

```
velocity += sign * dtime * get_attraction(obj_pos, pos) * magnitude
```

Magnitude rules:

| Object                          | Magnitude                                              |
|---------------------------------|--------------------------------------------------------|
| Asteroid                        | `config.attractor.default_magnitude`                   |
| Player with the `immune` effect | Unaffected                                             |
| Player wielding item with group `attraction` | `attraction * stack count`; also applies the `attracted` effect |
| Anything else                   | Unaffected                                             |

`sign` is `1` to attract and `-1` to repel. Item and node signs multiply.
`show_particles` draws a particle line from the field to each affected
object. The function is meant to be called every step; for a persistent
source, use the node/entity pair below instead.

### The `attracted` player effect

Registered with `playereffects` as `attracted` (display name "Attracted").
Applying it sets the player's `gravity` and `speed` monoid factors to `0`
under the id `sbz_asteroid:attracted` and unlocks the secret achievement
`qid_secret_attracted`. Removing the effect deletes both changes.

### Making a custom field source

Place `sbz_asteroids:gravitational_attractor` or `..._repulsor` for the
standard behavior. For a custom source call `attract` from your own
`on_step`.

## Identifying asteroids

### `sbz_asteroids.get_asteroid(obj) -> sbz.Asteroid?`

Returns the Lua entity if `obj` is an asteroid, otherwise nil. Recognized:

- `sbz_asteroids:asteroid`
- `sbz_meteorites:meteorite` (renamed legacy entity)
- any entity whose `typename` field is `"asteroid"` (older legacy entities)

Legacy entities may lack newer methods such as `show_waypoint`, so check
before calling. Do not compare `entity.name` yourself.

## Asteroid entity

Entity name: `sbz_asteroids:asteroid` (also registered as
`sbz_meteorites:meteorite`). Not physical, immortal, not collidable by the
engine, 2x2 cube with glow 14.

### Fields

| Field        | Type       | Description                                            |
|--------------|------------|--------------------------------------------------------|
| `type`       | `string`   | Asteroid type; also the texture prefix                 |
| `sound`      | `SoundID?` | Looping engine sound handle                            |
| `waypoint`   | `integer?` | Waypoint id while shown                                |
| `time_since` | `number`   | Seconds since `show_waypoint` was last called          |

Persisted state is the `type` string only (`get_staticdata`).

### Methods

| Method                                    | Description                                                         |
|-------------------------------------------|---------------------------------------------------------------------|
| `explode(pos?)`                           | Explode at `pos` (default: current position, rounded), play the explosion sound, remove the entity |
| `decelerate(dvel)`                        | Reduce speed by `dvel` along the current velocity; stops fully if speed <= `dvel` |
| `check_node(pos, explosionpos?)`          | Test one node, slow in liquids, explode on a solid. Returns true if it exploded. Internal, called from `on_step` |
| `show_waypoint()`                         | Show a HUD waypoint for `config.waypoint.remove_after` seconds, call again to keep it alive |

Collision classification of a node (first match wins):

1. `ignore`, `air`: pass.
2. Group `asteroid_clip` > 0: collide.
3. Liquid or `liquid_move_physics`: slow down, pass.
4. `air_equivalent`: pass.
5. Neither `walkable` nor `climbable`: pass.
6. Group `asteroid_noclip` > 0: pass.
7. Otherwise: collide.

### Lifecycle callbacks

| Callback          | Behavior                                                             |
|-------------------|----------------------------------------------------------------------|
| `on_activate`     | See [ARCHITECTURE.md](ARCHITECTURE.md#63-entity-entitylua)           |
| `on_deactivate`   | Fades the sound, removes the waypoint                                |
| `on_step`         | Collision checks, trail particles, waypoint expiry                   |
| `get_staticdata`  | Returns `self.type`                                                  |

## Waypoints

Global HUD markers shown to every connected player. Defined in
`waypoints.lua`, exposed on `sbz_api`.

```lua
---@class sbz.WaypointDef
---@field name? string      -- HUD label
---@field dist? number      -- minimum distance for display (default 0)
---@field max_dist? number  -- maximum distance (default 1000)
---@field precision? number -- default 1
---@field image? string     -- texture of an extra image waypoint
```

| Function                              | Returns   | Description                                  |
|---------------------------------------|-----------|----------------------------------------------|
| `sbz_api.set_waypoint(pos, def)`      | `integer` | Create a waypoint, return its id             |
| `sbz_api.move_waypoint(id, pos)`      | `boolean` | Update position. False if `id` is nil or unknown |
| `sbz_api.remove_waypoint(id)`         | -         | Remove it. Nil id is ignored                 |
| `sbz_api.waypoint_update(player)`     | -         | Rebuild one player's HUD (also on join)      |
| `sbz_api.waypoint_update_all()`       | -         | Rebuild every player's HUD (runs each globalstep) |

Waypoints are not persisted and are never removed automatically. The creator
must call `remove_waypoint`. A waypoint is shown only when the player's
distance lies in `[def.dist, def.max_dist]`, so `dist` hides it when the
player is close. The HUD is drawn with a fixed color, offset and z-index.

## Registered content

### Nodes

| Name                                   | Notes                                                        |
|----------------------------------------|--------------------------------------------------------------|
| `sbz_asteroids:meteoric_matter`        | Drops matter dust; 1 in 100000 mining chance for a Meteoric Rune. Group `matter`, decays |
| `sbz_asteroids:meteoric_antimatter`    | Drops antimatter dust. Group `antimatter`, decays            |
| `sbz_asteroids:meteoric_emittrium`     | Drops raw emittrium. Group `matter`, decays                  |
| `sbz_asteroids:meteoric_metal`         | Drops 16 of each `sbz_api.crusher_drops` entry (50% each). Decays |
| `sbz_asteroids:neutronium`             | Does not decay. Attraction field item (+256)                 |
| `sbz_asteroids:antineutronium`         | Does not decay. Attraction field item (-256)                 |
| `sbz_asteroids:gravitational_attractor`| Field source, attraction +512, spawns an entity              |
| `sbz_asteroids:gravitational_repulsor` | Field source, attraction -512, spawns an entity              |
| `sbz_asteroids:asteroid_radar`         | Machine, see below                                           |
| `sbz_asteroids:asteroid_maker`         | Machine, registered as `_off` and `_on` variants             |

Decaying nodes get `placed_at` in node meta and disappear after
`config.decay.lifetime` seconds (3 hours).

### Entities

| Name                                           | Purpose                                      |
|------------------------------------------------|----------------------------------------------|
| `sbz_asteroids:asteroid`                       | The asteroid                                 |
| `sbz_meteorites:meteorite`                     | Legacy name, same definition                 |
| `sbz_asteroids:gravitational_attractor_entity` | Per-node field driver. `type` is `1` or `-1` |
| `sbz_asteroids:emerging_asteroid`              | Maker preview. Fields `type`, `origin`. Not saved |
| `sbz_meteorites:gravitational_attractor_entity`| Legacy name. Replaced by the current entity on activation |
| `sbz_meteorites:emerging_meteorite`            | Legacy name. Removed on activation |

### Machines

**Asteroid Radar** (`sbz_asteroids:asteroid_radar`)

- Scans `config.radar.scan_radius` for asteroids and field entities.
- Consumption: `idle_power` (10) when nothing is found, `alert_power` (40)
  when asteroids are present.
- On alert: alarm sound, antenna particle, waypoint for each asteroid,
  predicted path particles for every player in range.

**Asteroid Maker** (`sbz_asteroids:asteroid_maker`)

- Wallmounted. Needs free space 2 to 4 nodes in front of the face.
- Inventory `main` (32 slots) is both input and output for pipeworks.
- Node meta: `type`, `counts`, `formspec`, `infotext`.
- Recipes (ingredients are consumed up to `maker.items_per_second` per tick):

| Type              | Required items                                                          |
|-------------------|-------------------------------------------------------------------------|
| `matter_blob`     | 50 `sbz_chem:iron_ingot`, 50 `sbz_chem:nickel_ingot`, 800 `sbz_resources:matter_blob` |
| `emitter`         | 200 `sbz_resources:raw_emittrium`, 200 `sbz_resources:matter_blob`      |
| `antimatter_blob` | 1000 `sbz_resources:antimatter_blob`                                    |

- Power: `maker.power` (800) while active, `maker.power_holding` (80) while
  waiting for items.
- The finished asteroids can launch along the maker's facing at
  `maker.launch_speed` (default disabled though: 0). Set it to 1.5 to match the speed of a natural spawn.
- Related data types:

```lua
---@alias sbz_asteroids.Counts table<string, { current: integer, max: integer }>
---@class sbz_asteroids.MakerRecipe
---@field type string
---@field requires string[]   -- item strings with count
```

### Crafts

| Output                | Pattern (rows)                                          |
|-----------------------|---------------------------------------------------------|
| Neutronium            | `CC CC CC / CC AN CC / CC CC CC` (CC compressed core dust, AN antineutronium) |
| Antineutronium        | Same, with neutronium in the middle                     |
| Gravitational Attractor | `MB _ MB / _ Ne _ / MB _ MB` (matter blobs, neutronium) |
| Gravitational Repulsor  | `AB _ AB / _ AN _ / AB _ AB` (antimatter blobs, antineutronium) |
| Asteroid Radar        | `_ TA _ / _ TA _ / RM PC RM` (titanium alloy ingot, reinforced matter, prediction circuit) |
| Asteroid Maker        | `RA EC RA / Ne Ne Ne / Au St Au` (robotic arm, emittrium circuit, neutronium, autocrafter, storinator) |

### Machine callbacks

Machines use `sbz_api.register_machine` /
`register_stateful_machine` conventions: the radar's `action(pos)` returns
the power demand; the maker's `action(pos, node, meta, supply, demand)`
returns its demand and may write to `meta`.

### LBM and mesecons

- LBM `sbz_asteroids:restore_attractors_repulsors` runs at every load and
  re-creates missing field entities.
- Attractors and repulsors are re-created after being moved by mesecon
  pistons. The Maker is registered as a mesecon `mvps` stopper and cannot be
  moved.

## Groups

| Group             | Where                  | Meaning                                              |
|-------------------|------------------------|------------------------------------------------------|
| `asteroid_clip`   | Any node               | Asteroids always explode on it                       |
| `asteroid_noclip` | Any node               | Asteroids fly through it, even if walkable           |
| `attraction`      | Item / node            | Gravity-field strength for players wielding it. Positive: pulled toward attractors. Negative: pushed |
| `gravity`, `antigravity`, `matter`, `antimatter`, `charged` | Nodes | Shared SBZ tags set on this mod's nodes |
| `cracky`          | Meteoric nodes         | Mining level 3                                       |

## Chat command and privilege

Privilege `spawn_asteroid`: "Can spawn asteroids". Not given to singleplayer
by default.

```
/spawn_asteroid [type] [here|hit|x y z] [n]
/spawn_asteroid help
```

| Part      | Meaning                                                              |
|-----------|----------------------------------------------------------------------|
| `type`    | A registered type name. Omit for the regular algorithm               |
| `here`    | Incoming asteroid that lands near you (spawns 12-24 nodes away)      |
| `hit`     | Incoming asteroid aimed straight at you                              |
| `x y z`   | Spawn at those coordinates                                           |
| `n`       | Count, 1 to 1000, fired as a barrage (0.2 s apart)                   |

Examples:

```
/spawn_asteroid                 one regular asteroid
/spawn_asteroid 5               five regular asteroids
/spawn_asteroid antimatter_blob hit 3
/spawn_asteroid emitter 0 100 0
/spawn_asteroid here 10
```

Rules:

- A first token that is a number is a count, not a type. `here`, `hit` and
  `help` are reserved words.
- `here`, `hit` and typed asteroids without coordinates need a player
  position. From the console, give coordinates.
- With a barrage the first asteroid is spawned immediately and the rest are
  queued. If placement keeps failing the barrage pauses and eventually stops,
  reporting how many were left.
- Errors: unknown type, non-positive or non-finite count, extra arguments,
  count above 1000.

## Configuration

All values live in `sbz_asteroids.config` (`config.lua`). Edit `config.lua`
to change defaults. Another mod can modify the table at load time, but values
that this mod copies into locals or entity definitions while loading (marked
"load") will not react to later changes.

| Section           | Key                          | Default                        | Meaning |
|-------------------|------------------------------|--------------------------------|---------|
| `targeting`       | `player_search_radius`       | 200                            | Range to find a target player for a new asteroid |
| `spawn`           | `max_unloaded_time`          | 600                            | Seconds unloaded before the entity is removed |
|                   | `protected_area_min/max`     | (-100,-100,-100)..(100,100,100)| No rare type inside |
|                   | `rare_type`                  | `strange_blob`                 | Rare type name |
|                   | `rare_chance_denominator`    | 20                             | Rare chance is 1 in this |
|                   | `target_offset_min/max`      | -48 / 48                       | Random aim offset per axis |
|                   | `initial_speed`              | 1.5                            | Nodes per second |
|                   | `rotation_scale`             | (2,1,2)                        | Multiplied by pi for random rotation |
| `entity` (load)   | `visual_size`, `selectionbox`, `automatic_rotate`, `glow`, `physical` | 2x2, +/-1, 0.2, 14, false | Entity look |
| `explosion`       | `radius`, `strength`, `blast_option` | 8, 0.9, false          | Passed to `sbz_api.explode` |
|                   | `default_core_node`          | `sbz_asteroids:neutronium`     | Core when type has none |
|                   | `replacement_attempts`       | 16                             | Random rock nodes tried |
|                   | `knockback_radius/strength/upward_bias` | 16 / 0.5 / 0.5      | Player knockback |
|                   | `protected_effect_divisor`   | 5                              | Particle reduction in protected areas |
|                   | `particle_spawner`, `burst_particles` | see file              | Particle shape and counts |
| `flight`          | `liquid_resistance_factor`   | 0.0625                         | Multiplier on node viscosity |
|                   | `node_check_radius`          | 1                              | Cube half-size of node test |
|                   | `trail`                      | see file                       | Trail particle settings |
| `waypoint`        | `remove_after`               | 2                              | Seconds a waypoint lasts without refresh |
|                   | `distance`                   | 10                             | Minimum distance to show |
|                   | `image`                      | `visualiser_trail.png^[verticalframe:3:0` | Waypoint icon |
| `player_collision`| `radius`                     | 1                              | Explode when a player is this close |
| `sounds`          | `flight`, `explosion`        | see file                       | Name, gain, fade, hear distance |
| `natural_spawn`   | `interval`                   | 120                            | Seconds between rolls |
|                   | `chance`                     | 0.25                           | Roll success chance |
|                   | `min_y`                      | -300                           | No spawns at or below |
|                   | `min_distance/max_distance`  | 80 / 100                       | Shell around the chosen player |
|                   | `attempts`, `sample_range`   | 256 / 100                      | Placement attempts, sample cube half-extent. `sample_range` is currently unused |
| `attractor`       | `radius`                     | 200                            | Field range |
|                   | `default_magnitude`          | 256                            | Pull on asteroids |
|                   | `effect_duration`            | 2                              | Seconds of `attracted` effect |
|                   | `particle_interval`          | 1                              | Seconds between particle bursts |
| `radar`           | `scan_radius`                | 150                            | Detection range |
|                   | `idle_power`, `alert_power`  | 10 / 40                        | Power use (Cj) |
|                   | `trail_steps`, `trail_steps_optimised` | 500 / 3              | Prediction length |
|                   | `trail_step_time`            | 0.2                            | Simulation step in seconds |
|                   | `field_strength`             | 51.2                           | Should equal `trail_step_time * attractor.default_magnitude` |
|                   | `alarm`                      | `alarm`, 0.7, 64               | Name, gain, hear distance |
| `maker`           | `power`, `power_holding`     | 800 / 80                       | Power use |
|                   | `items_per_second`           | 30                             | Max items moved per ingredient per tick |
|                   | `min_size`, `max_size`       | 0.3 / 2                        | Preview scale range |
|                   | `launch_speed`               | 1.5                            | Speed of a finished asteroid along the maker's facing |
| `decay`           | `lifetime`                   | 10800                          | Seconds until meteoric nodes vanish |
|                   | `interval`, `chance`         | 60 / 6                         | ABM settings |

## Deprecated aliases

Kept for backward compatibility. New code should use the `sbz_asteroids`
names.

| Deprecated                      | Replacement                              |
|---------------------------------|------------------------------------------|
| `sbz_api.register_asteroid_type`| `sbz_asteroids.register_type`            |
| `sbz_api.asteroid_explode`      | `sbz_asteroids.explode`                  |
| `sbz_api.get_attraction`        | `sbz_asteroids.get_attraction`           |
| `sbz_api.attract_asteroids`     | `sbz_asteroids.attract`                  |

Renamed content from the `sbz_meteorites` era: entity
`sbz_meteorites:meteorite` and the aliases listed at the top of `init.lua`.
Only nodes and items can be aliased. The legacy entity is kept by registering
it under its old name (see `entity.lua`).
