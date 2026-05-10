# Devices
Luacontrollers don't interact with the world directly with luacontroller functions, they communicate with other nodes.
Nodes that the luacontroller can communicate with will be called **devices**.

Devices can accept information from a luacontroller, and can send information to a luacontroller.
When a luacontroller wants to *subscribe* to receive events from a device, it can send the string `subscribe` to a device, on devices that support it
You can also send the string `unsubscribe` to unsubscribe from a device, this is not required.


Example:
```lua
luacomm_send(links.switch, 'subscribe') -- links.switch is a luacontroller switch

while true do
    local e = get_event()
    if e.type == "luacomm" and vector.equals(e.from_pos, links.switch) then
        print("A switch was pressed")
    end
end
```

Only one luacontroller may be subscribed to a device.
When a luacontroller is moved, it will need to send `subscribe` again to all devices it was subscribed to.

A luacontroller does not need to subscribe to receive information if that information is a reply. For example:
```lua
luacomm_send(links.object_detector, 'get')

luacomm_await_response(links.object_detector)
print("Got an event!")
```

Here it was a direct response to a message we sent, so we did not need to send `subscribe`.
