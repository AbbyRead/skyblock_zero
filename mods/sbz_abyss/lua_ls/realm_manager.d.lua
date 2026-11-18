---@meta _

---A pending realm timer, persisted in mod storage.
---@class sbz_abyss.Timer
---@field name string
---@field length number Game time (seconds) at which it fires.
---@field args table Packed arguments; `_n` holds the count.

---Persisted timers by id. Also stores the last allocated id under the `id` key.
---@class sbz_abyss.ActiveTimers
---@field id? integer
---@field [integer] sbz_abyss.Timer

---@alias sbz_realms.Vec3 { x: number, y: number, z: number }

---Shared realm timer callback. Extra arguments are those given to `start_timer`.
---@alias sbz_realms.TimerCallback fun(id: integer, name: string, length: number, ...: any)

---Container id and realm type a player is currently in; empty when outside every realm.
---@class sbz_realms.PlayerState
---@field id integer?
---@field realm_type string?

---Random amounts that sum into a count. Array entries each add `math.random(min, max)`.
---@class sbz_realms.LootAmount
---@field shift number? Added to the sum.
---@field scale number? Multiplier applied after `shift`.
---@field floor number? Lower bound after scaling.
---@field ceil number? Upper bound after scaling.
---@field [integer] { min: integer, max: integer }

---@class sbz_realms.LootEntry
---@field name string Item name.
---@field how_many sbz_realms.LootAmount Number of stacks to add (the loop runs this many times plus one).
---@field how_much sbz_realms.LootAmount Items per stack, multiplied by the container's scale.

---@alias sbz_realms.MonoidName
---| "gravity"
---| "speed"
---| "fly"
---| "jump"
---| "saturation"
---| "light"
---| "acceleration_air"
---| "noclip"
---| "collisionbox"
---| "visual_size"
---| "sneak_glitch"
---| "no_teleport"

---Runs when a player enters, leaves or stays in a realm.
---@alias sbz_realms.RealmCallback fun(player: PlayerRef, id: integer, realm: sbz_realms.Realm)

---Runs when a realm resets. No player is involved; `player` is always the empty string.
---@alias sbz_realms.ResetCallback fun(player: "", id: integer, realm: sbz_realms.Realm)

---One step of realm generation, called with the room corners (inclusive).
---@alias sbz_realms.GeneratorCallback fun(pos: vector, maxpos: vector, id: integer, realm: sbz_realms.Realm)

---Combined generator stored on `Realm.generate_area` and passed to `sbz_area_containers.new_room`.
---@alias sbz_realms.GenerateAreaCallback fun(pos: vector, maxpos: vector, id: integer, data: sbz_realms.RealmGenerationData)

---Name of a dispatcher stored on a realm; it runs the callback list named by `MuxList`.
---@alias sbz_realms.MuxFunction
---| "on_player_enter_container"
---| "on_player_exit_container"
---| "on_player_in_container"
---| "on_reset_realm"

---Name of a callback list on a realm.
---@alias sbz_realms.MuxList "on_enter"|"on_exit"|"on_in"|"on_reset"

---Widget type of a configuration entry; `button` stores `true` when pressed.
---@alias sbz_realms.ConfType "string"|"number"|"boolean"|"dropdown"|"button"

---Configuration values of one node by entry id. Types follow the entry's `ConfType`.
---@alias sbz_realms.Conf table<string, any>

---Validation or action callback of a configuration entry.
---Return a value to replace the stored one, or nil to keep the submitted value.
---@alias sbz_realms.ConfCheck fun(key: string, value: any, pos: vector): any

---@class sbz_realms.RealmTimer
---@field length number Time until the realm resets, in seconds

---@class sbz_realms.PrefabLoad
---@field type "random"|"single"
---@field name string? Name of the prefab to load when type is "single"

---@class sbz_realms.PrefabDefinition
---@field name string Name used as the prefab_stack key
---@field file string?
---@field base64 string?
---@field raw sbz_realms.Prefab?

---@class sbz_realms.HudEntry
---@field name string
---@field def HUDDef Passed to `player:hud_add()`

---@class sbz_realms.ConfDefinition
---@field type sbz_realms.ConfType
---@field id string Key in the `Conf` table; also used in the formspec field name.
---@field name string Label, translated with the abyss translator.
---@field default any Used when nothing is stored yet.
---@field table string[]? Choices of a `dropdown` entry.
---@field check sbz_realms.ConfCheck? Called on save with the new value.

---@class sbz_realms.RealmGenerationData
---@field realm_type string
---@field room_size vector
---@field room_spawn_pos vector
---@field generate_area sbz_realms.GenerateAreaCallback?

---Node used for the realm walls or floor.
---@class sbz_realms.WallSpec
---@field name string Node name.
---@field param2 integer? Defaults to 240.

---A registered realm. Built by `sbz_realms.register_realm`, never by hand.
---@class sbz_realms.Realm
---@field realm_type string
-- Room configuration
---@field room_size vector Required. Dimensions of the realm room
---@field room_spawn_pos vector Required. Player spawn position within the room
---@field entry_point string Required. Node name searched for to place the player.
-- General settings
---@field pool string? Realm pool identifier
---@field bulk any? Realm-specific bulk setting
---@field no_protect boolean? Prevents players from protecting areas in this realm
---@field no_teleport_items boolean? Disables teleport items while inside
---@field no_fly boolean? Disables flying while inside
---@field skybox PlayerSkyParameters.set? Applied on enter
---@field timer sbz_realms.RealmTimer? Automatic realm reset timer
-- Generation settings
---@field set_wall sbz_realms.WallSpec? Room walls
---@field set_floor sbz_realms.WallSpec? Room floor
---@field prefab_load sbz_realms.PrefabLoad?
---@field prefab_stack table<string, sbz_realms.Prefab>? Loaded prefabs indexed by name
---@field generator sbz_realms.GeneratorCallback[]
---@field generate_area sbz_realms.GenerateAreaCallback? Runs every generator; nil when there are none.
-- HUD and configuration
---@field hud sbz_realms.HudEntry[]
---@field conf_def sbz_realms.ConfDefinition[]
-- Player effects (values handed to the matching `player_monoids` monoid on enter)
---@field gravity any?
---@field speed any?
---@field fly any?
---@field jump any?
---@field saturation any?
---@field light any?
---@field acceleration_air any?
---@field noclip any?
---@field collisionbox any?
---@field visual_size any?
---@field sneak_glitch any?
---@field no_teleport any?
---@field monoids sbz_realms.MonoidName[]?
---@field monoid_multi table<string, number>? Multipliers applied to numeric monoid values
-- Multiplexer callbacks
---@field on_enter sbz_realms.RealmCallback[]
---@field on_exit sbz_realms.RealmCallback[]
---@field on_in sbz_realms.RealmCallback[]
---@field on_reset sbz_realms.ResetCallback[]
-- Internal multiplexer data
---@field _mux_data table<sbz_realms.MuxFunction, sbz_realms.MuxList>? Dispatcher name to callback-list name
---@field _hud table<string, table<string, HUDID>>? HUD IDs indexed by player name and HUD name
-- Internal dispatchers created by _make_mux(); `mux_name` is the callback list to run.
---@field on_player_enter_container fun(mux_name: sbz_realms.MuxList, player: PlayerRef, id: integer, realm: sbz_realms.Realm)
---@field on_player_exit_container fun(mux_name: sbz_realms.MuxList, player: PlayerRef, id: integer, realm: sbz_realms.Realm)
---@field on_player_in_container fun(mux_name: sbz_realms.MuxList, player: PlayerRef, id: integer, realm: sbz_realms.Realm)
---@field on_reset_realm fun(mux_name: sbz_realms.MuxList, player: "", id: integer, realm: sbz_realms.Realm)

---Table passed to `sbz_realms.register_realm`.
---Player-effect keys (`gravity`, `speed`, `light`, ...) are listed in `sbz_realms.MonoidName`.
---@class sbz_realms.RealmDefinition
---@field room_size vector Required.
---@field room_spawn_pos vector Required.
---@field entry_point string Required. Node name the player is placed on top of.
---@field pool string?
---@field bulk any?
---@field no_protect boolean?
---@field no_teleport_items boolean?
---@field no_fly boolean?
---@field timer sbz_realms.RealmTimer?
---@field prefab_load sbz_realms.PrefabLoad?
---@field prefabs sbz_realms.PrefabDefinition[]?
---@field hud sbz_realms.HudEntry[]?
---@field conf sbz_realms.ConfDefinition[]? Extra entries appended after the built-in ones.
---@field set_wall (string|sbz_realms.WallSpec)? Node name or spec for the walls.
---@field set_floor (string|sbz_realms.WallSpec)? Defaults to `set_wall`.
---@field generate_area sbz_realms.GeneratorCallback? Runs after the wall, prefab and other generators.
---@field protect boolean? Create an `areas` protection over the room.
---@field protect_open boolean? Mark that area open.
---@field skybox PlayerSkyParameters.set?
---@field loot_table sbz_realms.LootEntry[]? Stored in `sbz_realms.loot_tables` under the realm type.
---@field gravity any?
---@field speed any?
---@field fly any?
---@field jump any?
---@field saturation any?
---@field light any?
---@field acceleration_air any?
---@field noclip any?
---@field collisionbox any?
---@field visual_size any?
---@field sneak_glitch any?
---@field no_teleport any?
---@field on_player_enter_container sbz_realms.RealmCallback?
---@field on_player_exit_container sbz_realms.RealmCallback?
---@field on_player_in_container sbz_realms.RealmCallback?
---@field on_realm_reset sbz_realms.ResetCallback?

---@class sbz_realms.AreaOfEffect
---@field effects table<string, sbz_realms.AoeCallback> Keyed by node name.

---Realm manager. Functions are annotated where they are implemented.
---@class sbz_realms
---@field realm table<string, sbz_realms.Realm> Registered realms by realm type.
---@field realm_type table<integer, string> Cache of container id -> realm type, filled lazily from node meta.
---@field players table<string, sbz_realms.PlayerState> By player name.
---@field area_sizes table Unused.
---@field loot_tables table<string, sbz_realms.LootEntry[]> By realm type, or "main" for the shared pool.
---@field timers table<string, { todo: sbz_realms.TimerCallback }> Registered timer callbacks.
---@field area_of_effect sbz_realms.AreaOfEffect
---@field prefab_cache table<string, sbz_realms.PrefabBuffer> Per-player buffer shared by the prefab and configuration wands.
