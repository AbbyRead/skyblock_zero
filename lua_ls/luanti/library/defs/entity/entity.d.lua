---@meta _

-- luanti/doc/lua_api.md: Registered entities
-- luanti/doc/lua_api.md: Definition tables > Entity definition

--[[
Registered entity name, e.g. `"mod:thing"`.
]]
---@alias Entity.name string

--[[
Registered entity name, or an armor group.
]]
---@alias Entity.namelike
--- | Groups.armor
--- | Entity.name

-- -------------------------------- EntityDef ------------------------------- --

--[[
Called when the object is instantiated.
`staticdata` is the string returned by `get_staticdata` when the entity was
last saved. `dtime_s` is the time passed since the object was unloaded, which
can be used for updating the entity state.
]]
---@alias EntityDef.on_activate fun(self:Entity, staticdata:string, dtime_s:number)

--[[
Called when the object is about to get removed or unloaded.
`removal` indicates whether the object is about to get removed. Calling
`object:remove()` on an active object will call this with `removal=true`.
The mapblock the entity resides in being unloaded will call this with
`removal=false`.
Note that this won't be called if the object hasn't been activated in the
first place. In particular, `core.clear_objects({mode = "full"})` won't call
this, whereas `core.clear_objects({mode = "quick"})` might call this.
]]
---@alias EntityDef.on_deactivate fun(self:Entity, removal:boolean)

--[[
Called on every server tick, after movement and collision processing.
`dtime` is the elapsed time since last call. `moveresult` is a table with
collision info (only available if `physical=true`).
]]
---@alias EntityDef.on_step fun(self:Entity, dtime:number, moveresult:Entity.moveresult?)

--[[
Called when somebody punches the object.
You probably want to handle most punches using the automatic armor group
system.

* `puncher`: can be `nil`.
* `time_from_last_punch`: meant for disallowing spamming of clicks (can be
  `nil`).
* `tool_capabilities`: capability table of used item.
* `dir`: unit vector of direction of punch. Always defined. Points from the
  puncher to the punched.
* `damage`: damage that will be done to entity (integer).

Can return `true` to prevent the default damage mechanism.
]]
---@alias EntityDef.on_punch fun(self:Entity, puncher:EntityRef?, time_from_last_punch:number?, tool_capabilities:ToolCapabilities?, dir:vector, damage:int):boolean?

--[[
Called when the object dies. `killer` can be `nil`.
]]
---@alias EntityDef.on_death fun(self:Entity, killer:EntityRef?)

--[[
Called when `clicker` pressed the 'place/use' key while pointing to the
object (not necessarily an actual rightclick). `clicker` may or may not be a
player.
]]
---@alias EntityDef.on_rightclick fun(self:Entity, clicker:EntityRef)

--[[
Called after another object is attached to this object.
]]
---@alias EntityDef.on_attach_child fun(self:Entity, child:EntityRef)

--[[
Called after another object has detached from this object.
]]
---@alias EntityDef.on_detach_child fun(self:Entity, child:EntityRef)

--[[
Called after detaching from another object (`parent` is where it got
detached from). Also called before removal from the world.
]]
---@alias EntityDef.on_detach fun(self:Entity, parent:EntityRef)

--[[
Should return a string that will be passed to `on_activate` when the object
is instantiated the next time.
]]
---@alias EntityDef.get_staticdata fun(self:Entity):string

--[[
Entity definition

Used by `core.register_entity`. The definition table becomes a metatable of a
newly created per-entity luaentity table, meaning its fields (e.g.
`initial_properties`) will be shared between all instances of an entity.
Arbitrary member variables can be defined using a `_` prefix. See "Registered
entities" for explanations of the callbacks.
]]
---@class EntityDef
--[[
A table of object properties, see the `Object properties` section.
The properties in this table are applied to the object once when it is
spawned.
]]
---@field initial_properties ObjectProperties.set? Engine defaults apply when omitted
--[[
See `EntityDef.on_activate`.
]]
---@field on_activate EntityDef.on_activate?
--[[
See `EntityDef.on_deactivate`.
]]
---@field on_deactivate EntityDef.on_deactivate?
--[[
See `EntityDef.on_step`.
]]
---@field on_step EntityDef.on_step?
--[[
See `EntityDef.on_punch`.
]]
---@field on_punch EntityDef.on_punch?
--[[
See `EntityDef.on_death`.
]]
---@field on_death EntityDef.on_death?
--[[
See `EntityDef.on_rightclick`.
]]
---@field on_rightclick EntityDef.on_rightclick?
--[[
See `EntityDef.on_attach_child`.
]]
---@field on_attach_child EntityDef.on_attach_child?
--[[
See `EntityDef.on_detach_child`.
]]
---@field on_detach_child EntityDef.on_detach_child?
--[[
See `EntityDef.on_detach`.
]]
---@field on_detach EntityDef.on_detach?
--[[
See `EntityDef.get_staticdata`.
]]
---@field get_staticdata EntityDef.get_staticdata?

-- --------------------------------- Entity --------------------------------- --

--[[
Functions receive a "luaentity" table as `self`:

* It has the member `name`, which is the registered name `("mod:thing")`
* It has the member `object`, which is an `EntityRef` pointing to the object
* The original prototype is visible directly via a metatable
]]
---@class Entity : EntityDef
--[[
Shared with the entity definition (via metatable), see `EntityDef`.
]]
---@field initial_properties ObjectProperties.set? Engine defaults apply when omitted
--[[
The registered name, e.g. `"mod:thing"`.
]]
---@field  name Entity.name
--[[
The object this luaentity belongs to.
]]
---@field  object EntityRef
