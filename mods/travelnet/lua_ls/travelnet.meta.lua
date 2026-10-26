---@meta

---A travelnet station as persisted in mod storage.
---@class travelnet.Station
---@field pos vector
---@field timestamp? integer Creation time (`os.time()`); orders stations. Missing in old data.
---@field nr? string Elevator floor label: `"G"` for ground, else the offset as a string. Derived, set when listing.

---Stations of one network, keyed by station name.
---@alias travelnet.Network table<string, travelnet.Station>

---All networks of one player, keyed by network name.
---@alias travelnet.PlayerNetworks table<string, travelnet.Network>
