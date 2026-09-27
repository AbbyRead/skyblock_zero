##Luacomm Channels

You send a table like this:
```lua

sbz_luacs.send_luacomm_message(
    channel_pos,
    {
        type = "write",
        channel = "my_channel",
        data = "Hello",
    },
    sender_pos
)
```

To read from a channel, use type = "read":
```lua

sbz_luacs.send_luacomm_message(
    channel_pos,
    {
        type = "read",
        channel = "my_channel",
    },
    sender_pos
)
```

Channels without a colon are public. Anyone can read from and write to them:
```lua

channel = "my_channel"
```

You can also restrict access by putting permission symbols and usernames before the channel name:
```lua

channel = "@user1%user2#user3:private_channel"
```

The symbols work like this:

    @user1 — user1 can read and write
    %user2 — user2 can only read
    #user3 — user3 can only write

For example:
```lua

sbz_luacs.send_luacomm_message(
    channel_pos,
    {
        type = "write",
        channel = "@Alice%Bob#Charlie:private_channel",
        data = "Secret message",
    },
    sender_pos
)
```

This gives Alice read and write access, Bob read-only access, and Charlie write-only access. Everyone else is denied access.
