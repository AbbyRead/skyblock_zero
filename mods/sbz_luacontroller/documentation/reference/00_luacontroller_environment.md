# Luacontroller Environment
These are things that have been added on top of the regular environment. They are not present in regular lua or luanti.

### `links`
A table of names with vectors assigned to them. Can be configured with the link tool. This table changes when the luacontroller is moved.

### `yield(...)`
Equivalent to `coroutine.yield`, pauses the sandbox.
You shouldn't need to call this directly.

### `event = wait_for_event_type(event_type)`
Waits for an event that has the type `event_type`, returns it.

### `event = get_event()`
Waits for any event.

### `wait(time)`
Waits that amount of time in seconds.

### `print(msg)`
Prints `msg` as a string.
To print a table use `print(dump(msg))`.

### `print_clear()`
Clears the luacontroller's terminal.

### `pos = get_pos()`
Gets the luacontroller position. This position will change if the luacontroller is moved.

### `luacomm_send(pos, msg)`
Sends a message `msg` to a node at `pos`.
`msg` must be serializable (must not contain any functions), and its size must be below [$max_luacomm_message_length]kb.
`pos` must be in range of the luacontroller. It doesn't need to be a position from the `links` table, it can be any position.

### `event = luacomm_await_response(pos, timeout?)`
Waits for a luacomm response from `pos` and returns it.
`timeout` is optional and in seconds. If timeout is specified and the duration inside `timeout` has passed then the function will return `nil` instead.
If the function is not supplied with a `timeout` then it may enter an infinite loop.

### `mem = read_mem()`
Reads memory from the luacontroller.

### `write_mem(mem)`
Writes memory to the luacontroller.
`mem` must be serializable (no functions) and below the size limit.

### `share_table(t, pos)`
Shares a table with another luacontroller.
`t` must be a table that doesn't contain functions. It will be modified with a metatable to make sure it won't be capable of holding functions. Any table added to it will be modified to make sure it also can't hold functions.
`pos` - a position of a luacontroller that is running

### `wait_for_shared_table()`
Waits for a shared table. If not given a shared table then it will infinitely wait in a loop.
