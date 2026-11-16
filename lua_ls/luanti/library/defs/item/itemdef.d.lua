---@meta _

-- luanti/doc/lua_api.md: Items
-- luanti/doc/lua_api.md: Definition tables > Item definition

--[[
Names of the item definition fields that can be changed with
`core.override_item`.
]]
---@alias ItemDef.keys
---| "description"
---| "short_description"
---| "groups"
---| "inventory_image"
---| "inventory_overlay"
---| "wield_image"
---| "wield_overlay"
---| "wield_scale"
---| "palette"
---| "color"
---| "stack_max"
---| "range"
---| "liquids_pointable"
---| "pointabilities"
---| "light_source"
---| "tool_capabilities"
---| "wear_color"
---| "node_placement_prediction"
---| "node_dig_prediction"
---| "touch_interaction"
---| "sound"
---| "on_place"
---| "on_secondary_use"
---| "on_drop"
---| "on_pickup"
---| "on_use"
---| "after_use"

-- --------------------------------- ToolDef -------------------------------- --
--[[
Tool definition: an item definition with `tool_capabilities`. The only
technically unique thing about tools is their wear; beyond that, no
gameplay-relevant assumptions can be made about tools or non-tools.
]]
---@class ToolDef : ItemDef
--[[
Tool capabilities of the tool. Also used as the fallback for the wielded
item's interaction (see Tool Capabilities).
]]
---@field tool_capabilities ToolCapabilities

-- -------------------------------- callbacks ------------------------------- --

--[[
When the 'place' key was pressed with the item in hand
and a node was pointed at.
Shall place item and return the leftover itemstack
or nil to not modify the inventory.
The placer may be any ObjectRef or nil.
default: core.item_place
]]
---@alias ItemDef.on_place fun(itemstack:ItemStack, placer:ObjectRef?, pointed_thing:PointedThing): ItemStack?

--[[
Same as on_place but called when not pointing at a node.
Function must return either nil if inventory shall not be modified,
or an itemstack to replace the original itemstack.
The user may be any ObjectRef or nil.
default: nil
]]
---@alias ItemDef.on_secondary_use fun(itemstack:ItemStack, user:ObjectRef?, pointed_thing:PointedThing): ItemStack?

--[[
Shall drop item and return the leftover itemstack.
The dropper may be any ObjectRef or nil.
default: core.item_drop
]]
---@alias ItemDef.on_drop fun(itemstack:ItemStack, dropper:ObjectRef?, pos:vec): ItemStack?

--[[
Called when a dropped item is punched by a player.
Shall pick-up the item and return the leftover itemstack or nil to not
modify the dropped item.
Parameters:
- `itemstack`: The `ItemStack` to be picked up.
- `picker`: Any `ObjectRef` or `nil`.
- `pointed_thing` (optional): The dropped item (a `"__builtin:item"`
  luaentity) as `type="object"` `pointed_thing`.
- `time_from_last_punch, ...` (optional): Other parameters from
  `luaentity:on_punch`.
default: `core.item_pickup`
]]
---@alias ItemDef.on_pickup fun(itemstack: ItemStack, picker:ObjectRef?, pointed_thing:PointedThing?, time_from_last_punch:number?, tool_capabilities:ToolCapabilities?, dir:vec?, damage:int?): ItemStack?

--[[
default: nil
When user pressed the 'punch/mine' key with the item in hand.
Function must return either nil if inventory shall not be modified,
or an itemstack to replace the original itemstack.
e.g. itemstack:take_item(); return itemstack
Otherwise, the function is free to do what it wants.
The user may be any ObjectRef or nil.
The default functions handle regular use cases.
]]
---@alias ItemDef.on_use fun(itemstack:ItemStack, user:ObjectRef?, pointed_thing:PointedThing): ItemStack?

--[[
default: nil
If defined, should return an itemstack and will be called instead of
wearing out the item (if tool). If returns nil, does nothing.
If after_use doesn't exist, it is the same as:
  function(itemstack, user, node, digparams)
    itemstack:add_wear(digparams.wear)
    return itemstack
  end
The user may be any ObjectRef or nil.
]]
---@alias ItemDef.after_use fun(itemstack:ItemStack, user:ObjectRef?, node:Node.get, digparams:DigParams): ItemStack?

---@alias ItemImageDefinition string|table -- Placeholder or texture/image definition type

---@alias TouchInteractionMode
---| '"long_dig_short_place"' # Long tap = dig, short tap = place
---| '"short_dig_long_place"' # Short tap = dig, long tap = place
---| '"user"' # Engine-dependent default behavior

---@class SimpleSoundSpec
---@field name? string
---@field gain? number
---@field pitch? number
---@field max_hear_distance? number

---@class ToolCapabilities
---@field full_punch_interval number
---@field max_drop_level integer
---@field groupcaps table<string, { times: number[], uses: integer, maxlevel: integer }>
---@field damage_groups table<string, integer>
---@field punch_attack_uses? integer

---@class WearColor
---@field blend? "constant"|"linear"
---@field color_stops table<number, string>

---@class ItemSoundSpec
---@field breaks? SimpleSoundSpec
---@field eat? SimpleSoundSpec
---@field punch_use? SimpleSoundSpec
---@field punch_use_air? SimpleSoundSpec

-- -------------------------------------------------------------------------- --

---@class ItemDef
---@field description? string
---@field short_description? string
---@field groups? Groups.item
---@field inventory_image? ItemImageDefinition
---@field inventory_overlay? ItemImageDefinition
---@field wield_image? ItemImageDefinition
---@field wield_overlay? ItemImageDefinition
---@field wield_scale? vector
---@field palette? Texture
---@field color? ColorSpec
---@field stack_max? integer
---@field range? number
---@field liquids_pointable? boolean
---@field light_source? Light.source
---@field tool_capabilities? ToolCapabilities
---@field wear_color? WearColor
---@field node_placement_prediction? Node.name
---@field node_dig_prediction? Node.name
---@field on_place? ItemDef.on_place
---@field on_secondary_use? ItemDef.on_secondary_use
---@field on_drop? ItemDef.on_drop
---@field on_pickup? ItemDef.on_pickup
---@field on_use? ItemDef.on_use
---@field after_use? ItemDef.after_use
---@field [string] any
