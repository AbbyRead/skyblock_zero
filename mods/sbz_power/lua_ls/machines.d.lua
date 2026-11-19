---@meta _

---Power step of a machine or generator, called every power tick by the switching station.
---Machines return the power they consume; generators the power they generate.
---The optional second value is the `autostate` decision for machines (true turns on, false turns off)
---and `no_restart_count` for generators (skip resetting the `action_interval` counter).
---@alias sbz_power.MachineAction fun(pos: vector, node: Node.get, meta: NodeMetaRef, supply: number, demand: number, dir: vector?): number?, boolean?

---Fields read by `sbz_api.register_machine`, `register_generator`, the switching station and the battery code.
---`register_machine` and `register_generator` replace `action` with a wrapper of the same
---signature, so the registered node's `action` is the wrapped one, not the one passed in.
---`add_tube_support` instead wraps `after_place_node` and `after_dig_node`.
---@class NodeDef
---@field action sbz_power.MachineAction? Power step.
---@field power_needed number? Minimum supply needed to run; wraps `action` with a power check.
---@field idle_consume number? Consumption when `action` returns nothing.
---@field power_generated number? Fixed output of a static generator; replaces `action`.
---@field action_interval integer? Run `action` only every this many ticks.
---@field autostate boolean? Turn on or off by the result of `action`.
---@field control_action_raw boolean? Skip the power and interval wrapping of `register_machine`.
---@field stateful boolean? Has `_on` and `_off` variants. Set by `register_stateful*`.
---@field input_inv string? Inventory list pipeworks tubes insert into.
---@field output_inv string? Inventory list pipeworks tubes extract from.
---@field disallow_pipeworks boolean? Skip tube support.
---@field on_turn_on? fun(pos: vector) Called by `sbz_api.turn_on`.
---@field on_turn_off? fun(pos: vector) Called by `sbz_api.turn_off`.
---@field battery_max number? Capacity of a plain battery.
---@field get_power? fun(pos: vector, name: string, meta: NodeMetaRef, current: number, supplied: number, dir: vector): number? Power stored in a special battery.
---@field set_power? fun(pos: vector, name: string, meta: NodeMetaRef, current: number, supplied: number, dir: vector) Store power in a battery.

---Node definition of a generator: `groups` is required because the registration adds to it.
---@class sbz_power.GeneratorDef: NodeDef
---@field groups Groups.node

---One generator, machine or connector of a network: position, node name, direction it was reached from.
---@alias sbz_api.NetNode [vector, string, vector]

---A battery of a network: position, node name, direction, capacity, cached power,
---force-off flag (1 when forced off, 0 or nil otherwise) and whether it is a special battery.
---@alias sbz_api.BatteryEntry [vector, string, vector, number?, number?, integer?, boolean?]

---@class sbz_api.ProfilerEntry
---@field lag number? Milliseconds spent.
---@field count integer? Number of calls.
---@field generated number? Net power generated (negative for consumers).

---Result of assembling the part of a network behind a connector.
---@class sbz_api.SubNetwork
---@field generators sbz_api.NetNode[]
---@field machines sbz_api.NetNode[]
---@field switching_stations sbz_api.NetNode[]
---@field batteries sbz_api.BatteryEntry[]
---@field connectors sbz_api.NetNode[]
---@field subticking_machines [vector, string][]
---@field special_batteries sbz_api.BatteryEntry[]
---@field battery_capacity number
---@field dirty boolean? False or nil while valid; true once a node changed and the network must be reassembled.

---A power network owned by a switching station.
---@class sbz_api.Network: sbz_api.SubNetwork
---@field timer_subtick number
---@field timer_tick number?
---@field lag number Milliseconds of the last tick and assembly.
---@field lagstamp integer `os.time()` of the last tick.
---@field supply number
---@field demand number
---@field battery_supply_only number
---@field battery_max number
---@field battery_power number
---@field battery_scan integer
---@field battery_sync integer
---@field battery_priming boolean
---@field battery_type_count table<string, integer> Battery node name to count.
---@field special_battery_power number?
---@field assembling boolean? True while the network is being assembled; no ticks run.
---@field switching_station_pos vector? Set by the first tick.
---@field profiler table<string, sbz_api.ProfilerEntry>? Per node name, kept for the profiler formspec.
