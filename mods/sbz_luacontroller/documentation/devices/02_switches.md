# Switches (and buttons)
Switches can be turned on/off by *any* player using right click, regardless of protection.

By default, switches won't do anything. You will need to subscribe to them.
```lua
luacomm_send(links.switch, 'subscribe')
```
After subscribing, you can toggle the switch.

But what if you wanted the luacontroller to know if the switch is on or not?
```lua
luacomm_send(links.switch, 'subscribe')

while true do
    local e = get_event()
    if e.type == 'luacomm' and vector.equals(e.from_pos, links.switch) then
        local msg = e.msg
        local print_msg = msg.name
        if msg.state == true then
            print_msg = print_msg .. " turned on the switch."
        else
            print_msg = print_msg .. " turned off the switch."
        end
        print(print_msg)
    end
end
```

What if you wanted to make it into a **button**? *You can do that.*
When you send a boolean to the switch, you can set its state.
```lua
luacomm_send(links.switch, 'subscribe')

while true do
    local e = get_event()
    if e.type == 'luacomm' and vector.equals(e.from_pos, links.switch) then
        local msg = e.msg
        print(msg.name .. " pressed the button.")
    end
    luacomm_send(links.switch, false)
end
```

For multiplayer, you can **protect** the switch, so that only people that can break nodes in an area can interact with the switch.
```lua
luacomm_send(links.switch, 'protect')
```
(you can also send `unprotect` too)
