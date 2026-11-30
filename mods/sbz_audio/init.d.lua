---@meta _

---@alias sbz_audio.QueueKey string|number|boolean|table|function|thread|userdata

---@class sbz_audio.Position
---@field x number
---@field y number
---@field z number

---@class sbz_audio.SimpleSoundSpec
---@field name string
---@field gain number|nil
---@field pitch number|nil
---@field fade number|nil
---@field loop boolean|nil
---@field start_time number|nil

---@alias sbz_audio.SoundSpec string|sbz_audio.SimpleSoundSpec

---@class sbz_audio.SoundParameters
---@field gain number|nil
---@field max_hear_distance number|nil
---@field pos sbz_audio.Position|nil
---@field object ObjectRef|nil
---@field to_player string|nil
---@field exclude_player string|nil

---@class sbz_audio.StaggerQueue
---@field next_at number Timestamp of the next available playback slot (microseconds)
---@field generation integer Queue generation counter

---@class sbz_api
---@field sound_stagger fun(sound: sbz_audio.SoundSpec, params?: sbz_audio.SoundParameters, interval?: number, queue_key?: sbz_audio.QueueKey, ephemeral?: boolean): number