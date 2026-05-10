# Object Detection
With object detectors you can get a list of nearby players names, positions, health, velocity, camera direction, fov, physics, control, all of their items in their inventories, their thoughts...

To use it, send anything to an object detector and it will reply. (There is no need to send `subscribe`)
```lua
luacomm_send(links.object_detector, 'get')
print(dump(luacomm_await_response(links.object_detector)))
```

**warning**: the message can get *really large*, if it gets too large it will be replaced with `nil`, so you should check if the message is a table.

To avoid receiving too much information, you can tell the object detector that you don't want inventories and object properties. 

```lua
luacomm_send(links.object_detector, { inventories=false, properties = false })
print(dump(luacomm_await_response(links.object_detector))) -- much less stuff
```

What information do you receive?

For a player:
```lua
{
    is_player = true,
    name = player:get_player_name(),

    camera = {
        dir = player:get_look_dir(),
        pitch = player:get_look_vertical(),
        yaw = player:get_look_horizontal(),
        fov = player:get_fov(),
    },
    control = player:get_player_control(),
    physics = player:get_physics_override(),

    inv = player:get_inventory():get_lists(), -- Where itemstacks are tables, and if getting inventories is enabled
    wield_index = player:get_wield_index(),
    wielded_item = player:get_wielded_item():to_table(),

    nametag = player:get_nametag_attributes(),
    pos = player_pos,
    props = player:get_properties(), -- if getting properties is enabled
    hp = player:get_hp(),
    armor_groups = player:get_armor_groups(),
    velocity = player:get_velocity(),
}
```

For an object:
```lua
{
    is_player = false,

    nametag = obj:get_nametag_attributes(),
    pos = obj:get_pos(),
    props = obj:get_properties(), -- If getting properties is enabled
    hp = obj:get_hp(),
    armor_groups = obj:get_armor_groups(),
    velocity = obj:get_velocity(),

    acceleration = obj:get_acceleration(),
    rotation = obj:get_rotation(),
    yaw = obj:get_yaw(),
    texture_mod = obj:get_texture_mod(),
    name = obj:get_luaentity().name,
}
```
