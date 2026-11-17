---@meta fmod

---Per-mod boilerplate instance returned by `fmod.create`.
---@class fmod.instance
---@field modname string Name of the mod that called `create`.
---@field modpath string
---@field title string `title` from mod.conf, else `modname`.
---@field description string? From mod.conf.
---@field author string? From mod.conf.
---@field license string? From mod.conf.
---@field media_license string? From mod.conf.
---@field website string? `website` from mod.conf, else `url`.
---@field version integer `version` from mod.conf as an `os.time` value. Accepted formats: `YYYY-MM-DD`, `YYYY-MM-DD.N` or `YYYY-MM-DD N` (N seconds), `YYYY-MM-DD[T ]HH:MM:SS`.
---@field fork string Fork name for forks of a mod to set. Default: `"flux"`.
---@field S fun(str: string, ...): string Translator of the calling mod.
---@field FS fun(str: string, ...): string Translator result passed through `core.formspec_escape`.
---@field has table<string, boolean> Set of `optional_depends` from mod.conf, true if loaded.
---@field settings fmod.settings? Parsed from settingtypes.txt. `nil` if the mod has no such file.
---@field check_version fun(required: integer|fmod.DateSpec, reason?: string) Assert that this mod is at least as new as `required`.
---@field check_minetest_version fun(major: integer, minor: integer, patch: integer, other?: any, reason?: string) Error if the engine is older. `other` is unused.
---@field log fun(level: string, messagefmt: string, ...) `core.log` with a `[modname]` prefix and `string.format` applied.
---@field chat_send_player (fun(player: PlayerRef|string, messagefmt: string, ...))|false Game environment only.
---@field chat_send_all (fun(message: string, ...))|false Game environment only.
---@field dofile fun(...: string): any Run `<modpath>/<parts joined by DIR_DELIM>.lua` with the private state as its argument. Only the owning mod may call it.
---@field async_dofile fun(...: string) Register a file for the async environment. Only the owning mod may call it.

---Date table accepted by `os.time`: `year`, `month` and `day` are required.
---Time of day defaults to 12:00:00.
---@class fmod.DateSpec: osdateparam

---Settings read from settingtypes.txt, filled from the user's settings or the declared defaults.
---Index by the short setting name (without the `modname.` prefix). Assigning a key notifies its subscribers.
---Supported types: int, string, bool, float, enum, path, filepath, key, flags, v3f. Other types raise an error.
---@class fmod.settings
---@field _subscribe_for_modification fun(self: fmod.settings, key: string, func: fun(value: any)) Call `func` when `settings[key]` is assigned.

---Boilerplate shared by mods. fmod itself is built with `create`, so mods can require a newer fmod through `fmod.check_version`.
---@class fmod : fmod.instance
fmod = {}

---Create the boilerplate for the mod that is currently loading. Reads mod.conf and settingtypes.txt.
---@param fork? string For forks of a mod to set.
---@param extra_private_state? table Merged into the private state passed to files run by `dofile`.
---@return fmod.instance
---@return table private_state
function fmod.create(fork, extra_private_state) end
