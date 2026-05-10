# Formspec screens
Formspec screens allow you to display a UI.
For multiplayer, **anyone can interact with the screen. Make sure to check who is interacting.**

You can send a formspec as a string:
```lua
luacomm_send(links.formspec_screen, 'formspec_version[8]size[4,2]label[0.2,.4;meow]')
```
To learn how to use formspecs, see [URL:https://api.luanti.org/formspec/#formspec].

You can receive fields from the formspec screen:
```lua
luacomm_send(links.formspec_screen, 'subscribe')

while true do
    local e = get_event()
    if e.type == 'luacomm' and vector.equals(e.from_pos, links.formspec_screen) then
        print(dump(e.msg))
    end
end
```
The fields sent by the formspec screen will also contain a `sender` value, that has the name of the player that interacted with the screen.

You can also protect the screen by sending the string `protect` to it (and `unprotect` to unprotect it).
```lua
luacomm_send(links.formspec_screen, 'protect')
```
This will not prevent people from viewing the screen, but it will prevent them from interacting with it. 
