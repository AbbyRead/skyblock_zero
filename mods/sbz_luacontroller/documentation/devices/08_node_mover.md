# Node mover
```lua
-- this will move the node at A to B
-- that's it
luacomm_send(links.node_mover, {links.A, links.B})

-- when you move a luacontroller device, you may need to send "subscribe" to it again
```

# Limitations
- The node has a range limit, punch it to see the range limit
- You may not move items to protected areas that you don't have access to
