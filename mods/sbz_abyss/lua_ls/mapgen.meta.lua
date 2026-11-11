---@meta _

---@class sbz_realms.NoiseSettings
---@field octaves number? Default 1.
---@field lacunarity number? Default 2.
---@field gain number? Default 0.5.
---@field scale number? Feature size in nodes. Default 1.

---Fill a box. Corners are relative to the minimum corner of the area.
---@class sbz_realms.MapgenFill
---@field pos1 vector
---@field pos2 vector
---@field node string

---Heightmap layer from 2D simplex noise. `nodes` are stacked downwards from the surface.
---@class sbz_realms.MapgenNoise
---@field yarv number Mean surface height above the area's minimum y.
---@field ydiff number Height amplitude.
---@field settings sbz_realms.NoiseSettings?
---@field nodes sbz_realms.MapgenNoiseLayer[]
---@field y_min number? Unused.
---@field y_max number? Unused.

---@class sbz_realms.MapgenNoiseLayer
---@field node string
---@field depth integer? Layer thickness; omitted means all remaining depth.

---@class sbz_realms.MapgenCarve
---@field type "cubic"
---@field point vector Center, relative to the minimum corner.
---@field radius number
---@field node string

---Scattered ore clusters. `y_min`/`y_max` are relative to the area bounds.
---@class sbz_realms.MapgenOre
---@field ore string
---@field wherein string|string[]? Replaced nodes; any node when omitted.
---@field clust_scarcity integer? One cluster per this many nodes. Default 1.
---@field clust_size integer Cluster edge length.
---@field clust_num_ores integer Ores per cluster.
---@field y_min number?
---@field y_max number?

---@class sbz_realms.MapgenSettings
---@field fill sbz_realms.MapgenFill[]? Applied first.
---@field noise_gen sbz_realms.MapgenNoise?
---@field carve sbz_realms.MapgenCarve[]?
---@field ore sbz_realms.MapgenOre[]? Applied last.
