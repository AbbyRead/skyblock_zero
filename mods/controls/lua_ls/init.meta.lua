---@meta controls

---Called when a key is pressed. `key` is any key of `player:get_player_control()`.
---@alias controls.OnPress fun(player: PlayerRef, key: string)

---Called every globalstep while a key is held. `length` is the hold time in seconds.
---@alias controls.OnHold fun(player: PlayerRef, key: string, length: number)

---Called when a key is released. `length` is the hold time in seconds.
---@alias controls.OnRelease fun(player: PlayerRef, key: string, length: number)

---Per-key state: `[1]` is whether the key is down, `[2]` is the press time in microseconds.
---@alias controls.KeyState {[1]: boolean, [2]: integer?}

---Utility library for control press/hold/release events.
---@class controls
---@field registered_on_press controls.OnPress[]
---@field registered_on_hold controls.OnHold[]
---@field registered_on_release controls.OnRelease[]
---@field players table<string, table<string, controls.KeyState>> Indexed by player name, then key.
controls = {}

---@param callback controls.OnPress
function controls.register_on_press(callback) end

---@param callback controls.OnHold
function controls.register_on_hold(callback) end

---@param callback controls.OnRelease
function controls.register_on_release(callback) end
