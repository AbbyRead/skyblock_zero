---@meta _

-- luanti/doc/lua_api.md: Definition tables > Object properties

-- ------------------------- PlayerProperties.__base ------------------------ --

--[[
Player properties to set. Inherits the base object properties.
Player properties are not persistent and need to be saved manually.
Fields marked "players only" have no effect on other objects.
]]
---@class _.PlayerProperties.__base.set : _.ObjectProperties.__base.set
--[[
For players only. Defines the maximum amount of "breath" for the player.
Defaults to `core.PLAYER_MAX_BREATH_DEFAULT` (10).
]]
---@field breath_max int?
--[[
For players only. Zoom FOV in degrees.
Note that zoom loads and/or generates world beyond the server's
maximum send and generate distances, so acts like a telescope.
Smaller zoom_fov values increase the distance loaded/generated.
Defaults to 15 in creative mode, 0 in survival mode.
zoom_fov = 0 disables zooming for the player.
]]
---@field zoom_fov number?
--[[
For players only. Camera height above feet position in nodes.
]]
---@field eye_height number?
--[[
The name to display on the head of the object. By default empty.
If the object is a player, a nil or empty nametag is replaced by the player's name.
For all other objects, a nil or empty string removes the nametag.
To hide a nametag, set its color alpha to zero. That will disable it entirely.
]]
---@field nametag string?
--[[
Defaults to true for players, false for other entities.
If set to true the entity will show as a marker on the minimap.
]]
---@field show_on_minimap boolean?

--[[
Player properties as returned by the engine. Inherits the base object
properties.
Player properties are not persistent and need to be saved manually.
]]
---@class _.PlayerProperties.__base.get : _.ObjectProperties.__base.get
--[[
For players only. Defines the maximum amount of "breath" for the player.
Defaults to `core.PLAYER_MAX_BREATH_DEFAULT` (10).
]]
---@field breath_max int
--[[
For players only. Zoom FOV in degrees.
Note that zoom loads and/or generates world beyond the server's
maximum send and generate distances, so acts like a telescope.
Smaller zoom_fov values increase the distance loaded/generated.
Defaults to 15 in creative mode, 0 in survival mode.
zoom_fov = 0 disables zooming for the player.
]]
---@field zoom_fov number
--[[
For players only. Camera height above feet position in nodes.
]]
---@field eye_height number
--[[
The name to display on the head of the object. By default empty.
If the object is a player, a nil or empty nametag is replaced by the player's name.
For all other objects, a nil or empty string removes the nametag.
To hide a nametag, set its color alpha to zero. That will disable it entirely.
]]
---@field nametag string
--[[
Defaults to true for players, false for other entities.
If set to true the entity will show as a marker on the minimap.
]]
---@field show_on_minimap boolean

-- ---------------------------- PlayerProperties ---------------------------- --

---@class _.PlayerProperties.cube.set : _.ObjectProperties.cube.set.__partial, _.PlayerProperties.__base.set
---@class _.PlayerProperties.sprite.set : _.ObjectProperties.sprite.set.__partial, _.PlayerProperties.__base.set
---@class _.PlayerProperties.upright_sprite.set : _.ObjectProperties.upright_sprite.set.__partial, _.PlayerProperties.__base.set
---@class _.PlayerProperties.mesh.set : _.ObjectProperties.mesh.set.__partial, _.PlayerProperties.__base.set
---@class _.PlayerProperties.wielditem.set : _.ObjectProperties.wielditem.set.__partial, _.PlayerProperties.__base.set
---@class _.PlayerProperties.item.set : _.ObjectProperties.item.__partial, _.PlayerProperties.__base.set
---@class _.PlayerProperties.node.set : _.ObjectProperties.node.set.__partial, _.PlayerProperties.__base.set

---@alias PlayerProperties.cube.set
--- | PlayerProperties.cube.get
--- | _.PlayerProperties.cube.set

---@alias PlayerProperties.sprite.set
--- | PlayerProperties.sprite.get
--- | _.PlayerProperties.sprite.set

---@alias PlayerProperties.upright_sprite.set
--- | PlayerProperties.upright_sprite.get
--- | _.PlayerProperties.upright_sprite.set

---@alias PlayerProperties.mesh.set
--- | PlayerProperties.mesh.get
--- | _.PlayerProperties.mesh.set

---@alias PlayerProperties.wielditem.set
--- | PlayerProperties.wielditem.get
--- | _.PlayerProperties.wielditem.set

---@alias PlayerProperties.item.set
--- | PlayerProperties.item.get
--- | _.PlayerProperties.item.set

---@alias PlayerProperties.node.set
--- | PlayerProperties.node.get
--- | _.PlayerProperties.node.set

---@alias PlayerProperties.set
--- | PlayerProperties.get
--- | PlayerProperties.cube.set
--- | PlayerProperties.sprite.set
--- | PlayerProperties.upright_sprite.set
--- | PlayerProperties.mesh.set
--- | PlayerProperties.wielditem.set
--- | PlayerProperties.item.set
--- | PlayerProperties.node.set

---@class PlayerProperties.cube.get : _.ObjectProperties.cube.get.__partial, _.PlayerProperties.__base.get
---@class PlayerProperties.sprite.get : _.ObjectProperties.sprite.get.__partial, _.PlayerProperties.__base.get
---@class PlayerProperties.upright_sprite.get : _.ObjectProperties.upright_sprite.get.__partial, _.PlayerProperties.__base.get
---@class PlayerProperties.mesh.get : _.ObjectProperties.mesh.get.__partial, _.PlayerProperties.__base.get
---@class PlayerProperties.wielditem.get : _.ObjectProperties.wielditem.get.__partial, _.PlayerProperties.__base.get
---@class PlayerProperties.item.get : _.ObjectProperties.item.__partial, _.PlayerProperties.__base.get
---@class PlayerProperties.node.get : _.ObjectProperties.node.get.__partial, _.PlayerProperties.__base.get

---@alias PlayerProperties.get
--- | PlayerProperties.cube.get
--- | PlayerProperties.sprite.get
--- | PlayerProperties.upright_sprite.get
--- | PlayerProperties.mesh.get
--- | PlayerProperties.wielditem.get
--- | PlayerProperties.item.get
--- | PlayerProperties.node.get
