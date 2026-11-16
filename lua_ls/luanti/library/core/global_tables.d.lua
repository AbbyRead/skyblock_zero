---@meta _

-- luanti/doc/lua_api.md: 'core' namespace reference > Global tables
--[=[
NOTE: manually searched from output log of below in a minimal game:
core.log(dump2(core, 'core'))
]=]

--[[
Callbacks registered with `core.register_on_mods_loaded`.
]]
---@type fn.on_mods_loaded[]
core.registered_on_mods_loaded = {}

--[[
Callbacks registered with `core.register_on_shutdown`.
]]
---@type fn.on_shutdown[]
core.registered_on_shutdown = {}

--[[
Callbacks registered with `core.register_on_generated`.
]]
---@type fn.on_generated[]
core.registered_on_generateds = {}

--[[
Callbacks registered with `core.register_on_newplayer`.
]]
---@type fn.on_newplayer[]
core.registered_on_newplayers = {}

--[[
Callbacks registered with `core.register_on_dieplayer`.
]]
---@type fn.on_dieplayer[]
core.registered_on_dieplayers = {}

--[[
Callbacks registered with `core.register_on_respawnplayer`.
]]
---@type fn.on_respawnplayer[]
core.registered_on_respawnplayers = {}

--[[
Callbacks registered with `core.register_on_prejoinplayer`.
]]
---@type fn.on_prejoinplayer[]
core.registered_on_prejoinplayers = {}

--[[
Callbacks registered with `core.register_on_joinplayer`.
]]
---@type fn.on_joinplayer[]
core.registered_on_joinplayers = {}

--[[
Callbacks registered with `core.register_on_leaveplayer`.
]]
---@type fn.on_leaveplayer[]
core.registered_on_leaveplayers = {}

--[[
Callbacks registered with `core.register_on_player_receive_fields`.
]]
---@type fn.on_player_receive_fields[]
core.registered_on_player_receive_fields = {}

--[[
Callbacks registered with `core.register_on_cheat`.
]]
---@type fn.on_cheat[]
core.registered_on_cheats = {}

--[[
Callbacks registered with `core.register_on_protection_violation`.
]]
---@type fn.on_protection_violation[]
core.registered_on_protection_violation = {}

--[[
Callbacks registered with `core.register_on_punchplayer`.
]]
---@type fn.on_punchplayer[]
core.registered_on_punchplayers = {}

--[[
Callbacks registered with `core.register_on_priv_grant`.
]]
---@type fn.on_priv_grant[]
core.registered_on_priv_grant = {}

--[[
Callbacks registered with `core.register_on_priv_revoke`.
]]
---@type fn.on_priv_revoke[]
core.registered_on_priv_revoke = {}

--[[
Callbacks registered with `core.register_on_authplayer`.
]]
---@type fn.on_authplayer[]
core.registered_on_authplayers = {}

--[[
Callbacks registered with `core.register_can_bypass_userlimit`.
]]
---@type fn.can_bypass_userlimit[]
core.registered_can_bypass_userlimit = {}

--[[
Callbacks registered with `core.register_on_modchannel_message`.
]]
---@type fn.on_modchannel_message[]
core.registered_on_modchannel_message = {}

--[[
Callbacks registered with `core.register_on_player_inventory_action`.
]]
---@type fn.on_player_inventory_action[]
core.registered_on_player_inventory_actions = {}

--[[
Callbacks registered with `core.register_allow_player_inventory_action`.
]]
---@type fn.allow_player_inventory_action[]
core.registered_allow_player_inventory_actions = {}

--[[
Callbacks registered with `core.register_on_rightclickplayer`.
]]
---@type fn.on_rightclickplayer[]
core.registered_on_rightclickplayers = {}

--[[
Callbacks registered with `core.register_on_liquid_transformed`.
]]
---@type fn.on_liquid_transform[]
core.registered_on_liquid_transformed = {}

--[[
Callbacks registered with `core.register_on_mapblocks_changed`.
]]
---@type fn.on_mapblocks_changed[]
core.registered_on_mapblocks_changed = {}

--[[
Map of registered privilege definitions, indexed by name.
Registered privileges can be modified directly in this table.
]]
---@type table<PrivilegeSet.keys, PrivilegeDef>
core.registered_privileges = {}

--[[
Map of registered chat command definitions, indexed by name.
]]
---@type table<ChatCommandDef.keys, ChatCommandDef>
core.registered_chatcommands = {}

--[[
Map of registered node definitions, indexed by name.
]]
---@type table<Node.name, NodeDef>
core.registered_nodes = {}

--[[
Callbacks registered with `core.register_on_craft`.
]]
---@type fn.on_craft[]
core.registered_on_crafts = {}

--[[
Callbacks registered with `core.register_craft_predict`.
]]
---@type fn.craft_predict[]
core.registered_craft_predicts = {}

--[[
Callbacks registered with `core.register_on_item_pickup`.
]]
---@type fn.on_item_pickup[]
core.registered_on_item_pickups = {}

--[[
Callbacks registered with `core.register_on_item_eat`.
]]
---@type fn.on_item_eat[]
core.registered_on_item_eats = {}

--[[
Callbacks registered with `core.register_on_dignode`.
]]
---@type fn.on_dignode[]
core.registered_on_dignodes = {}

--[[
Callbacks registered with `core.register_on_placenode`.
]]
---@type fn.on_placenode[]
core.registered_on_placenodes = {}

--[[
Callbacks registered with `core.register_on_punchnode`.
]]
---@type fn.on_punchnode[]
core.registered_on_punchnodes = {}

--[[
Map of active object references, indexed by object GUID.
]]
---@type table<string, ObjectRef>
core.objects_by_guid = {}

--[[
**Obsolete:** Use `core.objects_by_guid` instead.
GUIDs are strictly more useful than active object IDs.

Map of active object references, indexed by active object id.
]]
---@deprecated
---@type SparseList<ObjectRef>
core.object_refs = {}

--[[
Map of Lua entities, indexed by active object id.
]]
---@type SparseList<Entity>
core.luaentities = {}

--[[
Map of registered aliases, indexed by name.
]]
---@type table<Alias, Item.name>
core.registered_aliases = {}

--[[
Map of registered tool definitions, indexed by name.
]]
---@type table<Tool.name, ToolDef>
core.registered_tools = {}

--[[
Map of registered craft item definitions, indexed by name.
]]
---@type table<Item.name, ItemDef>
core.registered_craftitems = {}

--[[
Map of registered items, indexed by name.
]]
---@type table<Item.name, ItemDef>
core.registered_items = {}

--[[
Map of registered entity prototypes, indexed by name.
Values in this table may be modified directly.
Note: changes to initial properties will only affect entities spawned
afterwards, as they are only read when spawning.
]]
---@type table<string, EntityDef>
core.registered_entities = {}

--[[
List of LBM definitions.
]]
---@type LBMDef[]
core.registered_lbms = {}

--[[
List of ABM definitions.
]]
---@type ABMDef[]
core.registered_abms = {}

--[[
Callbacks registered with `core.register_on_player_hpchange`, split into
`modifiers` and `loggers`.
]]
---@class reg.on_player_hpchanges
core.registered_on_player_hpchanges = {}

--[[
Callbacks registered with `core.register_on_player_hpchange(f, true)`.
]]
---@type fn.on_player_hpchange.modifier[]
core.registered_on_player_hpchanges.modifiers = {}

--[[
Callbacks registered with `core.register_on_player_hpchange(f)`.
]]
---@type fn.on_player_hpchange.logger[]
core.registered_on_player_hpchanges.loggers = {}

--[[
Map of registered biome definitions, indexed by the `name` field.
If `name` is nil, the key is the object handle returned by
`core.register_biome`.
]]
---@type table<string|BiomeID, BiomeDef>
core.registered_biomes = {}

--[[
Map of registered ore definitions, indexed by the `name` field.
If `name` is nil, the key is the object handle returned by
`core.register_ore`.
]]
---@type table<string|OreID, OreDef>
core.registered_ores = {}

--[[
Map of registered decoration definitions, indexed by the `name` field.
If `name` is nil, the key is the object handle returned by
`core.register_decoration`.
]]
---@type table<string|DecorationID, DecorationDef>
core.registered_decorations = {}

--[[
Callbacks registered with `core.register_on_chat_message`.
]]
---@type fn.on_chat_message[]
core.registered_on_chat_messages = {}

--[[
Callbacks registered with `core.register_on_chatcommand`.
]]
---@type fn.on_chatcommand[]
core.registered_on_chatcommands = {}

--[[
Callbacks registered with `core.register_globalstep`.
]]
---@type fn.globalstep[]
core.registered_globalsteps = {}

--[[
Callbacks for player events. Internal; no documented registration function.
]]
---@type fn.playerevent[]
core.registered_playerevents = {}

--[[
Map of detached inventory callbacks, indexed by inventory name (see
`core.create_detached_inventory`).
]]
---@type table<string, DetachedInventoryCallbacks>
core.detached_inventories = {}
