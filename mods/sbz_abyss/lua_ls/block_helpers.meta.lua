---@meta _

---@alias sbz_realms.TriggerType "on_enter"|"on_enter_node"|"on_exit_node"|"event"

---Everything a trigger needs about the node and the realm around it. Built by `sbz_realms.get_actions`.
---@class sbz_realms.Actions
---@field has_actions true
---@field pos vector Position of the node (or the player's feet for player-driven triggers).
---@field id integer Container id of the realm room.
---@field realm_type string
---@field apos core.AreaStore.area.include_corners Room corners.
---@field room_size vector
---@field realm sbz_realms.Realm? Nil if the realm type is not registered.
---@field node core.Node.get
---@field statename string? `sbz_realms_statename` of the node.
---@field todo table<sbz_realms.TriggerType, sbz_realms.TriggerCallback>? `sbz_realms_todo` of the node.
---@field conf sbz_realms.Conf? Nil if the node has no configuration.
---@field player core.PlayerRef? Set when a player triggered the action.
---@field player_name string? Set together with `player`.

---Shared state of one `statename` in a realm, stored in room meta (`realm_data`).
---@class sbz_realms.TriggerState
---@field players table<string, table<string, any>> Per-player state by player name.
---@field [string] any

---Trigger handler. `ps` is `state.players[player_name]`.
---@alias sbz_realms.TriggerCallback fun(actions: sbz_realms.Actions, state: sbz_realms.TriggerState, ps: table<string, any>, ttype: sbz_realms.TriggerType)

---Effect handler. `nodes` holds the effect's nodes in range, nearest first, or is empty when the player left range.
---@alias sbz_realms.AoeCallback fun(player: core.PlayerRef, nodename: string, nodes: vector[])

---Called from the globalstep with the node the player stands on or in. `last_name` is the previous node name.
---@alias sbz_realms.NodeStepCallback fun(player: core.PlayerRef, pos: vector, node: core.Node.get, last_name: string?)

---@class core.NodeDef
---@field conf sbz_realms.ConfDefinition[]? Configuration entries of a trigger node.
---@field sbz_realms_statename string? Name of the realm state the node reads and writes.
---@field sbz_realms_todo table<sbz_realms.TriggerType, sbz_realms.TriggerCallback>? Handlers per trigger type.
---@field on_step sbz_realms.NodeStepCallback|false? Every globalstep while a player stands on the node.
---@field on_step_on sbz_realms.NodeStepCallback|false? A player starts standing on the node.
---@field on_step_off sbz_realms.NodeStepCallback|false? A player stops standing on the node.
---@field on_enter sbz_realms.NodeStepCallback|false? Every globalstep while a player's feet are inside the node.
---@field on_enter_node sbz_realms.NodeStepCallback|false? A player's feet enter the node.
---@field on_exit_node sbz_realms.NodeStepCallback|false? A player's feet leave the node.
