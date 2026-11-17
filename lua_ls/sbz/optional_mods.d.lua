---@meta optional_mods

-- Globals of optional or external mods. These are not guaranteed compatible or supportive;
-- this is just the filling out of defs ahead of time (just in case). Call sites are guarded by
-- `core.get_modpath` / `core.global_exists` / `has.<mod>` checks.

---Mod Test Tool (mtt).
---@class mtt
---@field enabled boolean
---@field register fun(name: string, test: fun(callback: fun(err?: string)))
---@field emerge_area fun(pos1: vector, pos2: vector)
---@field validate_nodenames fun(path: string)
---@field check_recipes fun(modname: string)
mtt = {}

---@class factions
---@field version number|nil
---@field get_player_faction fun(name: string): string|nil
---@field player_is_in_faction fun(faction: string, name: string): boolean
---@field get_owner fun(faction: string): string|nil
factions = {}

---Metric handle returned by `monitoring.counter` / `monitoring.gauge`.
---@class monitoring.Metric
---@field inc fun(value?: number)
---@field set fun(value: number)
local Metric = {}

---Count calls of `fn`.
---@generic F: function
---@param fn F
---@return F
function Metric.wrap(fn) end

---Count microseconds spent in `fn`.
---@generic F: function
---@param fn F
---@return F
function Metric.wraptime(fn) end

---@class monitoring.MetricOptions
---@field autoflush boolean|nil

---@class monitoring
---@field counter fun(name: string, help: string, options?: monitoring.MetricOptions): monitoring.Metric
---@field gauge fun(name: string, help: string, options?: monitoring.MetricOptions): monitoring.Metric
monitoring = {}

---@class i3.Settings
---@field hotbar_len integer|nil
---@field inv_size integer|nil
---@field legacy_inventory boolean|nil

---@class i3
---@field settings i3.Settings
i3 = {}

---@class libox
---@field disabled boolean Disables all luacontroller sandboxes when set
libox = {}

---@class locator
---@field update_beacon fun(pos: vector, meta: NodeMetaRef)
---@field remove_beacon fun(pos: vector)
locator = {}

---@class technic
---@field plus boolean|nil
---@field refill_RE_charge fun(stack: ItemStack): ItemStack
technic = {}

---@class stamina
---@field get_saturation fun(player: PlayerRef): number
stamina = {}

---@class node_entity_queue.Queue
---@field push_back fun(self: node_entity_queue.Queue, job: fun())

---@class node_entity_queue
---@field queue node_entity_queue.Queue
---@field api { register_node_entity_loader: fun(group: string, loader: fun(pos: vector)) }
node_entity_queue = {}

---Formspec 5.1 compatibility mod.
---@class fs51
---@field monkey_patching_enabled boolean|nil
fs51 = {}

---Debug helper available in development setups.
---@class dbg
---@field dd fun()
dbg = {}

---Minetest Game `default` mod; only its node sounds are used.
---@class default
---@field node_sound_wood_defaults fun(): NodeDef.sounds
default = {}

---Optional `playersettings` mod; shape taken from how sbz_ui registers settings.
---@class playersettings
---@field register fun(name: string, def: { type: "boolean"|"number"|"string", shortdesc: string, longdesc?: string, default: boolean|number|string, afterchange?: fun(player_name: string, old: any, new: any), values?: string })
playersettings = {}
